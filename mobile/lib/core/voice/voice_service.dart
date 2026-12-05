import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Offline-friendly TTS and STT wrapper that degrades gracefully when unavailable.
class VoiceService {
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      await _tts.setSpeechRate(0.42);
      await _tts.setPitch(1.0);
      _initialized = true;
    } catch (_) {
      // Degrade silently on devices or test hosts without TTS engine
    }
  }

  Future<void> speak(String text, {String languageCode = 'en', bool enabled = true}) async {
    if (!enabled || text.trim().isEmpty) return;
    await init();
    try {
      final locale = switch (languageCode) {
        'as' => 'as-IN',
        'bn' => 'bn-IN',
        'mni' => 'en-IN',
        _ => 'en-IN',
      };
      await _tts.setLanguage(locale);
      await _tts.speak(text);
    } catch (_) {
      // Never block core app when voice engine is unavailable offline
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<String?> listenOnce({String localeId = 'en_IN'}) async {
    try {
      final available = await _stt.initialize();
      if (!available) return null;
      String? captured;
      await _stt.listen(
        localeId: localeId,
        listenFor: const Duration(seconds: 6),
        onResult: (result) {
          if (result.finalResult) {
            captured = result.recognizedWords;
          }
        },
      );
      await Future<void>.delayed(const Duration(seconds: 6));
      await _stt.stop();
      return captured;
    } catch (_) {
      return null;
    }
  }
}
