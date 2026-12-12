import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data.dart';
import 'fsrs.dart';
import 'theme.dart';

enum KanjiStatus { fresh, review, learned }

enum SessionStep { learn, write, review, quiz, done }

String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Günlük ders oturumu: hangi gün, hangi yeni kanjiler, hangi adımda.
class SessionData {
  SessionData(this.date, this.kanji, this.step);
  final String date;
  final List<String> kanji;
  SessionStep step;

  Map<String, dynamic> toJson() => {'date': date, 'kanji': kanji, 'step': step.index};
  factory SessionData.fromJson(Map<String, dynamic> j) =>
      SessionData(j['date'] as String, List<String>.from(j['kanji'] as List), SessionStep.values[j['step'] as int]);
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

  String name = 'Kerem';
  String themeId = 'ivory';
  int accent = 0;
  int dailyNew = 5;
  bool furigana = true;
  int level = 5;
  Avatar avatar = const Avatar('fuji', '道', 'shu');
  final Map<String, SrsCard> cards = {};
  final Map<String, int> days = {};
  SessionData? session;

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
        if (j['avatar'] != null) s.avatar = Avatar.fromJson(j['avatar'] as Map<String, dynamic>);
        (j['cards'] as Map<String, dynamic>? ?? {}).forEach((k, v) => s.cards[k] = SrsCard.fromJson(v as Map<String, dynamic>));
        (j['days'] as Map<String, dynamic>? ?? {}).forEach((k, v) => s.days[k] = v as int);
        if (j['session'] != null) s.session = SessionData.fromJson(j['session'] as Map<String, dynamic>);
      } catch (_) {
        // Bozuk kayıt: varsayılanlarla devam.
      }
    }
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
        'cards': cards.map((k, v) => MapEntry(k, v.toJson())),
        'days': days,
        if (session != null) 'session': session!.toJson(),
      }),
    );
  }

  void update(void Function(AppState s) fn) {
    fn(this);
    _save();
    notifyListeners();
  }

  // ---------- İlerleme ----------
  KanjiStatus status(String c) {
    final card = cards[c];
    if (card == null) return KanjiStatus.fresh;
    return card.state == CardState.review ? KanjiStatus.learned : KanjiStatus.review;
  }

  List<String> dueChars([DateTime? now]) {
    final n = now ?? DateTime.now();
    final list = cards.entries.where((e) => !e.value.due.isAfter(n)).toList()..sort((a, b) => a.value.due.compareTo(b.value.due));
    return list.map((e) => e.key).toList();
  }

  int learnedIn(int lv) => Db.ofLevel(lv).where((k) => status(k.c) == KanjiStatus.learned).length;

  void introduce(Iterable<String> chars) => update((s) {
        for (final c in chars) {
          s.cards.putIfAbsent(c, () => SrsCard.fresh(DateTime.now()));
        }
      });

  void review(String c, Mark mark) => update((s) {
        final now = DateTime.now();
        s.cards[c] = Fsrs.next(s.cards[c] ?? SrsCard.fresh(now), mark, now);
        _bumpDay();
      });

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
    final fresh = Db.ofLevel(level).where((k) => !cards.containsKey(k.c) && Db.strokes(k.c) != null).take(dailyNew).map((k) => k.c).toList();
    final s = SessionData(today, fresh, fresh.isEmpty ? SessionStep.review : SessionStep.learn);
    session = s; // build sırasında çağrılabilir: dinleyicileri tetiklemeden kaydet
    _save();
    return s;
  }

  void setStep(SessionStep step) => update((s) => s.session?.step = step);
}

/// Durumu ağaca yayan sarmalayıcı.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
