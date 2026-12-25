import 'data.dart';
import 'speech.dart';

/// Kelime dizini: Türkçe, kana, kanji ve Latin harfli okunuşla arama
/// (iOS'taki Lookup.swift ile aynı kurallar).
class Lookup {
  Lookup._();

  static const rows = ['あ', 'か', 'さ', 'た', 'な', 'は', 'ま', 'や', 'ら', 'わ'];
  static const _rowChars = [
    'ぁあぃいぅうぇえぉお',
    'かがきぎくぐけげこご',
    'さざしじすずせぜそぞ',
    'ただちぢっつづてでとど',
    'なにぬねの',
    'はばぱひびぴふぶぷへべぺほぼぽ',
    'まみむめも',
    'ゃやゅゆょよ',
    'らりるれろ',
    'わをん',
  ];

  static String rowOf(String reading) {
    if (reading.isEmpty) return rows.last;
    final i = _rowChars.indexWhere((r) => r.contains(reading[0]));
    return rows[i < 0 ? rows.length - 1 : i];
  }

  static const _pairs = {
    'きゃ': 'kya', 'きゅ': 'kyu', 'きょ': 'kyo', 'ぎゃ': 'gya', 'ぎゅ': 'gyu', 'ぎょ': 'gyo',
    'しゃ': 'sha', 'しゅ': 'shu', 'しょ': 'sho', 'じゃ': 'ja', 'じゅ': 'ju', 'じょ': 'jo',
    'ちゃ': 'cha', 'ちゅ': 'chu', 'ちょ': 'cho', 'にゃ': 'nya', 'にゅ': 'nyu', 'にょ': 'nyo',
    'ひゃ': 'hya', 'ひゅ': 'hyu', 'ひょ': 'hyo', 'びゃ': 'bya', 'びゅ': 'byu', 'びょ': 'byo',
    'ぴゃ': 'pya', 'ぴゅ': 'pyu', 'ぴょ': 'pyo', 'みゃ': 'mya', 'みゅ': 'myu', 'みょ': 'myo',
    'りゃ': 'rya', 'りゅ': 'ryu', 'りょ': 'ryo',
  };
  static const _single = {
    'あ': 'a', 'い': 'i', 'う': 'u', 'え': 'e', 'お': 'o',
    'か': 'ka', 'き': 'ki', 'く': 'ku', 'け': 'ke', 'こ': 'ko', 'が': 'ga', 'ぎ': 'gi', 'ぐ': 'gu', 'げ': 'ge', 'ご': 'go',
    'さ': 'sa', 'し': 'shi', 'す': 'su', 'せ': 'se', 'そ': 'so', 'ざ': 'za', 'じ': 'ji', 'ず': 'zu', 'ぜ': 'ze', 'ぞ': 'zo',
    'た': 'ta', 'ち': 'chi', 'つ': 'tsu', 'て': 'te', 'と': 'to', 'だ': 'da', 'ぢ': 'ji', 'づ': 'zu', 'で': 'de', 'ど': 'do',
    'な': 'na', 'に': 'ni', 'ぬ': 'nu', 'ね': 'ne', 'の': 'no',
    'は': 'ha', 'ひ': 'hi', 'ふ': 'fu', 'へ': 'he', 'ほ': 'ho', 'ば': 'ba', 'び': 'bi', 'ぶ': 'bu', 'べ': 'be', 'ぼ': 'bo',
    'ぱ': 'pa', 'ぴ': 'pi', 'ぷ': 'pu', 'ぺ': 'pe', 'ぽ': 'po',
    'ま': 'ma', 'み': 'mi', 'む': 'mu', 'め': 'me', 'も': 'mo', 'や': 'ya', 'ゆ': 'yu', 'よ': 'yo',
    'ら': 'ra', 'り': 'ri', 'る': 'ru', 'れ': 're', 'ろ': 'ro', 'わ': 'wa', 'を': 'o', 'ん': 'n',
    'ゃ': 'ya', 'ゅ': 'yu', 'ょ': 'yo',
  };

  /// Kana → Latin harfli okunuş (Hepburn; uzun ünlüler kanadaki gibi: とう → tou).
  static String romaji(String kana) {
    final s = toHiragana(kana);
    final out = StringBuffer();
    var twice = false;
    for (var i = 0; i < s.length; i++) {
      if (s[i] == 'っ') {
        twice = true;
        continue;
      }
      var r = i + 1 < s.length ? _pairs[s.substring(i, i + 2)] : null;
      if (r != null) {
        i++;
      } else {
        r = _single[s[i]] ?? '';
      }
      if (twice && r.isNotEmpty) out.write(r.startsWith('ch') ? 't' : r[0]);
      twice = false;
      out.write(r);
    }
    return out.toString();
  }

  static const _fold = {'ı': 'i', 'ş': 's', 'ç': 'c', 'ğ': 'g', 'ü': 'u', 'ö': 'o', 'â': 'a', 'î': 'i', 'û': 'u', 'ō': 'o', 'ū': 'u', '’': "'"};

  /// Büyük/küçük harf, Türkçe işaret ve katakana farkını yok sayar.
  static String fold(String s) {
    final low = toHiragana(s.trim().replaceAll('İ', 'i').replaceAll('I', 'i').toLowerCase());
    return low.split('').map((c) => _fold[c] ?? c).join();
  }

  /// Yazım farklarını eşitler: toukyou = tōkyō = tokyo, si = shi, matti = matchi.
  static String loose(String r) => r
      .replaceAll(RegExp(r"[\s'-]"), '')
      .replaceAll('si', 'shi')
      .replaceAll('tch', 'cch')
      .replaceAll('tti', 'cchi')
      .replaceAll('ti', 'chi')
      .replaceAll('tu', 'tsu')
      .replaceAll('ou', 'o')
      .replaceAll('oo', 'o')
      .replaceAll('uu', 'u');

  static final Map<String, (String, String)> _reading = {};

  /// Karelerde gösterilen ana okunuş: (hiragana, romaji).
  static (String, String) readingOf(Kanji k) => _reading.putIfAbsent(k.c, () {
        final r = Speech.primaryReading(k);
        return (r, romaji(r));
      });

  static List<Word>? _sorted;

  /// Bütün kelimeler, okunuş sırasıyla.
  static List<Word> get all => _sorted ??= [...Db.words]..sort((a, b) {
      final row = rows.indexOf(rowOf(a.r)).compareTo(rows.indexOf(rowOf(b.r)));
      if (row != 0) return row;
      final r = a.r.compareTo(b.r);
      return r != 0 ? r : a.id.compareTo(b.id);
    });

  static List<_Entry<Word>>? _words;
  static List<_Entry<Kanji>>? _kanji;

  static ({List<Word> words, List<Kanji> kanji}) search(String query) {
    final q = fold(query);
    if (q.isEmpty) return (words: const [], kanji: const []);
    final wi = _words ??= [for (final w in Db.words) _Entry(w, w.w, [w.r], w.tr, w.lv)];
    final ki = _kanji ??= [
      for (final k in Db.kanji)
        _Entry(k, k.c, [for (final r in [...k.on, ...k.kun]) toHiragana(Speech.clean(r))], [k.meaning, if (k.tr != null) ...k.en].join(', '), k.lv),
    ];
    return (words: _run(wi, q), kanji: _run(ki, q));
  }

  static List<T> _run<T>(List<_Entry<T>> entries, String q) {
    final lq = loose(q);
    final hits = <(int, int, _Entry<T>)>[];
    for (var i = 0; i < entries.length; i++) {
      final s = entries[i].score(q, lq);
      if (s != null) hits.add((s, i, entries[i]));
    }
    hits.sort((a, b) {
      if (a.$1 != b.$1) return a.$1.compareTo(b.$1);
      if (a.$3.lv != b.$3.lv) return b.$3.lv.compareTo(a.$3.lv); // kolay seviye önce
      if (a.$3.written.length != b.$3.written.length) return a.$3.written.length.compareTo(b.$3.written.length);
      return a.$2.compareTo(b.$2);
    });
    return [for (final h in hits.take(60)) h.$3.item];
  }

  /// Kelimenin geçtiği bir örnek cümle.
  static Sentence? exampleFor(Word w) {
    var end = w.w.length;
    while (end > 0 && !isKanjiChar(w.w[end - 1])) {
      end--;
    }
    final stem = w.w.substring(0, end), tail = w.w.substring(end);
    final r = w.r.endsWith(tail) ? w.r.substring(0, w.r.length - tail.length) : w.r;
    for (final s in Db.sentences) {
      if (s.s.any((g) => g.t == stem && g.r == r)) return s;
    }
    if (stem.split('').every(isKanjiChar)) return null;
    for (final s in Db.sentences) {
      if (s.s.map((g) => g.t).join().contains(stem)) return s;
    }
    return null;
  }
}

class _Entry<T> {
  _Entry(this.item, this.written, this.readings, String meaning, this.lv)
      : latin = [for (final r in readings) Lookup.loose(Lookup.romaji(r))],
        parts = [for (final p in Lookup.fold(meaning).split(',')) p.trim()];
  final T item;
  final String written;
  final List<String> readings, latin, parts;
  final int lv;

  /// Küçük olan daha iyi; null eşleşme yok.
  int? score(String q, String lq) {
    if (written == q || readings.contains(q) || parts.contains(q)) return 0;
    if (latin.contains(lq)) return 1;
    if (written.startsWith(q) || readings.any((r) => r.startsWith(q))) return 1;
    if (parts.any((p) => p.startsWith(q))) return 2;
    if (written.contains(q) || q.contains(written)) return 3;
    if (lq.length >= 2 && latin.any((r) => r.startsWith(lq))) return 3;
    if (parts.any((p) => p.contains(' $q') || p.contains('($q'))) return 4;
    if (q.length >= 3 && parts.any((p) => p.contains(q))) return 5;
    return null;
  }
}
