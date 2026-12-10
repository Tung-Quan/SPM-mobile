import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spm_mobile/app/theme/app_theme.dart';
import 'package:spm_mobile/features/learning/domain/course.dart';
import 'package:spm_mobile/features/student/application/student_providers.dart';
import 'package:spm_mobile/features/student/presentation/screens/student_session_request_screen.dart';

void main() {
  testWidgets(
    'session request date/time row has bounded buttons in the real theme',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            studentCoursesProvider.overrideWith(
              (ref) async => [
                Course.fromJson({'id': '13', 'title': 'DSA LAB'}),
              ],
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const StudentSessionRequestScreen(ownerId: 'student'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Đề xuất lịch phù hợp'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -650));
    await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Gửi yêu cầu'), findsOneWidget);
    },
  );
}
