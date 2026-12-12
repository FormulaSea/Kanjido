import 'package:flutter_tts/flutter_tts.dart';

/// Cihazın Japonca metin okuma sesi.
class Speech {
  static final FlutterTts _tts = FlutterTts();
  static bool _ready = false;

  static Future<void> say(String text, {double rate = 0.45}) async {
    try {
      if (!_ready) {
        await _tts.setLanguage('ja-JP');
        _ready = true;
      }
      await _tts.setSpeechRate(rate);
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
      // Cihazda Japonca ses yoksa sessizce geç.
    }
  }
}
