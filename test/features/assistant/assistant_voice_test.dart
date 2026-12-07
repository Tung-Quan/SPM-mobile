import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spm_mobile/core/voice/voice_controller.dart';
import 'package:spm_mobile/features/assistant/application/assistant_providers.dart';
import 'package:spm_mobile/features/assistant/data/assistant_knowledge.dart';
import 'package:spm_mobile/features/assistant/data/assistant_repository.dart';
import 'package:spm_mobile/features/assistant/presentation/assistant_screen.dart';
import 'package:spm_mobile/features/auth/data/auth_session.dart';

import '../../support/fake_voice_engine.dart';

class _Repository extends AssistantRepository {
  _Repository() : super(Dio());
  final questions = <String>[];
  @override
  Future<AssistantReply> answer(String question) async {
    questions.add(question);
    return const AssistantReply(
      status: 'ok',
      answer: 'Mở tab Lịch.',
      sources: [],
    );
  }
}

void main() {
  testWidgets(
    'voice transcript needs explicit send; reading stops on background',
    (tester) async {
      tester.view.physicalSize = const Size(412, 917);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final engine = FakeVoiceEngine();
      final repository = _Repository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            voiceEngineProvider.overrideWithValue(engine),
            assistantKnowledgeProvider.overrideWith(
              (ref) async => AssistantKnowledge([]),
            ),
            assistantRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            home: AssistantScreen(
              role: UserRole.student,
              onOpenDestination: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Câu hỏi: ');
      await tester.tap(find.byTooltip('Nhập bằng giọng nói'));
      await tester.pumpAndSettle();
      engine.result!('lịch');
      engine.result!('lịch học');
      await tester.pump();
      expect(repository.questions, isEmpty);
      expect(find.text('Câu hỏi: lịch học'), findsOneWidget);
      await tester.tap(find.byTooltip('Dừng nhập giọng nói'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Gửi câu hỏi'));
      await tester.pumpAndSettle();
      expect(repository.questions, ['Câu hỏi: lịch học']);
      await tester.tap(find.text('Đọc câu trả lời'));
      await tester.pumpAndSettle();
      expect(engine.spoken, 'Mở tab Lịch.');
      expect(find.text('Dừng đọc'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final stopCount = engine.outputStops;
      expect(engine.speech!.isCompleted, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(engine.outputStops, greaterThanOrEqualTo(stopCount));
      expect(find.text('Đọc câu trả lời'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
