import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:spm_mobile/core/voice/voice_engine.dart';

/// Requires an Android/iOS test device with an English TTS voice installed.
/// Does not request microphone permission or claim to test spoken recognition.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native TTS plugin is registered and completes an utterance', (
    tester,
  ) async {
    final engine = DeviceVoiceEngine();
    addTearDown(engine.stopOutput);
    expect(await engine.canSpeak('en-US'), isTrue);
    await engine
        .speak('SPM voice check.', 'en-US')
        .timeout(const Duration(seconds: 30));
    await engine.stopOutput();
  });
}
