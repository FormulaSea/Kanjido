import 'dart:math';

import 'data.dart';
import 'fsrs.dart';

/// Öğrenme planı: hangi yeni kanji, ne kadar, hangi kanji yazılacak.
class Planner {
  Planner._();

  /// Kanjiyi oluşturan ve henüz bilinmeyen, aynı ya da daha kolay seviyedeki parçalar.
  static int missingParts(Kanji k, Set<String> known) => Db.elements(k.c).where((e) {
        if (e == k.c || known.contains(e)) return false;
        final p = Db.get(e);
        return p != null && p.lv >= k.lv;
      }).length;

  /// Öğretim sırası puanı (düşük = önce): sıklık, çizgi sayısı, bilinenlerle kelime/cümle kurabilme.
  /// Eksik parçası olan kanji, parçaları öğrenilene kadar bekler (nextNew).
  static double score(Kanji k, Set<String> known) {
    final word = Db.wordsFor(k.c).any((w) => w.k.every((c) => c == k.c || known.contains(c)));
    final sentence = Db.sentencesFor(k.c).any((s) => s.k.every((c) => c == k.c || known.contains(c)));
    return k.fr * 1.0 + k.st * 8 - (word ? 120 : 0) - (sentence ? 80 : 0);
  }

  /// Sıradaki [n] yeni kanji. Seviye bittiyse bir üst seviyeye geçer.
  static List<String> nextNew(Set<String> known, int level, int n) {
    final out = <String>[];
    final k = {...known};
    var lv = level;
    while (out.length < n && lv >= 1) {
      final pool = Db.ofLevel(lv).where((x) => !k.contains(x.c)).toList();
      if (pool.isEmpty) {
        lv--;
        continue;
      }
      Kanji? best;
      var bestParts = 1 << 30;
      var bestScore = double.infinity;
      for (final x in pool) {
        final parts = missingParts(x, k);
        if (parts > bestParts) continue;
        final s = score(x, k);
        if (parts < bestParts || s < bestScore) {
          bestParts = parts;
          bestScore = s;
          best = x;
        }
      }
      out.add(best!.c);
      k.add(best.c);
    }
    return out;
  }

  /// Bugün kaç yeni kanji: birikmiş tekrar ve son doğruluk oranına göre ayarlanır.
  static (int, String?) newCountToday({required int dailyNew, required int due, required List<int> recent}) {
    var n = dailyNew;
    String? note;
    final stop = max(40, dailyNew * 8), slow = max(20, dailyNew * 5);
    if (due >= stop) {
      n = 0;
      note = '$due tekrar birikmiş: bugün yeni kanji yok, önce tekrar.';
    } else if (due >= slow) {
      n = (dailyNew / 2).ceil();
      note = '$due tekrar birikmiş: yeni kanji $n ile sınırlandı.';
    }
    if (recent.length >= 15 && n > 1) {
      final miss = recent.where((m) => m == Mark.again.index).length / recent.length;
      if (miss > 0.35) {
        n = max(1, (n / 2).floor());
        note = 'Son tekrarlarda zorlandın (%${(miss * 100).round()} bilemedim): yeni kanji $n ile sınırlandı.';
      }
    }
    return (n, note);
  }
}

enum WriteReason { today, due, unwritten, next }

extension WriteReasonLabel on WriteReason {
  String get label => switch (this) {
        WriteReason.today => 'Bugün',
        WriteReason.due => 'Tekrar',
        WriteReason.unwritten => 'Yazılmadı',
        WriteReason.next => 'Sıradaki',
      };
}
