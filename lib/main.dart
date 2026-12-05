import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/config/server_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var origin = AppConfig.apiBaseUrl;
  try {
    final saved = await ServerConfigStorage().read().timeout(
      const Duration(seconds: 5),
    );
    if (saved != null) origin = AppConfig.normalizeApiBaseUrl(saved);
  } catch (_) {
    // A broken device store must not prevent the connection screen from opening.
  }
  runApp(
    ProviderScope(
      overrides: [initialApiBaseUrlProvider.overrideWithValue(origin)],
      child: const MyApp(),
    ),
  );
}
