import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'data.dart';

/// Cihazın Japonca metin okuma sesi.
class Speech {
  static final FlutterTts _tts = FlutterTts();
  static bool? _available;
  static bool _warned = false;
  static int rateIndex = 1;
  static const rateNames = ['Çok yavaş', 'Yavaş', 'Normal'];
  static const _rates = [0.24, 0.32, 0.44];

  static Future<bool> _init() async {
    if (_available != null) return _available!;
    try {
      final ok = await _tts.isLanguageAvailable('ja-JP');
      _available = ok == true || ok == 1;
      if (_available!) await _tts.setLanguage('ja-JP');
    } catch (_) {
      _available = false;
    }
    return _available!;
  }

  /// [context] verilirse ve cihazda Japonca ses yoksa nasıl kurulacağını bir kez söyler.
  static Future<void> say(String text, {BuildContext? context}) async {
    final rate = _rates[rateIndex.clamp(0, _rates.length - 1).toInt()];
    final ok = await _init();
    if (!ok) {
      if (context != null && context.mounted && !_warned) {
        _warned = true;
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
          duration: Duration(seconds: 6),
          content: Text('Telefonda Japonca ses yok. Ayarlar › Metin okuma çıktısı › Google ses motoru › Ses verilerini yükle › Japonca.'),
        ));
      }
      return;
    }
    try {
      await _tts.setSpeechRate(rate);
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  /// Kanjinin en temel okunuşu (hiragana): tek başına kelimesi, yoksa kun, yoksa on.
  static String primaryReading(Kanji k) {
    if (k.rd != null) return k.rd!; // elle seçilmiş (content/primary-readings.json)
    final solo = Db.words.where((w) => w.w == k.c).firstOrNull;
    if (solo != null) return solo.r;
    final kun = k.kun.where((r) => !r.startsWith('-') && !r.endsWith('-')).firstOrNull;
    if (kun != null) return clean(kun);
    if (k.on.isNotEmpty) return toHiragana(k.on.first);
    return k.c;
  }

  static String clean(String r) => r.replaceAll('-', '').replaceAll('.', '');
}
