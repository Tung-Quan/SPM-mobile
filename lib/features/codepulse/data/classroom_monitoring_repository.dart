import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/networking/api_client.dart';

typedef ApiObject = Map<String, dynamic>;
final classroomMonitoringRepositoryProvider = Provider(
  (ref) => ClassroomMonitoringRepository(ref.watch(apiClientProvider)),
);

class ClassroomMonitoringRepository {
  const ClassroomMonitoringRepository(this._client);
  final Dio _client;
  String _classroom(String id) =>
      '/api/codepulse/classrooms/${Uri.encodeComponent(id)}';

  Future<ApiObject> dashboard(String id, {CancelToken? cancelToken}) async =>
      _body(
        await _client.get<ApiObject>(
          '${_classroom(id)}/realtime-dashboard',
          cancelToken: cancelToken,
        ),
      );
  Future<List<ApiObject>> cases(String id, {CancelToken? cancelToken}) async =>
      _items(
        await _client.get<ApiObject>(
          '/api/codepulse/issue-cases',
          queryParameters: {'classroomId': id},
          cancelToken: cancelToken,
        ),
      );
  Future<List<ApiObject>> labs(String id, {CancelToken? cancelToken}) async =>
      _items(
        await _client.get<ApiObject>(
          '${_classroom(id)}/labs',
          cancelToken: cancelToken,
        ),
      );
  Future<List<ApiObject>> liveWorkspaces(
    String id,
    String labId, {
    CancelToken? cancelToken,
  }) async => _items(
    await _client.get<ApiObject>(
      '${_classroom(id)}/labs/${Uri.encodeComponent(labId)}/live-workspaces',
      cancelToken: cancelToken,
    ),
  );
  Future<ApiObject?> liveDraft(String id, {CancelToken? cancelToken}) async {
    final body = _body(
      await _client.get<ApiObject>(
        '/api/codepulse/workspaces/${Uri.encodeComponent(id)}/live-draft',
        cancelToken: cancelToken,
      ),
    );
    final draft = body['draft'];
    if (draft == null) return null;
    return object(draft);
  }

  Future<List<ApiObject>> snapshots(
    String id, {
    CancelToken? cancelToken,
  }) async => _items(
    await _client.get<ApiObject>(
      '/api/codepulse/workspaces/${Uri.encodeComponent(id)}/snapshots',
      cancelToken: cancelToken,
    ),
  );
  Future<List<ApiObject>> notifications({CancelToken? cancelToken}) async =>
      _items(
        await _client.get<ApiObject>(
          '/api/codepulse/issue-notifications',
          cancelToken: cancelToken,
        ),
      );
  Future<ApiObject> inspection(String id, {CancelToken? cancelToken}) async {
    final item = object(
      _body(
        await _client.get<ApiObject>(
          '/api/codepulse/issue-cases/${Uri.encodeComponent(id)}',
          cancelToken: cancelToken,
        ),
      )['item'],
    );
    final issue = object(item['issue']);
    if (issue['id'] != id ||
        item['studentEmail'] is! String ||
        item['problem'] is! Map) {
      throw const FormatException('The requested inspection was not returned.');
    }
    return item;
  }

  Future<ApiObject> group(String id, {CancelToken? cancelToken}) async =>
      object(
        _body(
          await _client.get<ApiObject>(
            '/api/codepulse/issue-groups/${Uri.encodeComponent(id)}',
            cancelToken: cancelToken,
          ),
        )['item'],
      );
  Future<void> markRead(String id, {List<String>? visibleMemberIds}) async {
    final body = _body(
      await _client.post<ApiObject>(
        '/api/codepulse/issue-notifications/${Uri.encodeComponent(id)}/read',
        data: visibleMemberIds == null
            ? const <String, dynamic>{}
            : {'visibleMemberIds': visibleMemberIds},
      ),
    );
    if (body['read'] != true) {
      throw const FormatException(
        'The server did not confirm a persisted receipt.',
      );
    }
  }

  static ApiObject object(Object? value) {
    if (value is! ApiObject) {
      throw const FormatException('Invalid CodePulse object.');
    }
    return value;
  }

  static List<ApiObject> objects(Object? value) {
    if (value is! List) {
      throw const FormatException('Invalid CodePulse collection.');
    }
    return value.map(object).toList(growable: false);
  }

  ApiObject _body(Response<ApiObject> response) => object(response.data);
  List<ApiObject> _items(Response<ApiObject> response) =>
      objects(_body(response)['items']);
}
