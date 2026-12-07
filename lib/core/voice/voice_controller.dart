import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'voice_engine.dart';

final voiceEngineProvider = Provider<VoiceEngine>((ref) => DeviceVoiceEngine());

final voiceControllerProvider = Provider.autoDispose<VoiceController>((ref) {
  final controller = VoiceController(ref.watch(voiceEngineProvider));
  ref.onDispose(controller.dispose);
  return controller;
});

enum VoiceActivity {
  idle,
  preparingInput,
  listening,
  preparingOutput,
  speaking,
}

class VoiceController extends ChangeNotifier {
  VoiceController(this._engine);

  final VoiceEngine _engine;
  VoiceActivity activity = VoiceActivity.idle;
  String locale = 'vi-VN';
  String? message;
  String? speakingId;
  bool _disposed = false;
  int _generation = 0;

  bool get inputActive =>
      activity == VoiceActivity.preparingInput ||
      activity == VoiceActivity.listening;
  bool get active => activity != VoiceActivity.idle;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool _current(int generation) => !_disposed && generation == _generation;

  void selectLocale(String value) {
    if (active || !['vi-VN', 'en-US'].contains(value)) return;
    locale = value;
    message = null;
    _notify();
  }

  Future<void> startDictation(void Function(String) onTranscript) async {
    if (active || _disposed) return;
    final generation = ++_generation;
    activity = VoiceActivity.preparingInput;
    message = null;
    _notify();
    try {
      await _engine.stopOutput();
      if (!_current(generation)) return;
      final available = await _engine.initializeInput(
        onError: (code) {
          if (!_current(generation)) return;
          ++_generation;
          message = switch (code) {
            'error_permission' ||
            'error_permission_denied' ||
            'error_insufficient_permissions' =>
              'Chưa có quyền micro/nhận dạng giọng nói. Bạn có thể cấp quyền '
                  'trong cài đặt ứng dụng hoặc tiếp tục nhập bằng bàn phím.',
            'error_no_match' || 'error_speech_timeout' =>
              'Chưa nghe rõ. Bấm micro để thử lại hoặc nhập bằng bàn phím.',
            _ =>
              'Nhận dạng giọng nói bị gián đoạn. Kiểm tra mạng và dịch vụ '
                  'giọng nói của thiết bị, hoặc nhập bằng bàn phím.',
          };
          activity = VoiceActivity.idle;
          _notify();
        },
        onListening: (listening) {
          if (!_current(generation)) return;
          // "done" can precede the final transcript; retain this generation
          // until another action explicitly cancels it.
          if (activity == VoiceActivity.listening && !listening) {
            activity = VoiceActivity.idle;
            _notify();
          }
        },
      );
      if (!_current(generation)) return;
      if (!available) {
        message =
            'Không thể bật nhận dạng giọng nói. Kiểm tra quyền micro '
            'và dịch vụ giọng nói trong cài đặt thiết bị. Bạn vẫn có thể nhập chữ.';
        activity = VoiceActivity.idle;
        _notify();
        return;
      }
      final locales = await _engine.inputLocales();
      if (!_current(generation)) return;
      final normalized = locale.toLowerCase().replaceAll('_', '-');
      final matches = locales.where(
        (item) => item.toLowerCase().replaceAll('_', '-') == normalized,
      );
      if (matches.isEmpty) {
        message =
            'Thiết bị chưa có nhận dạng ${locale == 'vi-VN' ? 'tiếng Việt' : 'tiếng Anh'}. '
            'Hãy cài ngôn ngữ trong dịch vụ giọng nói hoặc chọn ngôn ngữ khác.';
        activity = VoiceActivity.idle;
        _notify();
        return;
      }
      activity = VoiceActivity.listening;
      _notify();
      await _engine.listen(matches.first, (text) {
        if (_current(generation)) onTranscript(text);
      });
      if (!_current(generation)) await _engine.cancelInput();
    } catch (_) {
      if (!_current(generation)) return;
      activity = VoiceActivity.idle;
      message = 'Không thể bật micro. Bạn vẫn có thể nhập bằng bàn phím.';
      _notify();
    }
  }

  Future<void> finishDictation() async {
    if (!inputActive || _disposed) return;
    if (activity == VoiceActivity.preparingInput) {
      await stop();
      return;
    }
    final generation = _generation;
    try {
      await _engine.stopInput();
    } catch (_) {
      // The visible partial transcript remains editable even after an error.
    }
    if (_current(generation)) {
      ++_generation;
      activity = VoiceActivity.idle;
      _notify();
    }
  }

  Future<void> read(String id, String text) async {
    if (_disposed) return;
    if (speakingId == id) {
      await stop();
      return;
    }
    final preparation = _generation + 1;
    await stop();
    if (!_current(preparation)) return;
    final generation = ++_generation;
    speakingId = id;
    activity = VoiceActivity.preparingOutput;
    message = null;
    _notify();
    try {
      final available = await _engine.canSpeak(locale);
      if (!_current(generation)) return;
      if (!available) {
        message =
            'Thiết bị chưa có giọng đọc ${locale == 'vi-VN' ? 'tiếng Việt' : 'tiếng Anh'}. '
            'Hãy cài giọng đọc trong cài đặt chuyển văn bản thành giọng nói.';
        return;
      }
      activity = VoiceActivity.speaking;
      _notify();
      await _engine.speak(text, locale);
    } catch (_) {
      if (_current(generation)) {
        message =
            'Không thể đọc văn bản. Kiểm tra dịch vụ chuyển văn bản '
            'thành giọng nói trên thiết bị.';
      }
    } finally {
      if (_current(generation)) {
        activity = VoiceActivity.idle;
        speakingId = null;
        _notify();
      }
    }
  }

  Future<void> stop() async {
    ++_generation;
    activity = VoiceActivity.idle;
    speakingId = null;
    _notify();
    await Future.wait([
      _engine.cancelInput().catchError((_) {}),
      _engine.stopOutput().catchError((_) {}),
    ]);
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(stop());
    super.dispose();
  }
}
