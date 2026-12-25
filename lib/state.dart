import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data.dart';
import 'fsrs.dart';
import 'mastery.dart';
import 'planner.dart';
import 'speech.dart';
import 'theme.dart';

enum SessionStep { learn, write, review, quiz, done }

String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Günlük ders oturumu: hangi gün, hangi yeni kanjiler, hangi adımda.
class SessionData {
  SessionData(this.date, this.kanji, this.step, [this.note]);
  final String date;
  final List<String> kanji;
  SessionStep step;
  final String? note; // yeni kanji sayısı neden azaltıldı

  Map<String, dynamic> toJson() => {'date': date, 'kanji': kanji, 'step': step.index, if (note != null) 'note': note};
  factory SessionData.fromJson(Map<String, dynamic> j) =>
      SessionData(j['date'] as String, List<String>.from(j['kanji'] as List), SessionStep.values[j['step'] as int], j['note'] as String?);
}

class Avatar {
  const Avatar(this.kind, this.kanji, this.tint);
  final String kind; // fuji, kyoto, … veya 'kanji'
  final String kanji;
  final String tint; // washi, shu, ai, matcha, sumi
  Map<String, dynamic> toJson() => {'kind': kind, 'kanji': kanji, 'tint': tint};
  factory Avatar.fromJson(Map<String, dynamic> j) => Avatar(j['kind'] as String, j['kanji'] as String, j['tint'] as String);
}

/// Uygulamanın tüm kalıcı durumu.
class AppState extends ChangeNotifier {
  AppState(this._prefs);
  final SharedPreferences _prefs;

  String name = '';
  String themeId = 'ivory';
  int accent = 0;
  int dailyNew = 5;
  bool furigana = true;
  int level = 5;
  Avatar avatar = const Avatar('fuji', '道', 'shu');
  bool autoSpeak = true;
  int speechRate = 1; // 0 çok yavaş, 1 yavaş, 2 normal
  int penSize = 1; // 0 ince, 1 orta, 2 kalın
  String background = 'mountain';
  bool hideLearned = false;
  double gridTile = 68;

  /// Seviye karelerindeki okunuş: 0 kapalı, 1 hiragana, 2 romaji.
  int gridReading = 1;
  final Map<String, SrsCard> cards = {}; // tanıma (anlam + okunuş)
  final Map<String, SrsCard> writing = {}; // yazma becerisi, ayrı takvim
  final List<int> recent = []; // son tekrar işaretleri (Mark.index)
  final Map<String, int> days = {};
  SessionData? session;

  bool get onboarded => name.isNotEmpty;
  Set<String> get known => cards.keys.toSet();

  Kt get t => Kt(paletteById(themeId), accent);

  static Future<AppState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final s = AppState(prefs);
    final raw = prefs.getString('kanjido');
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        s.name = j['name'] as String? ?? s.name;
        s.themeId = j['theme'] as String? ?? s.themeId;
        s.accent = j['accent'] as int? ?? 0;
        s.dailyNew = j['dailyNew'] as int? ?? 5;
        s.furigana = j['furigana'] as bool? ?? true;
        s.level = j['level'] as int? ?? 5;
        s.autoSpeak = j['autoSpeak'] as bool? ?? true;
        s.speechRate = j['speechRate'] as int? ?? 1;
        s.penSize = j['penSize'] as int? ?? 1;
        s.background = j['background'] as String? ?? 'mountain';
        s.hideLearned = j['hideLearned'] as bool? ?? false;
        s.gridTile = (j['gridTile'] as num?)?.toDouble() ?? 68;
        s.gridReading = (j['gridReading'] as int?) ?? 1;
        (j['writing'] as Map<String, dynamic>? ?? {}).forEach((k, v) => s.writing[k] = SrsCard.fromJson(v as Map<String, dynamic>));
        s.recent.addAll(List<int>.from(j['recent'] as List? ?? const []));
        if (j['avatar'] != null) s.avatar = Avatar.fromJson(j['avatar'] as Map<String, dynamic>);
        (j['cards'] as Map<String, dynamic>? ?? {}).forEach((k, v) => s.cards[k] = SrsCard.fromJson(v as Map<String, dynamic>));
        (j['days'] as Map<String, dynamic>? ?? {}).forEach((k, v) => s.days[k] = v as int);
        if (j['session'] != null) s.session = SessionData.fromJson(j['session'] as Map<String, dynamic>);
      } catch (_) {
        // Bozuk kayıt: varsayılanlarla devam.
      }
    }
    Speech.rateIndex = s.speechRate;
    return s;
  }

  void _save() {
    _prefs.setString(
      'kanjido',
      jsonEncode({
        'name': name,
        'theme': themeId,
        'accent': accent,
        'dailyNew': dailyNew,
        'furigana': furigana,
        'level': level,
        'avatar': avatar.toJson(),
        'autoSpeak': autoSpeak,
        'speechRate': speechRate,
        'penSize': penSize,
        'background': background,
        'hideLearned': hideLearned,
        'gridTile': gridTile,
        'gridReading': gridReading,
        'cards': cards.map((k, v) => MapEntry(k, v.toJson())),
        'writing': writing.map((k, v) => MapEntry(k, v.toJson())),
        'recent': recent,
        'days': days,
        if (session != null) 'session': session!.toJson(),
      }),
    );
  }

  void update(void Function(AppState s) fn) {
    fn(this);
    Speech.rateIndex = speechRate;
    _save();
    notifyListeners();
  }

  // ---------- İlerleme ----------
  KanjiStatus status(String c) {
    return Mastery.of(cards[c], writing[c]);
  }

  /// "Bunu biliyorum" işaretini koyar ya da kaldırır (Seviyeler, kanji detayı, ders).
  void setKnown(Iterable<String> chars, bool known) => update((s) {
        final now = DateTime.now();
        for (final c in chars) {
          final card = s.cards[c];
          if (known) {
            if (!s.status(c).isKnown) s.cards[c] = Mastery.mark(card, c, now);
          } else if (card?.marked == 2) {
            s.cards.remove(c); // işaretten önceki hâli: hiç çalışılmamış
          } else if (card != null && card.marked != null) {
            card.marked = null;
            card.due = now;
          }
        }
      });

  /// Derste "Zaten biliyorum": kanjiyi işaretler, yerine sıradaki yeni kanjiyi koyar.
  void skipInSession(String c) {
    final ses = session;
    if (ses == null) return;
    final i = ses.kanji.indexOf(c);
    if (i < 0) return;
    final next = Planner.nextNew({...known, ...ses.kanji}, level, 1).firstOrNull;
    if (next == null) {
      ses.kanji.removeAt(i);
    } else {
      ses.kanji[i] = next;
    }
    setKnown([c], true);
  }

  List<String> dueChars([DateTime? now]) {
    final n = now ?? DateTime.now();
    final list = cards.entries.where((e) => !e.value.due.isAfter(n)).toList()..sort((a, b) => a.value.due.compareTo(b.value.due));
    return list.map((e) => e.key).toList();
  }

  /// Bilinen (elle işaretlenenler dahil) kanji sayısı.
  int knownIn(int lv) => Db.ofLevel(lv).where((k) => status(k.c).isKnown).length;

  /// Çalışılmaya başlanmış ama henüz bilinmeyenler.
  int learningIn(int lv) => Db.ofLevel(lv).where((k) => cards.containsKey(k.c) && !status(k.c).isKnown).length;

  void introduce(Iterable<String> chars) => update((s) {
        for (final c in chars) {
          s.cards.putIfAbsent(c, () => SrsCard.fresh(DateTime.now()));
        }
      });

  void review(String c, Mark mark) => update((s) {
        final now = DateTime.now();
        final old = (s.cards[c] ?? SrsCard.fresh(now)).copy();
        old.okDays = Mastery.okDays(old); // eski kayıt: tahmin, kart değişmeden önce sabitlenir
        if (mark == Mark.again) Mastery.miss(old);
        final card = Fsrs.next(old, mark, now);
        if (mark == Mark.good) Mastery.success(card, dayKey(now));
        s.cards[c] = card;
        s.recent.add(mark.index);
        if (s.recent.length > 40) s.recent.removeAt(0);
        _bumpDay();
      });

  /// Testte doğru: bugün hatırlandı sayılır (aralık değişmez).
  void strong(Iterable<String> chars) => update((s) {
        for (final c in chars) {
          final card = s.cards[c];
          if (card != null) Mastery.success(card, dayKey(DateTime.now()));
        }
      });

  /// Testte yanlış: kart hemen tekrar destesine döner, ustalık bir basamak iner.
  void weak(Iterable<String> chars) => update((s) {
        final now = DateTime.now();
        for (final c in chars) {
          final card = s.cards[c];
          if (card == null) continue;
          Mastery.miss(card);
          if (card.due.isAfter(now)) card.due = now;
        }
      });

  /// Yazma sonucu: kılavuzla yazmak "emin değilim" sayılır (kısa aralık),
  /// serbest ve hatasız yazmak "bildim". Fazla hata ya da ipucu "bilemedim".
  void recordWriting(String c, {required int mistakes, required bool guided}) => update((s) {
        final now = DateTime.now();
        final mark = mistakes > 2 ? Mark.again : (guided || mistakes > 0 ? Mark.hard : Mark.good);
        s.writing[c] = Fsrs.next(s.writing[c] ?? SrsCard.fresh(now), mark, now);
        _bumpDay();
      });

  /// Yazılış sekmesinin sırası ve her kanjinin neden orada olduğu.
  List<(String, WriteReason)> writingQueue({int max = 8}) {
    final now = DateTime.now();
    final today = dayKey(now);
    final out = <(String, WriteReason)>[];
    final seen = <String>{};
    void add(String c, WriteReason r) {
      if (out.length >= max || seen.contains(c) || Db.strokes(c) == null) return;
      seen.add(c);
      out.add((c, r));
    }

    bool writtenToday(String c) {
      final w = writing[c]?.lastReview;
      return w != null && dayKey(w) == today;
    }

    final ses = session;
    if (ses != null && ses.date == today) {
      for (final c in ses.kanji) {
        if (!writtenToday(c)) add(c, WriteReason.today);
      }
    }
    final due = writing.entries.where((e) => !e.value.due.isAfter(now)).toList()..sort((a, b) => a.value.due.compareTo(b.value.due));
    for (final e in due) {
      add(e.key, WriteReason.due);
    }
    if (out.length < 4) {
      for (final c in cards.keys) {
        if (!writing.containsKey(c) && cards[c]!.marked == null) add(c, WriteReason.unwritten);
      }
    }
    if (out.isEmpty) {
      for (final c in Planner.nextNew(known, level, 3)) {
        add(c, WriteReason.next);
      }
    }
    return out;
  }

  void touchDay() => update((s) => s._bumpDay());

  void _bumpDay() {
    final k = dayKey(DateTime.now());
    days[k] = (days[k] ?? 0) + 1;
  }

  int get streak {
    var n = 0;
    var d = DateTime.now();
    if (days[dayKey(d)] == null) d = d.subtract(const Duration(days: 1));
    while (days[dayKey(d)] != null) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  // ---------- Günlük ders ----------
  /// Bugünün oturumunu döndürür; yoksa yeni kanjileri seçip başlatır.
  SessionData todaySession() {
    final today = dayKey(DateTime.now());
    final cur = session;
    if (cur != null && cur.date == today) return cur;
    final (n, note) = Planner.newCountToday(dailyNew: dailyNew, due: dueChars().length, recent: recent);
    final fresh = Planner.nextNew(known, level, n);
    // Seviye bittiyse bir sonrakine geç.
    final lvs = fresh.map((c) => Db.get(c)!.lv);
    if (lvs.isNotEmpty && lvs.every((l) => l < level)) level = lvs.first;
    final s = SessionData(today, fresh, fresh.isEmpty ? SessionStep.review : SessionStep.learn, note);
    session = s; // build sırasında çağrılabilir: dinleyicileri tetiklemeden kaydet
    _save();
    return s;
  }

  void setStep(SessionStep step) => update((s) => s.session?.step = step);

  /// Bugünkü dersi bitirdikten sonra birkaç kanji daha.
  SessionData extraSession(int n) {
    final more = Planner.nextNew(known, level, n);
    final s = SessionData(dayKey(DateTime.now()), more, more.isEmpty ? SessionStep.done : SessionStep.learn);
    update((st) => st.session = s);
    return s;
  }
}

/// Durumu ağaca yayan sarmalayıcı.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
