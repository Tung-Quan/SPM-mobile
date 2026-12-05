import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spm_mobile/core/config/app_config.dart';
import 'package:spm_mobile/core/security/token_storage.dart';

void main() {
  test('normalizes host roots and /api without duplicating the API prefix', () {
    expect(
      AppConfig.normalizeApiBaseUrl(' https://example.com/api/ '),
      'https://example.com',
    );
    expect(
      AppConfig.normalizeApiBaseUrl('http://10.0.2.2:4000'),
      'http://10.0.2.2:4000',
    );
  });

  test(
    'rejects insecure public origins, credentials and unexpected API paths',
    () {
      for (final input in [
        'http://public.example.com',
        'http://10.evil.example.com',
        'http://192.168.999.1',
        'https://user:password@example.com',
        'https://example.com/api/v1',
        'https://example.com?token=secret',
        'ftp://example.com',
        'https://example.com/#fragment',
        '',
      ]) {
        expect(
          () => AppConfig.normalizeApiBaseUrl(input),
          throwsFormatException,
          reason: input,
        );
      }
    },
  );

  test('saved bearer tokens are isolated between backend origins', () async {
    FlutterSecureStorage.setMockInitialValues({
      'spm_access_token': 'old-unscoped-token',
    });
    final first = SecureTokenStorage(
      const FlutterSecureStorage(),
      origin: 'https://first.example.com',
    );
    final second = SecureTokenStorage(
      const FlutterSecureStorage(),
      origin: 'https://second.example.com',
    );
    expect(await first.readAccessToken(), isNull);
    await first.saveAccessToken('first-token');
    expect(await second.readAccessToken(), isNull);
    await second.saveAccessToken('second-token');
    expect(await first.readAccessToken(), 'first-token');
    await second.clearAccessToken();
    expect(await first.readAccessToken(), 'first-token');
    expect(await second.readAccessToken(), isNull);
    FlutterSecureStorage.setMockInitialValues({});
  });
}
