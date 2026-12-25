import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

class Kanji {
  Kanji(this.c, this.lv, this.st, this.fr, this.on, this.kun, this.en, this.tr, [this.rd]);
  final String c;
  final int lv, st, fr;
  final List<String> on, kun, en;
  final String? tr;

  /// Elle seçilmiş ana okunuş (content/primary-readings.json).
  final String? rd;

  String get meaning => tr ?? en.join(', ').toLowerCase();
  String get shortMeaning => meaning.split(',').first;

  factory Kanji.fromJson(Map<String, dynamic> j) => Kanji(
        j['c'] as String,
        j['lv'] as int,
        j['st'] as int,
        j['fr'] as int,
        List<String>.from(j['on'] as List),
        List<String>.from(j['kun'] as List),
        List<String>.from(j['en'] as List),
        j['tr'] as String?,
        j['rd'] as String?,
      );
}

class Word {
  Word(this.id, this.w, this.r, this.tr, this.lv, this.k);
  final int id, lv;
  final String w, r, tr;
  final List<String> k;
}

class Segment {
  const Segment(this.t, [this.r]);
  final String t;
  final String? r;
}

class Sentence {
  Sentence(this.id, this.s, this.tr, this.lv, this.k);
  final int id;
  final List<Segment> s;
  final String tr;
  final int lv;
  final List<String> k;
  String get plain => s.map((e) => e.t).join();
}

class StrokeData {
  StrokeData(this.paths, this.numbers);
  final List<String> paths;
  final List<(double, double)> numbers;
}

class LevelInfo {
  const LevelInfo(this.lv, this.name);
  final int lv;
  final String name;
}

const levels = [
  LevelInfo(5, 'Başlangıç'),
  LevelInfo(4, 'Temel'),
  LevelInfo(3, 'Orta'),
  LevelInfo(2, 'Orta-üst'),
  LevelInfo(1, 'İleri'),
];

bool isKanjiChar(String ch) {
  final c = ch.runes.first;
  return (c >= 0x4e00 && c <= 0x9fff) || (c >= 0x3400 && c <= 0x4dbf);
}

String toHiragana(String s) => String.fromCharCodes(s.runes.map((c) => (c >= 0x30a1 && c <= 0x30f6) ? c - 0x60 : c));

Map<String, StrokeData> _parseStrokes(String raw) {
  final s = jsonDecode(raw) as Map<String, dynamic>;
  return s.map((key, v) {
    final m = v as Map<String, dynamic>;
    return MapEntry(
      key,
      StrokeData(
        List<String>.from(m['p'] as List),
        (m['n'] as List).map((p) {
          final l = p as List;
          return ((l[0] as num).toDouble(), (l[1] as num).toDouble());
        }).toList(),
      ),
    );
  });
}

/// Uygulamaya gömülü tüm içerik.
class Db {
  Db._();
  static late List<Kanji> kanji;
  static late Map<String, Kanji> _byChar;
  static late Map<String, StrokeData> _strokes;
  static late Map<String, List<String>> _elements;
  static late List<Word> words;
  static late List<Sentence> sentences;

  static Future<void> load() async {
    Future<dynamic> read(String f) async => jsonDecode(await rootBundle.loadString('assets/data/$f'));
    final k = await read('kanji.json') as List;
    kanji = k.map((e) => Kanji.fromJson(e as Map<String, dynamic>)).toList();
    _byChar = {for (final x in kanji) x.c: x};
    // Çizgi verisi büyük (2211 kanji): arka planda çözülür, açılışı bekletmez.
    final strokesRaw = await rootBundle.loadString('assets/data/strokes.json');
    _strokes = await Isolate.run(() => _parseStrokes(strokesRaw));
    final el = await read('elements.json') as Map<String, dynamic>;
    _elements = el.map((key, v) => MapEntry(key, List<String>.from(v as List)));
    final w = await read('words.json') as List;
    words = w.map((e) {
      final m = e as Map<String, dynamic>;
      return Word(m['id'] as int, m['w'] as String, m['r'] as String, m['tr'] as String, m['lv'] as int, List<String>.from(m['k'] as List));
    }).toList();
    final se = await read('sentences.json') as List;
    sentences = se.map((e) {
      final m = e as Map<String, dynamic>;
      final segs = (m['s'] as List).map((x) {
        final sm = x as Map<String, dynamic>;
        return Segment(sm['t'] as String, sm['r'] as String?);
      }).toList();
      return Sentence(m['id'] as int, segs, m['tr'] as String, m['lv'] as int, List<String>.from(m['k'] as List));
    }).toList();
  }

  static final _byLevel = <int, List<Kanji>>{};
  static Map<String, List<Word>>? _wordIndex;
  static Map<String, List<Sentence>>? _sentenceIndex;

  static Kanji? get(String c) => _byChar[c];
  static List<Kanji> ofLevel(int lv) => _byLevel.putIfAbsent(lv, () => List.unmodifiable(kanji.where((k) => k.lv == lv)));
  static StrokeData? strokes(String c) => _strokes[c];
  static List<String> elements(String c) => _elements[c] ?? const [];
  static List<Sentence> sentencesFor(String c) {
    final idx = _sentenceIndex ??= () {
      final m = <String, List<Sentence>>{};
      for (final s in sentences) {
        for (final k in s.k.toSet()) {
          if (s.lv < (get(k)?.lv ?? 5)) continue; // kanjinin seviyesinden zor cümle gösterilmez
          (m[k] ??= []).add(s);
        }
      }
      return m;
    }();
    return idx[c] ?? const [];
  }

  /// Kanjinin kelimeleri: önce kendisi, sonra onunla başlayanlar, kısadan uzuna.
  static List<Word> wordsFor(String c) {
    final idx = _wordIndex ??= () {
      final m = <String, List<Word>>{};
      for (final w in words) {
        for (final k in w.k.toSet()) {
          if (w.lv < (get(k)?.lv ?? 5)) continue;
          (m[k] ??= []).add(w);
        }
      }
      m.forEach((k, list) {
        int rank(Word w) => w.w == k ? 0 : (w.w.startsWith(k) ? 1 : 2);
        list.sort((a, b) {
          final r = rank(a).compareTo(rank(b));
          return r != 0 ? r : a.w.length.compareTo(b.w.length);
        });
      });
      return m;
    }();
    return idx[c] ?? const [];
  }

  /// Okunuşun yalın hiragana biçimleri.
  static List<String> readingKeys(Kanji k) => [...k.on.map(toHiragana), ...k.kun.map((r) => r.replaceAll('-', ''))];
}

// ---------------- Test soruları ----------------
enum QType { meaning, reading, kanji }

class Question {
  Question({required this.type, this.sentence, this.target = 0, required this.kanji, required this.options, required this.answer, this.reading = '', this.notes = const []});
  final QType type;
  final Sentence? sentence; // anlam sorusunda yok
  final int target;
  final String kanji; // sorulan kanji(ler) — yanlışta tekrara döner
  final List<String> options;
  final String answer;
  final String reading;
  final List<(String, String, String)> notes; // kanji, okunuş, anlam
}

/// Soru üretici. Başlangıç dostu: sorular yalnızca bilinen kanjilerden,
/// cümleler en az bilinmeyen kanji içerenlerden seçilir (bilinmeyenlerin okunuşu gösterilir).
class QuizBuilder {
  QuizBuilder([int? seed]) : _rnd = Random(seed);
  final Random _rnd;
  final _used = <String>{};

  List<T> _shuffle<T>(Iterable<T> it) => it.toList()..shuffle(_rnd);

  /// [focus]: önce bunlar sorulur (bugünün kanjileri). [known]: öğrenilmiş kanjiler.
  /// [known] boşsa seviyenin tüm kanjileri hedef olabilir.
  List<Question> build(int level, {int count = 10, List<String> focus = const [], Set<String> known = const {}}) {
    final levelSet = Db.ofLevel(level).map((k) => k.c).toSet();
    final known0 = {...known, ...focus};
    final targets = known0.length >= 4 ? known0 : {...known0, ...levelSet};
    final out = <Question>[];
    // 1) Bugünün kanjileri için anlam soruları (en kolay).
    for (final c in focus) {
      if (out.length >= (count / 2).ceil()) break;
      final q = _meaning(c, targets, levelSet);
      if (q != null) out.add(q);
    }
    // 2) Cümle içinde okunuş ve kanji seçme.
    for (var n = 0; n < count * 4 && out.length < count; n++) {
      final q = n.isEven ? _reading(level, focus, known0, targets) : _kanjiChoice(level, focus, known0, targets);
      if (q != null) out.add(q);
    }
    // 3) Cümle bulunamadıysa diğer bilinen kanjilerden anlam sorusu.
    for (final c in _shuffle(targets)) {
      if (out.length >= count) break;
      final q = _meaning(c, targets, levelSet);
      if (q != null) out.add(q);
    }
    return out;
  }

  Question? _meaning(String c, Set<String> targets, Set<String> levelSet) {
    final k = Db.get(c);
    if (k == null || _used.contains('m:$c')) return null;
    final pool = targets.length >= 4 ? targets : {...targets, ...levelSet};
    final picks = <Kanji>[];
    for (final x in _shuffle(pool)) {
      final o = Db.get(x);
      if (o == null || o.c == c || o.shortMeaning == k.shortMeaning || picks.any((p) => p.shortMeaning == o.shortMeaning)) continue;
      picks.add(o);
      if (picks.length == 3) break;
    }
    if (picks.length < 3) return null;
    _used.add('m:$c');
    return Question(
      type: QType.meaning,
      kanji: c,
      options: _shuffle([k.shortMeaning, ...picks.map((p) => p.shortMeaning)]),
      answer: k.shortMeaning,
      notes: [k, ...picks].map((x) => (x.c, Db.readingKeys(x).take(2).join('・'), x.meaning)).toList(),
    );
  }

  /// Hedef segment dışındaki bilinmeyen kanji sayısı.
  int _unknown(Sentence s, int target, Set<String> known) =>
      s.s.asMap().entries.where((e) => e.key != target).expand((e) => e.value.t.split('')).where((ch) => isKanjiChar(ch) && !known.contains(ch)).length;

  /// Uygun (cümle, segment) adayları; en kolay olanlar önce.
  List<(Sentence, int)> _candidates(int level, List<String> focus, Set<String> known, Set<String> targets, bool Function(Segment) shape) {
    final list = <(Sentence, int, double)>[];
    for (final s in Db.sentences.where((s) => s.lv >= level)) {
      for (var i = 0; i < s.s.length; i++) {
        final seg = s.s[i];
        if (seg.r == null || !shape(seg)) continue;
        final ks = seg.t.split('').where(isKanjiChar).toList();
        if (ks.isEmpty || !ks.every(targets.contains)) continue;
        final unknown = _unknown(s, i, known);
        if (unknown > 3) continue;
        final hitsFocus = ks.any(focus.contains);
        final score = unknown * 10 + s.plain.length / 4 - (hitsFocus ? 40 : 0) + _rnd.nextDouble() * 6;
        list.add((s, i, score));
      }
    }
    list.sort((a, b) => a.$3.compareTo(b.$3));
    return [for (final e in list) (e.$1, e.$2)];
  }

  Question? _reading(int level, List<String> focus, Set<String> known, Set<String> targets) {
    final cands = _candidates(level, focus, known, targets, (seg) => seg.t.split('').any(isKanjiChar));
    for (final (s, i) in cands) {
      final seg = s.s[i];
      if (_used.contains('r:${seg.t}') || _used.contains('s:${s.id}')) continue;
      final answer = seg.r!;
      final chars = seg.t.split('');
      final combos = <String>[];
      final kanjiChars = chars.where(isKanjiChar).toList();
      // Kanjinin kendi okunuşlarının birleşimleri (ör. 日本 → にちほん, ひもと…) en güçlü çeldiriciler.
      var acc = [''];
      for (final ch in chars) {
        if (!isKanjiChar(ch)) {
          acc = [for (final a in acc) a + ch];
          continue;
        }
        final k = Db.get(ch);
        if (k == null) {
          acc = [];
          break;
        }
        final rs = Db.readingKeys(k).where((r) => r.isNotEmpty && r.length <= 4).toSet().take(4);
        acc = [for (final a in acc) for (final r in rs) a + r].take(40).toList();
      }
      combos.addAll(acc);
      final fromCombos = _shuffle(combos.where((c) => c != answer && (c.length - answer.length).abs() <= 2));
      final fromWords = _shuffle(Db.words.where((w) => w.r != answer && (w.r.length - answer.length).abs() <= 1 && w.w.split('').any(isKanjiChar)).map((w) => w.r));
      final distractors = <String>{...fromCombos.take(3), ...fromWords}..remove(answer);
      if (distractors.length < 3) continue;
      _used.add('r:${seg.t}');
      _used.add('s:${s.id}');
      return Question(
        type: QType.reading,
        sentence: s,
        target: i,
        kanji: kanjiChars.join(),
        options: _shuffle([answer, ...distractors.take(3)]),
        answer: answer,
      );
    }
    return null;
  }

  Question? _kanjiChoice(int level, List<String> focus, Set<String> known, Set<String> targets) {
    final levelKanji = Db.kanji.where((k) => k.lv >= level).toList();
    final knownKanji = levelKanji.where((k) => known.contains(k.c)).toList();
    final cands = _candidates(level, focus, known, targets, (seg) => seg.t.length == 1 && isKanjiChar(seg.t));
    for (final (s, i) in cands) {
      final seg = s.s[i];
      final target = Db.get(seg.t);
      if (target == null || _used.contains('k:${seg.t}') || _used.contains('s:${s.id}')) continue;
      final reading = seg.r!;
      final els = Db.elements(target.c);
      bool homophone(Kanji k) => k.c != target.c && Db.readingKeys(k).any((r) => r == reading || r.startsWith(reading));
      bool lookalike(Kanji k) {
        if (k.c == target.c) return false;
        final e2 = Db.elements(k.c);
        return e2.any(els.contains) || e2.contains(target.c) || els.contains(k.c);
      }

      final picks = <Kanji>[];
      void add(Iterable<Kanji> list, int n) {
        for (final k in _shuffle(list)) {
          if (picks.length >= 3 || n <= 0) break;
          if (!picks.contains(k) && k.c != target.c) {
            picks.add(k);
            n--;
          }
        }
      }

      // Önce bilinen kanjilerden çeldirici: başlangıçta tanımadığın şıklar kafa karıştırmasın.
      add(knownKanji.where(homophone), 1);
      add(knownKanji.where(lookalike), 1);
      add(knownKanji, 3);
      add(levelKanji.where(homophone), 2);
      add(levelKanji.where(lookalike), 2);
      add(levelKanji, 3);
      if (picks.length < 3) continue;
      _used.add('k:${seg.t}');
      _used.add('s:${s.id}');
      final options = _shuffle([target, ...picks]);
      return Question(
        type: QType.kanji,
        sentence: s,
        target: i,
        kanji: target.c,
        reading: reading,
        options: options.map((k) => k.c).toList(),
        answer: target.c,
        notes: options.map((k) => (k.c, Db.readingKeys(k).take(2).join('・'), k.meaning)).toList(),
      );
    }
    return null;
  }
}
