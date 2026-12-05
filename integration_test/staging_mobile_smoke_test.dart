import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:spm_mobile/app/app.dart';
import 'package:spm_mobile/core/config/app_config.dart';
import 'package:spm_mobile/core/config/server_config.dart';
import 'package:spm_mobile/core/security/token_storage.dart';
import 'package:spm_mobile/features/auth/application/auth_controller.dart';
import 'package:spm_mobile/features/auth/data/auth_session.dart';
import 'package:spm_mobile/features/codepulse/data/classroom_monitoring_repository.dart';
import 'package:spm_mobile/features/student/application/student_providers.dart';
import 'package:spm_mobile/features/settings/presentation/server_settings_screen.dart';
import 'package:spm_mobile/features/tutor/application/tutor_dsa_providers.dart';
import '../test/support/fake_token_storage.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const email = String.fromEnvironment('TEST_STUDENT_EMAIL');
  const password = String.fromEnvironment('TEST_STUDENT_PASSWORD');
  const lecturerEmail = String.fromEnvironment('TEST_LECTURER_EMAIL');
  const lecturerPassword = String.fromEnvironment('TEST_LECTURER_PASSWORD');

  testWidgets(
    'Medium Phone: real SPM server connection, student courses and lecturer catalog',
    (tester) async {
      final container = ProviderContainer(
        overrides: [tokenStorageProvider.overrideWithValue(FakeTokenStorage())],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const MyApp()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(ServerSettingsButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('server-address')),
        '${AppConfig.apiBaseUrl}/api',
      );
      await tester.tap(find.text('Kiểm tra và lưu'));
      await _waitFor(tester, find.textContaining('Đã kết nối SPM'));
      expect(
        container.read(apiBaseUrlProvider),
        AppConfig.normalizeApiBaseUrl(AppConfig.apiBaseUrl),
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), email);
      await tester.enterText(find.byType(TextFormField).at(1), password);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final login = find.widgetWithText(FilledButton, 'Đăng nhập');
      await tester.ensureVisible(login);
      await tester.tap(login);
      await _waitFor(tester, find.text('Khóa học của tôi'));
      expect(
        container.read(authControllerProvider).value?.role,
        UserRole.student,
      );
      final courses = await container.read(studentCoursesProvider.future);
      expect(courses, isNotEmpty);
      final dsa = courses.where((course) => course.id == '13').first;
      await tester.enterText(find.byType(TextField).first, dsa.code);
      await tester.pumpAndSettle();
      expect(find.text(dsa.title), findsWidgets);
      expect(tester.takeException(), isNull);

      await container.read(authControllerProvider.notifier).logout();
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), lecturerEmail);
      await tester.enterText(
        find.byType(TextFormField).at(1),
        lecturerPassword,
      );
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Đăng nhập'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
      await _waitFor(tester, find.byType(NavigationBar));
      expect(
        container.read(authControllerProvider).value?.role,
        UserRole.lecturer,
      );
      final catalog = await container.read(tutorDsaCatalogProvider.future);
      expect(catalog.classrooms, isNotEmpty);
      expect(catalog.classrooms.first.id, isNotEmpty);
      final monitoring = container.read(classroomMonitoringRepositoryProvider);
      final dashboard = await monitoring.dashboard(catalog.classrooms.first.id);
      expect(
        (dashboard['classroom'] as Map)['id'],
        catalog.classrooms.first.id,
      );
      expect(dashboard['students'], isA<List>());
      await monitoring.notifications();
      expect(tester.takeException(), isNull);
    },
    skip:
        email.isEmpty ||
        password.isEmpty ||
        lecturerEmail.isEmpty ||
        lecturerPassword.isEmpty,
  );
}

Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  final deadline = DateTime.now().add(const Duration(seconds: 60));
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(deadline)) {
      throw TestFailure('Timed out waiting for $finder');
    }
    await tester.pump(const Duration(milliseconds: 300));
  }
  await tester.pumpAndSettle();
}
