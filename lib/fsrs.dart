import 'dart:math';

/// Kart durumu.
enum CardState { learning, review, relearning }

enum Mark { good, hard, again }

/// FSRS-4.5 temel formülleriyle sadeleştirilmiş aralıklı tekrar kartı.
class SrsCard {
  SrsCard({required this.due, this.stability = 0, this.difficulty = 0, this.reps = 0, this.lapses = 0, this.state = CardState.learning, this.lastReview, this.okDays, this.okDay, this.marked});

  DateTime due;
  double stability;
  double difficulty;
  int reps;
  int lapses;
  CardState state;
  DateTime? lastReview;

  /// Kaç farklı günde hatırlandığı ve sonuncusu; eski kayıtlarda boş (bkz. Mastery).
  int? okDays;
  String? okDay;

  /// Elle "biliyorum": 1 zaten destedeydi, 2 kartı bu işaret oluşturdu.
  int? marked;

  factory SrsCard.fresh(DateTime now) => SrsCard(due: now, okDays: 0);

  Map<String, dynamic> toJson() => {
        'due': due.toIso8601String(),
        's': stability,
        'd': difficulty,
        'r': reps,
        'l': lapses,
        'st': state.index,
        if (lastReview != null) 'lr': lastReview!.toIso8601String(),
        if (okDays != null) 'ok': okDays,
        if (okDay != null) 'od': okDay,
        if (marked != null) 'mk': marked,
      };

  factory SrsCard.fromJson(Map<String, dynamic> j) => SrsCard(
        due: DateTime.parse(j['due'] as String),
        stability: (j['s'] as num).toDouble(),
        difficulty: (j['d'] as num).toDouble(),
        reps: j['r'] as int,
        lapses: j['l'] as int,
        state: CardState.values[j['st'] as int],
        lastReview: j['lr'] == null ? null : DateTime.parse(j['lr'] as String),
        okDays: j['ok'] as int?,
        okDay: j['od'] as String?,
        marked: j['mk'] as int?,
      );

  SrsCard copy() => SrsCard(due: due, stability: stability, difficulty: difficulty, reps: reps, lapses: lapses, state: state, lastReview: lastReview, okDays: okDays, okDay: okDay, marked: marked);
}

class Fsrs {
  static const w = [0.4872, 1.4003, 3.7145, 13.8206, 5.1618, 1.2298, 0.8975, 0.031, 1.6474, 0.1367, 1.0461, 2.1072, 0.0793, 0.3246, 1.587, 0.2272, 2.8755];
  static const _decay = -0.5;
  static const _factor = 19 / 81;
  static const retention = 0.9;
  static const maxDays = 3650;

  static int _grade(Mark m) => switch (m) { Mark.again => 1, Mark.hard => 2, Mark.good => 3 };

  static double _d0(int g) => (w[4] - (g - 3) * w[5]).clamp(1.0, 10.0).toDouble();

  static double _retrievability(double elapsedDays, double s) => pow(1 + _factor * elapsedDays / s, _decay).toDouble();

  static int _interval(double s) {
    final i = s / _factor * (pow(retention, 1 / _decay) - 1);
    return i.round().clamp(1, maxDays).toInt();
  }

  /// Kartı işaretler ve yeni durumunu döndürür (girdi değiştirilmez).
  static SrsCard next(SrsCard card, Mark mark, DateTime now) {
    final c = card.copy();
    final g = _grade(mark);
    final elapsed = c.lastReview == null ? 0.0 : now.difference(c.lastReview!).inMinutes / 1440.0;

    final first = c.reps == 0;
    if (first) {
      c.stability = w[g - 1];
      c.difficulty = _d0(g);
    } else {
      final r = _retrievability(max(elapsed, 0), c.stability);
      final dNew = c.difficulty - w[6] * (g - 3);
      c.difficulty = (w[7] * _d0(4) + (1 - w[7]) * dNew).clamp(1.0, 10.0).toDouble();
      if (g == 1) {
        c.stability = (w[11] * pow(c.difficulty, -w[12]) * (pow(c.stability + 1, w[13]) - 1) * exp(w[14] * (1 - r))).toDouble();
      } else {
        final hard = g == 2 ? w[15] : 1.0;
        c.stability = (c.stability * (exp(w[8]) * (11 - c.difficulty) * pow(c.stability, -w[9]) * (exp(w[10] * (1 - r)) - 1) * hard + 1)).toDouble();
      }
    }
    c.reps += 1;
    c.lastReview = now;

    if (g == 1) {
      if (c.state == CardState.review) c.lapses += 1;
      c.state = c.state == CardState.review ? CardState.relearning : CardState.learning;
      c.due = now.add(Duration(minutes: c.state == CardState.relearning ? 10 : 1));
    } else if (g == 2 && c.state != CardState.review) {
      c.due = now.add(const Duration(minutes: 6));
    } else {
      c.state = CardState.review;
      c.due = now.add(Duration(days: first ? 1 : _interval(c.stability))); // ilk dersten sonra ertesi gün yeniden sorulur
    }
    return c;
  }

  static String formatWait(SrsCard? card, Mark mark, DateTime now) {
    final n = next(card ?? SrsCard.fresh(now), mark, now);
    final mins = max(1, n.due.difference(now).inMinutes);
    if (mins < 60) return '$mins dk';
    final hours = (mins / 60).round();
    if (hours < 24) return '$hours sa';
    final days = (hours / 24).round();
    if (days < 31) return '$days gün';
    return '${(days / 30).round()} ay';
  }
}
