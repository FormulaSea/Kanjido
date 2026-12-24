import 'fsrs.dart';

/// Bir kanjinin ustalık aşaması. Tek ders yetmez: farklı günlerde hatırlamak gerekir.
enum KanjiStatus { fresh, learning, firm, known, master }

extension KanjiStatusInfo on KanjiStatus {
  String get label => switch (this) {
        KanjiStatus.fresh => 'Yeni',
        KanjiStatus.learning => 'Öğreniliyor',
        KanjiStatus.firm => 'Pekişiyor',
        KanjiStatus.known => 'Biliniyor',
        KanjiStatus.master => 'Usta',
      };
  bool get isKnown => index >= KanjiStatus.known.index;
}

/// Ustalık kuralları (iOS'taki Mastery.swift ile aynı).
///
/// Başarı günü ([SrsCard.okDays]): o gün tekrarda "Bildim" ya da testte doğru cevap.
/// Aynı gün kaç kez bilinirse bilinsin bir gün sayılır.
class Mastery {
  Mastery._();
  static const firmDays = 2, knownDays = 3, masterDays = 5;
  static const knownStability = 7.0, masterStability = 45.0;

  static KanjiStatus of(SrsCard? card, SrsCard? writing) {
    if (card == null) return KanjiStatus.fresh;
    final solid = card.state == CardState.review;
    final days = okDays(card);
    if (solid && days >= masterDays && card.stability >= masterStability && writing?.state == CardState.review) return KanjiStatus.master;
    if (card.marked != null) return KanjiStatus.known;
    if (solid && days >= knownDays && card.stability >= knownStability) return KanjiStatus.known;
    if (solid && days >= firmDays) return KanjiStatus.firm;
    return KanjiStatus.learning;
  }

  /// Eski kayıtlarda gün sayısı yok: aralığın büyüklüğünden tahmin edilir.
  static int okDays(SrsCard c) => c.okDays ?? (c.state != CardState.review ? 0 : (c.stability >= 21 ? 3 : (c.stability >= 7 ? 2 : 1)));

  static void success(SrsCard c, String today) {
    final n = okDays(c);
    c.okDays = c.okDay == today ? n : n + 1;
    c.okDay = today;
  }

  /// Unutulunca bir basamak geri düşer; "biliyorum" işareti de kalkar.
  static void miss(SrsCard c) {
    final n = okDays(c);
    c.okDays = ((n > knownDays ? knownDays : n) - 1).clamp(0, knownDays).toInt();
    if (c.marked != null) {
      c.marked = null;
      c.okDays = 0;
      if (c.stability > 3) c.stability = 3;
    }
  }

  /// Elle "biliyorum": derslerde sorulmaz, 2–5 hafta sonra bir kez yoklanır.
  /// Yoklama günleri kanjiye göre dağıtılır ki toplu işaretleme aynı güne yığılmasın.
  static SrsCard mark(SrsCard? old, String char, DateTime now) {
    final c = old?.copy() ?? SrsCard(due: now, stability: 30, difficulty: 5, reps: 1, state: CardState.review, lastReview: now, okDays: 0);
    c.marked = old == null ? 2 : 1;
    final check = now.add(Duration(days: 14 + char.runes.first % 21));
    if (c.due.isBefore(check)) c.due = check;
    return c;
  }

  /// Sıradaki aşama için ne gerektiği.
  static String hint(SrsCard? card, SrsCard? writing) {
    final st = of(card, writing);
    if (card == null) return 'Henüz çalışılmadı.';
    final days = okDays(card);
    if (st == KanjiStatus.master) return 'Uzun aralıklarla hatırlıyor ve ezbere yazıyorsun.';
    if (card.marked != null) return 'Bildiğini sen işaretledin. Birkaç hafta sonra bir kez sorulacak.';
    if (st == KanjiStatus.known) {
      final need = [
        if (days < masterDays) '${masterDays - days} farklı günde daha hatırla',
        if (card.stability < masterStability) 'uzun aralıklı tekrarları geç',
        if (writing?.state != CardState.review) 'kılavuzsuz, hatasız yaz',
      ];
      return 'Usta için: ${need.join(', ')}.';
    }
    if (days < knownDays) return 'Biliniyor için: ${knownDays - days} farklı günde daha hatırla.';
    return 'Biliniyor için: sıradaki tekrarı da geç.';
  }
}
