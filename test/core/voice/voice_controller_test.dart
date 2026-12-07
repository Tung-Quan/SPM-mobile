import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spm_mobile/core/voice/dictation_edit.dart';
import 'package:spm_mobile/core/voice/voice_controller.dart';

import '../../support/fake_voice_engine.dart';

void main() {
  test('partial results replace only the original selection', () {
    const original = TextEditingValue(
      text: 'Hỏi: abc hôm nay',
      selection: TextSelection(baseOffset: 5, extentOffset: 8),
    );
    expect(applyDictation(original, 'lịch').text, 'Hỏi: lịch hôm nay');
    expect(applyDictation(original, 'lịch học').text, 'Hỏi: lịch học hôm nay');
    final limited = applyDictation(
      const TextEditingValue(
        text: '123',
        selection: TextSelection.collapsed(offset: 3),
      ),
      '🙂🙂🙂',
      maxLength: 5,
    );
    expect(limited.text, '123🙂🙂');
    expect(limited.selection.baseOffset, limited.text.length);
  });

  test(
    'permission denial leaves keyboard usable without starting recognition',
    () async {
      final engine = FakeVoiceEngine()..available = false;
      final voice = VoiceController(engine);
      await voice.startDictation((_) => fail('unexpected transcript'));
      expect(voice.active, false);
      expect(engine.listens, 0);
      expect(voice.message, contains('quyền micro'));
      voice.dispose();
    },
  );

  test(
    'missing locale never silently falls back to another language',
    () async {
      final engine = FakeVoiceEngine()..locales = ['en_US'];
      final voice = VoiceController(engine);
      await voice.startDictation((_) {});
      expect(engine.listens, 0);
      expect(voice.message, contains('tiếng Việt'));
      voice.selectLocale('en-US');
      await voice.startDictation((_) {});
      expect(engine.language, 'en_US');
      voice.dispose();
    },
  );

  test(
    'stop during permission initialization cannot start a late microphone',
    () async {
      final engine = FakeVoiceEngine()..initializing = Completer<bool>();
      final voice = VoiceController(engine);
      final pending = voice.startDictation((_) => fail('late transcript'));
      await Future<void>.delayed(Duration.zero);
      await voice.stop();
      engine.initializing!.complete(true);
      await pending;
      expect(engine.listens, 0);
      expect(voice.active, false);
      voice.dispose();
    },
  );

  test('microphone button cancels pending permission initialization', () async {
    final engine = FakeVoiceEngine()..initializing = Completer<bool>();
    final voice = VoiceController(engine);
    final pending = voice.startDictation((_) => fail('late transcript'));
    await Future<void>.delayed(Duration.zero);
    await voice.finishDictation();
    engine.initializing!.complete(true);
    await pending;
    expect(engine.listens, 0);
    expect(voice.active, false);
    voice.dispose();
  });

  test(
    'cancel ignores late transcripts and output starts only after input stops',
    () async {
      final engine = FakeVoiceEngine();
      final voice = VoiceController(engine);
      final received = <String>[];
      await voice.startDictation(received.add);
      engine.result!('lịch');
      final reading = voice.read('reply-1', 'Hướng dẫn xem lịch');
      await Future<void>.delayed(Duration.zero);
      engine.result!('late result');
      expect(received, ['lịch']);
      expect(engine.cancels, greaterThan(0));
      expect(voice.speakingId, 'reply-1');
      await voice.read('reply-1', 'Hướng dẫn xem lịch');
      await reading;
      expect(voice.active, false);
      expect(voice.speakingId, null);
      voice.dispose();
    },
  );

  test('completion and missing TTS voice return to idle', () async {
    final engine = FakeVoiceEngine();
    final voice = VoiceController(engine);
    final reading = voice.read('one', 'Nội dung');
    await Future<void>.delayed(Duration.zero);
    engine.speech!.complete();
    await reading;
    expect(voice.active, false);
    engine.outputAvailable = false;
    await voice.read('two', 'Nội dung');
    expect(voice.message, contains('chưa có giọng đọc'));
    expect(voice.speakingId, null);
    voice.dispose();
  });

  test(
    'dispose during pending initialization cannot notify or listen',
    () async {
      final engine = FakeVoiceEngine()..initializing = Completer<bool>();
      final voice = VoiceController(engine);
      final pending = voice.startDictation((_) => fail('after dispose'));
      await Future<void>.delayed(Duration.zero);
      voice.dispose();
      engine.initializing!.complete(true);
      await pending;
      expect(engine.listens, 0);
    },
  );
}
