import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Platform boundary. Permissions are requested only by [initializeInput].
abstract class VoiceEngine {
  Future<bool> initializeInput({
    required void Function(String) onError,
    required void Function(bool) onListening,
  });
  Future<List<String>> inputLocales();
  Future<void> listen(String locale, void Function(String) onResult);
  Future<void> stopInput();
  Future<void> cancelInput();
  Future<bool> canSpeak(String locale);
  Future<void> speak(String text, String locale);
  Future<void> stopOutput();
}

class DeviceVoiceEngine implements VoiceEngine {
  final _input = SpeechToText();
  FlutterTts? _output;
  void Function(String)? _onError;
  void Function(bool)? _onListening;

  FlutterTts get _tts => _output ??= FlutterTts();

  @override
  Future<bool> initializeInput({
    required void Function(String) onError,
    required void Function(bool) onListening,
  }) {
    // SpeechToText is a platform singleton; its first initialize callbacks
    // forward to the current screen session, including after reopening it.
    _onError = onError;
    _onListening = onListening;
    return _input.initialize(
      onError: (error) => _onError?.call(error.errorMsg),
      onStatus: (status) => _onListening?.call(status == 'listening'),
      options: [SpeechToText.androidNoBluetooth],
    );
  }

  @override
  Future<List<String>> inputLocales() async =>
      (await _input.locales()).map((locale) => locale.localeId).toList();

  @override
  Future<void> listen(String locale, void Function(String) onResult) =>
      _input.listen(
        listenOptions: SpeechListenOptions(
          localeId: locale,
          listenFor: const Duration(seconds: 45),
          pauseFor: const Duration(seconds: 4),
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
        onResult: (result) => onResult(result.recognizedWords),
      );

  @override
  Future<void> stopInput() => _input.stop();

  @override
  Future<void> cancelInput() => _input.cancel();

  @override
  Future<bool> canSpeak(String locale) async =>
      await _tts.isLanguageAvailable(locale) == true;

  @override
  Future<void> speak(String text, String locale) async {
    final generation = ++_outputGeneration;
    await _tts.awaitSpeakCompletion(true);
    await _tts.setLanguage(locale);
    await _tts.setSpeechRate(0.45);
    // Android engines impose an utterance limit (commonly 4000 characters).
    // Keep a generous margin; play consecutive chunks without truncation.
    for (var offset = 0; offset < text.length;) {
      if (generation != _outputGeneration) return;
      var end = (offset + 3000).clamp(0, text.length);
      final last = text.codeUnitAt(end - 1);
      if (end < text.length && last >= 0xd800 && last <= 0xdbff) end--;
      final result = await _tts.speak(text.substring(offset, end));
      if (result != 1) throw StateError('speech_output_failed');
      if (generation != _outputGeneration) return;
      offset = end;
    }
  }

  int _outputGeneration = 0;

  @override
  Future<void> stopOutput() async {
    _outputGeneration++;
    await _output?.stop();
  }
}
