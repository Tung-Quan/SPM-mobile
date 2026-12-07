import 'dart:async';

import 'package:spm_mobile/core/voice/voice_engine.dart';

class FakeVoiceEngine implements VoiceEngine {
  bool available = true;
  bool outputAvailable = true;
  List<String> locales = ['vi_VN', 'en_US'];
  Completer<bool>? initializing;
  Completer<void>? speech;
  void Function(String)? result;
  void Function(String)? error;
  void Function(bool)? status;
  int listens = 0;
  int cancels = 0;
  int outputStops = 0;
  String? spoken;
  String? language;

  @override
  Future<bool> initializeInput({
    required void Function(String) onError,
    required void Function(bool) onListening,
  }) async {
    error = onError;
    status = onListening;
    return initializing == null ? available : initializing!.future;
  }

  @override
  Future<List<String>> inputLocales() async => locales;

  @override
  Future<void> listen(String locale, void Function(String) onResult) async {
    listens++;
    language = locale;
    result = onResult;
    status?.call(true);
  }

  @override
  Future<void> stopInput() async => status?.call(false);

  @override
  Future<void> cancelInput() async {
    cancels++;
  }

  @override
  Future<bool> canSpeak(String locale) async => outputAvailable;

  @override
  Future<void> speak(String text, String locale) async {
    spoken = text;
    language = locale;
    speech = Completer<void>();
    await speech!.future;
  }

  @override
  Future<void> stopOutput() async {
    outputStops++;
    if (speech case final completion? when !completion.isCompleted) {
      completion.complete();
    }
  }
}
