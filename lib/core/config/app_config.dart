abstract final class AppConfig {
  /// Override with --dart-define=API_BASE_URL=... for another run target.
  /// Repository paths already include the `/api` prefix.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:4000',
  );

  static String normalizeApiBaseUrl(String input) {
    final uri = Uri.tryParse(input.trim());
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !['http', 'https'].contains(uri.scheme) ||
        !['', '/', '/api', '/api/'].contains(uri.path)) {
      throw const FormatException(
        'Nhập địa chỉ máy chủ HTTPS, ví dụ https://example.com hoặc https://example.com/api.',
      );
    }
    if (uri.scheme == 'http' && !isDevelopmentHost(uri.host)) {
      throw const FormatException(
        'Máy chủ public phải dùng HTTPS. HTTP chỉ dành cho localhost hoặc mạng nội bộ.',
      );
    }
    return uri.origin;
  }

  static bool isDevelopmentHost(String host) {
    if (host == 'localhost' || host == '::1') return true;
    final parts = host.split('.').map(int.tryParse).toList();
    if (parts.length != 4 ||
        parts.any((part) => part == null || part < 0 || part > 255)) {
      return false;
    }
    return parts[0] == 127 ||
        parts[0] == 10 ||
        (parts[0] == 192 && parts[1] == 168) ||
        (parts[0] == 172 && parts[1]! >= 16 && parts[1]! <= 31);
  }
}
