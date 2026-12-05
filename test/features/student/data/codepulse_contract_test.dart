import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spm_mobile/features/student/application/codepulse_workspace_service.dart';
import 'package:spm_mobile/features/student/data/student_codepulse_repository.dart';

void main() {
  test('workspace source preserves whitespace and revision exactly', () {
    final workspace = StudentCodePulseWorkspace.fromJson({
      'id': 'workspace',
      'sourceCode': '\n  print(1)\n',
      'revision': 8,
      'problem': {'assignmentVersionId': 'pinned-v2'},
    });
    expect(workspace.sourceCode, '\n  print(1)\n');
    expect(workspace.revision, 8);
    expect(workspace.assignmentVersionId, 'pinned-v2');
  });
  late Dio dio;
  late StudentCodePulseRepository repository;
  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'https://spm.example.test'));
    repository = StudentCodePulseRepository(dio);
  });
  tearDown(() => dio.close(force: true));

  test(
    'saving sends the known revision and surfaces a conflict without retrying a write',
    () async {
      var writes = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            writes++;
            expect(options.method, 'PATCH');
            expect(options.data, {
              'sourceCode': 'local edit',
              'baseRevision': 7,
            });
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(
                  requestOptions: options,
                  statusCode: 409,
                  data: {'code': 'REVISION_CONFLICT', 'currentRevision': 8},
                ),
              ),
            );
          },
        ),
      );
      await expectLater(
        repository.saveWorkspace(
          workspaceId: 'workspace',
          sourceCode: 'local edit',
          baseRevision: 7,
        ),
        throwsA(isA<DioException>()),
      );
      expect(writes, 1);
    },
  );

  test(
    '202 queues a run; polls that execution until FINISHED without saving source',
    () async {
      final requests = <RequestOptions>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            if (options.method == 'POST') {
              expect(options.data, {
                'sourceCode': 'print(7)',
                'baseRevision': 3,
                'mode': 'PUBLIC_TESTS',
                'stdin': '',
              });
            }
            final state = requests.length == 1
                ? 'QUEUED'
                : requests.length == 2
                ? 'RUNNING'
                : 'FINISHED';
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: options.method == 'POST' ? 202 : 200,
                data: {
                  'item': {
                    'id': 'execution-1',
                    'state': state,
                    'status': state == 'FINISHED' ? 'SUCCESS' : state,
                    'stdout': state == 'FINISHED' ? '7\n' : '',
                  },
                },
              ),
            );
          },
        ),
      );
      final progress = <String>[];
      final result =
          await CodePulseWorkspaceService(
            repository,
            pollInterval: Duration.zero,
          ).run(
            workspace: const StudentCodePulseWorkspace(
              id: 'workspace',
              sourceCode: 'saved source',
              revision: 3,
            ),
            sourceCode: 'print(7)',
            cancelToken: CancelToken(),
            onProgress: (item) => progress.add(item.state),
          );
      expect(result.data['stdout'], '7\n');
      expect(progress, ['QUEUED', 'RUNNING', 'FINISHED']);
      expect(requests.where((item) => item.method == 'PATCH'), isEmpty);
      expect(
        requests
            .skip(1)
            .every(
              (item) => item.path == '/api/codepulse/executions/execution-1',
            ),
        isTrue,
      );
    },
  );

  test('canceling a queued run stops subsequent polls', () async {
    var requests = 0;
    final cancel = CancelToken();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests++;
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'item': {'id': 'execution-1', 'state': 'QUEUED'},
              },
            ),
          );
        },
      ),
    );
    await expectLater(
      CodePulseWorkspaceService(repository, pollInterval: Duration.zero).run(
        workspace: const StudentCodePulseWorkspace(
          id: 'workspace',
          sourceCode: '',
        ),
        sourceCode: 'print(1)',
        cancelToken: cancel,
        onProgress: (_) => cancel.cancel('screen closed'),
      ),
      throwsA(isA<DioException>()),
    );
    expect(requests, 1);
  });

  test(
    'submits an immutable version using a stable request key and reads the real grading state',
    () async {
      final requests = <RequestOptions>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            if (options.method == 'POST') {
              expect(options.data, {
                'sourceCode': 'print(1)',
                'requestKey': 'retry-key',
                'assignmentVersionId': 'version-1',
              });
            }
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'item': {
                    'id': 'submission-1',
                    'status': options.method == 'POST'
                        ? 'PENDING'
                        : 'COMPLETED',
                    'acceptedAt': '2026-12-04T15:00:00Z',
                    'judgment': options.method == 'POST'
                        ? null
                        : {
                            'score': 75,
                            'passedCount': 3,
                            'totalCount': 4,
                            'verdict': 'WRONG_ANSWER',
                          },
                  },
                },
              ),
            );
          },
        ),
      );
      final item = await repository.submit(
        workspaceId: 'workspace',
        assignmentVersionId: 'version-1',
        requestKey: 'retry-key',
        sourceCode: 'print(1)',
      );
      expect(item.status, 'PENDING');
      expect(item.score, isNull);
      final finalItem = await CodePulseWorkspaceService(
        repository,
        pollInterval: Duration.zero,
      ).waitForSubmission(item, cancelToken: CancelToken());
      expect(finalItem.score, 75);
      expect(finalItem.verdict, 'WRONG_ANSWER');
      expect(
        requests.first.path,
        '/api/codepulse/workspaces/workspace/submissions',
      );
      expect(requests.last.path, '/api/codepulse/submissions/submission-1');
    },
  );
}
