import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spm_mobile/features/codepulse/data/classroom_monitoring_repository.dart';
import 'package:spm_mobile/features/codepulse/presentation/issue_notifications_screen.dart';
import 'package:spm_mobile/features/codepulse/presentation/live_code_screen.dart';

void main() {
  for (final inspectSucceeds in [true, false]) {
    testWidgets(
      'notification receipt follows rendered inspection: success=$inspectSucceeds',
      (tester) async {
        final dio = Dio();
        addTearDown(() => dio.close(force: true));
        final requests = <String>[];
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              requests.add('${options.method} ${options.path}');
              if (options.path.endsWith('/issue-cases/case-1') &&
                  !inspectSucceeds) {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    response: Response(
                      requestOptions: options,
                      statusCode: 403,
                    ),
                  ),
                );
                return;
              }
              final Object data;
              if (options.path.endsWith('/issue-notifications')) {
                data = {
                  'items': [
                    {
                      'id': 'case-1',
                      'notificationType': 'CASE',
                      'problemName': 'Recursion evidence',
                      'isRead': false,
                    },
                  ],
                };
              } else if (options.path.endsWith('/read')) {
                expect(
                  find.text('student@example.test\nProblem'),
                  findsOneWidget,
                );
                data = {'read': true};
              } else {
                data = {
                  'item': {
                    'issue': {
                      'id': 'case-1',
                      'status': 'ACTIVE',
                      'evidence': [],
                      'problemType': {'name': 'Recursion'},
                    },
                    'studentEmail': 'student@example.test',
                    'problem': {'title': 'Problem'},
                    'alertSnapshot': {
                      'sourceCode': 'def recurse(): return recurse()',
                      'revision': 2,
                    },
                    'currentCode': null,
                  },
                };
              }
              handler.resolve(Response(requestOptions: options, data: data));
            },
          ),
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              classroomMonitoringRepositoryProvider.overrideWithValue(
                ClassroomMonitoringRepository(dio),
              ),
            ],
            child: const MaterialApp(home: IssueNotificationsScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(requests.any((item) => item.startsWith('POST')), isFalse);
        await tester.tap(find.text('Recursion evidence'));
        await tester.pumpAndSettle();
        expect(
          requests.where((item) => item.endsWith('/read')).length,
          inspectSucceeds ? 1 : 0,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'live source is removed when the next authorization check returns 403',
    (tester) async {
      final dio = Dio();
      addTearDown(() => dio.close(force: true));
      var forbidden = false;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path.endsWith('/live-draft') && forbidden) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(requestOptions: options, statusCode: 403),
                ),
              );
              return;
            }
            handler.resolve(
              Response(
                requestOptions: options,
                data: options.path.endsWith('/live-workspaces')
                    ? {
                        'items': [
                          {
                            'workspaceId': 'workspace-1',
                            'studentEmail': 'student@example.test',
                          },
                        ],
                      }
                    : {
                        'draft': {
                          'revision': 2,
                          'sourceCode': 'private live draft',
                        },
                      },
              ),
            );
          },
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            classroomMonitoringRepositoryProvider.overrideWithValue(
              ClassroomMonitoringRepository(dio),
            ),
          ],
          child: const MaterialApp(
            home: LiveCodeScreen(classroomId: 'class-1', labId: 'lab-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('private live draft'), findsOneWidget);
      forbidden = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('private live draft'), findsNothing);
      expect(find.textContaining('không có quyền'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
