import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../security/draft_storage.dart';
import '../security/session_events.dart';
import 'app_config.dart';

/// The persisted origin is configuration, never a backend access credential.
class ServerConfigStorage {
  static const _key = 'spm_api_base_url';
  static const _storage = FlutterSecureStorage();

  Future<String?> read() => _storage.read(key: _key);
  Future<void> write(String value) => _storage.write(key: _key, value: value);
}

final initialApiBaseUrlProvider = Provider<String>(
  (ref) => AppConfig.apiBaseUrl,
);
final serverConfigStorageProvider = Provider((ref) => ServerConfigStorage());
final apiBaseUrlProvider = NotifierProvider<ApiServerController, String>(
  ApiServerController.new,
);

class ApiServerController extends Notifier<String> {
  @override
  String build() =>
      AppConfig.normalizeApiBaseUrl(ref.watch(initialApiBaseUrlProvider));

  Future<void> changeServer(String value) async {
    final origin = AppConfig.normalizeApiBaseUrl(value);
    if (state == origin) return;
    await ref.read(serverConfigStorageProvider).write(origin);
    await DraftStorage.clear();
    state = origin;
    ref.read(apiSessionEpochProvider.notifier).advance();
    ref.read(sessionExpiryProvider.notifier).advance();
  }
}
