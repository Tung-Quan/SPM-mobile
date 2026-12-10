import 'package:flutter_test/flutter_test.dart';
import 'package:spm_mobile/features/student/data/student_codepulse_repository.dart';

void main() {
  final now = DateTime.utc(2026, 12, 11, 3);
  final assignment = StudentCodePulseLabAssignment.fromJson({
    'id': 'lab-problem',
    'assignmentId': 'problem',
    'title': 'Echo',
    'practiceAccess': 'OPEN',
    'openAt': now.subtract(const Duration(hours: 1)).toIso8601String(),
    'closeAt': now.add(const Duration(hours: 1)).toIso8601String(),
  });
  StudentCodePulseLab lab(String status, {DateTime? end}) =>
      StudentCodePulseLab(
        id: 'lab',
        name: 'Lab',
        description: '',
        status: status,
        startAt: now.subtract(const Duration(days: 1)),
        endAt: end,
        assignments: [assignment],
      );

  test(
    'cancelled or paused LAB permits practice but not official submission',
    () {
      for (final status in ['CANCELLED', 'PAUSED', 'ENDED', 'SCHEDULED']) {
        expect(lab(status).canPractice(assignment, now), isTrue);
        expect(lab(status).canSubmit(assignment, now), isFalse);
        expect(lab(status).isHistorical(now), isFalse);
      }
    },
  );
  test(
    'LIVE outside LAB hours distinguishes schedule from open practice window',
    () {
      final outside = lab('LIVE', end: now);
      expect(outside.displayStatus(now), 'LIVE_OUTSIDE');
      expect(outside.canPractice(assignment, now), isTrue);
      expect(outside.canSubmit(assignment, now), isTrue);
    },
  );
  test('server CLOSED and exact practice closing boundary stay closed', () {
    for (final access in ['OPEN', 'CLOSED']) {
      final closed = StudentCodePulseLabAssignment.fromJson({
        'id': 'a',
        'assignmentId': 'p',
        'title': 'Echo',
        'practiceAccess': access,
        'closeAt': now.toIso8601String(),
      });
      expect(lab('LIVE').canPractice(closed, now), isFalse);
      expect(lab('LIVE').canSubmit(closed, now), isFalse);
    }
  });
  test('expired lifecycle with no open practice is hidden in history', () {
    final expired = StudentCodePulseLab(
      id: 'old',
      name: 'Old',
      description: '',
      status: 'LIVE',
      startAt: null,
      endAt: now,
      assignments: const [],
    );
    expect(expired.isHistorical(now), isTrue);
  });
}
