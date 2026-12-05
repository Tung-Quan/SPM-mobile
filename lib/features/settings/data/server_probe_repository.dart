import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';

final serverProbeRepositoryProvider = Provider(
  (ref) => const ServerProbeRepository(),
);

class ServerProbeRepository {
  const ServerProbeRepository();

  Future<String> check(String input) async {
    final origin = AppConfig.normalizeApiBaseUrl(input);
    // Endpoint discovery is unauthenticated. Never send a saved session to a
    // candidate server, even when the current client is authenticated.
    final client = Dio(
      BaseOptions(
        baseUrl: origin,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        followRedirects: false,
      ),
    );
    try {
      final response = await client.get<Object?>('/api/health');
      final body = response.data;
      if (body is! Map ||
          body['ok'] != true ||
          body['service'] != 'spm-backend') {
        throw const FormatException('Địa chỉ này không trả về API SPM hợp lệ.');
      }
      return body['storage'] is String
          ? body['storage'] as String
          : 'không công bố';
    } finally {
      client.close(force: true);
    }
  }
}
