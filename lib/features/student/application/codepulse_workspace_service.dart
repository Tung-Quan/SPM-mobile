import 'dart:async';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/student_codepulse_repository.dart';
import 'student_providers.dart';

final codePulseWorkspaceServiceProvider = Provider(
  (ref) =>
      CodePulseWorkspaceService(ref.watch(studentCodePulseRepositoryProvider)),
);

/// Async job orchestration belongs to the application layer. A successful
/// enqueue is not a result, and Run never mutates a saved workspace revision.
class CodePulseWorkspaceService {
  const CodePulseWorkspaceService(
    this.repository, {
    this.pollInterval = const Duration(milliseconds: 600),
    this.timeout = const Duration(minutes: 4),
  });
  final StudentCodePulseRepository repository;
  final Duration pollInterval, timeout;

  static String newRequestKey() {
    final random = Random.secure();
    return 'mobile-${List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
  }

  Future<StudentCodePulseExecution> run({
    required StudentCodePulseWorkspace workspace,
    required String sourceCode,
    required CancelToken cancelToken,
    void Function(StudentCodePulseExecution)? onProgress,
  }) async {
    var current = await repository.runCode(
      workspaceId: workspace.id,
      sourceCode: sourceCode,
      baseRevision: workspace.revision,
      cancelToken: cancelToken,
    );
    final deadline = DateTime.now().add(timeout);
    onProgress?.call(current);
    while (!current.isFinished) {
      _checkCanceled(cancelToken);
      if (DateTime.now().isAfter(deadline)) {
        throw TimeoutException(
          'Lượt chạy ${current.id} vẫn đang xử lý. Bản nháp của bạn được giữ lại.',
        );
      }
      await Future<void>.delayed(pollInterval);
      _checkCanceled(cancelToken);
      current = await repository.getExecution(
        current.id,
        cancelToken: cancelToken,
      );
      onProgress?.call(current);
    }
    return current;
  }

  Future<StudentCodePulseSubmission> waitForSubmission(
    StudentCodePulseSubmission item, {
    required CancelToken cancelToken,
    void Function(StudentCodePulseSubmission)? onProgress,
  }) async {
    var current = item;
    final deadline = DateTime.now().add(timeout);
    onProgress?.call(current);
    while (!current.isTerminal) {
      _checkCanceled(cancelToken);
      if (DateTime.now().isAfter(deadline)) {
        throw TimeoutException(
          'Bài ${current.id} đã được nhận và vẫn đang chấm. Mở lại bài để xem trạng thái.',
        );
      }
      await Future<void>.delayed(pollInterval);
      _checkCanceled(cancelToken);
      current = await repository.getSubmission(
        current.id,
        cancelToken: cancelToken,
      );
      onProgress?.call(current);
    }
    return current;
  }

  void _checkCanceled(CancelToken token) {
    if (token.isCancelled) throw token.cancelError!;
  }
}
