# Ekranlar

Her ekranın birebir görsel kaynağı `design/` klasöründe (dosya adı parantez içinde). Telefon çerçevesi 390 px genişlik; ekranlar kaydırılabilir olmalı.

## Gezinme haritası

```
Alt sekmeler: Bugün · Seviyeler · Tekrar · Yazılış

Bugün ──► Bugünkü çalışmaya başla ──► Bugünkü ders ──► 1 Yeni kanjiler → Kanji detayı
  │                                                  ├► 2 Yazılış
  │                                                  ├► 3 Tekrar
  │                                                  └► 4 Test
  ├─► Seviye haritası "Seviyeler" ──► Seviyeler
  ├─► Günün kanjisi ──► Kanji detayı ──► Örnek cümleler
  ├─► Yazılışı çalış ──► Yazılış
  └─► Avatar (üst sağ) ──► Profil ──► Profil fotoğrafı

Seviyeler ──► kanji karosu → Kanji detayı
          └─► "N5 testine başla" → Test (okunuş) → Sonraki soru → Test (kanji seçimi)
```

Alt sekme çubuğu: Bugün, Seviyeler, Kanji detayı, Örnek cümleler, Yazılış, Tekrar, Bugünkü ders ve Profil ekranlarında görünür. Test ve Profil fotoğrafı odaklı görevlerdir; sekme çubuğu yok, sol üstte kapat (×).

## Ortak bileşenler

- **AppHeader** — logo (ink kare, 道, sağ üst köşede turuncu kıvrım), "Kanjidō" + küçük 漢字道, sağda arama ve avatar.
- **SubHeader** — geri/kapat düğmesi + başlık + sağda isteğe bağlı mono bilgi.
- **TabBar** — 4 sekme, aktif olanın ikonunun arkasında `surface2` hap.
- **Avatar** (`design/Avatar.dc.html`) — 12 illüstrasyon + kanji mührü. Props: `kind`, `kanji`, `tint`, `size`.
- **HankoStamp** — hafif eğik (−4°), vurgu renginde kenarlıklı kare, dikey yazı (七日 = 7 günlük seri).
- **KanjiGrid** — kesik çizgili artı kılavuzlu kare; içinde KanjiVG çizgileri; isteğe bağlı numaralar, ensō.
- **SectionHeader** — 1px ink üst çizgi + Inter Tight 22 başlık + sağda Noto Serif JP Japonca etiket.
- **Segmented** — `surface2` iz, seçili parça ink.
- **MarkButtons** — Bildim / Emin değilim / Bilemedim (ok/warn/bad soft dolgular, altında mono aralık).

## Bugün (AcademicMenu.dc.html)
- Tarih + "Tekrar hoş geldin, {ad}" + HankoStamp (seri gün sayısı, kanji rakamlarıyla).
- **Bugünkü çalışmaya başla** düğmesi (ink dolgu, solda vurgu renginde daire içinde oynat ikonu, altında "5 yeni · 12 tekrar · ~15 dk") → Bugünkü ders.
- **Seviye haritası** (imza görsel): dağ, N5→N1 durakları; mevcut durak vurgu renginde ve halkalı, geçilen yol düz, kalanı kesikli. Altında "N5 durağındasın · %65", "Sıradaki durak: N4 · Temel", "Seviyeler ›".
- **Günün kanjisi** kartı: KanjiGrid (ensō + numaralı çizgiler), anlam (altında fırça izi), 音/訓 okunuşları, çizgi sayısı + radikal, bir örnek cümle + çevirisi, "Yazılışı çalış" + "Diğer örnek cümleler".

## Bugünkü ders (Session.dc.html)
- Küçük başlık "CUMARTESİ · N5", başlık "Bugünkü ders", dikey 今日の稽古.
- 4 adım, kesik çizgili patikayla bağlı numaralı duraklar: Yeni kanjiler (5 kanji karosu) · Yazılış · Tekrar (12 kart) · Test (10 soru). Her adımda tahmini dakika. Aktif adım vurgu renginde.
- "Başla" (büyük, ink) ve "Yalnızca tekrar yap" bağlantısı.
- Oturum ilerlemesi saklanır; adımlar tamamlandıkça işaretlenir.

## Seviyeler (Levels.dc.html)
- Başlık "Seviyeler" + dikey 漢字表.
- N5…N1 segmenti; seçili seviyenin adı, öğrenilen/toplam, %, ince ilerleme çizgisi, "N5 testine başla".
- Renk açıklaması: Öğrenildi (ok nokta) · Tekrarda (warn nokta) · Yeni (boş halka).
- 5 sütunlu kanji ızgarası (Klee One 28 + küçük anlam), durum noktası sağ üstte. "80 kanjinin tümünü göster".

## Kanji detayı (KanjiDetail.dc.html)
- 150 px KanjiGrid (numaralı), sağında "N5 · 4 ÇİZGİ", anlam (Inter Tight 28), On/Kun okunuşları, radikal.
- Adım adım yazılış şeridi: her karede önceki çizgiler ink, yeni çizgi vurgu renginde.
- "Animasyonu oynat" (KanjiVG yollarını sırayla çizen animasyon) + "Kendin yaz" → Yazılış.
- **Kelimeler 言葉**: kelime (kanji vurgulu) + okunuş + anlam.
- "Örnek cümleler ›" (sayı ile).

## Örnek cümleler (Sentences.dc.html)
- Üstte furigana aç/kapa (ふりがな).
- Kanji karosu + "日 geçen 5 cümle".
- Cümle kartları: furiganalı cümle (Klee One 19, `<ruby>` karşılığı), çalışılan kanji vurgulu; Türkçe çeviri (Source Serif italik); altında cümledeki kanjiler; sağda dinle düğmesi.

## Yazılış (Practice.dc.html)
- "Bugünkü set · 2 / 6", başlık, sağda kanji + anlam + çizgi sayısı.
- Segment: İzle · Kılavuzlu · Serbest.
- 330 px yazma alanı: kılavuz çizgileri, soluk hayalet kanji, kullanıcının çizdikleri ink; Kılavuzlu modda sıradaki çizginin başlangıç noktası + kesikli ok (vurgu renginde).
- Çizgi ilerleme göstergesi (4 kısa çubuk), Geri al · Temizle · Kontrol et.
- Kontrol: kullanıcı çizgisinin sırası, yönü ve kabaca şekli KanjiVG yolu ile karşılaştırılır (başlangıç/bitiş noktası mesafesi + yön).
- Sıradaki kanjiler şeridi.

## Tekrar (Review.dc.html)
- "Bugün tekrar zamanı gelen 12 kart", başlık, "4 / 12".
- 12 parçalı ilerleme çubuğu (sonuçlara göre renkli).
- Kart: "N5 · KANJİ → ANLAM", büyük kanji (Klee One ~118), dokununca arka yüz: anlam, açıklama, okunuşlar, bir kelime.
- MarkButtons (FSRS ile sonraki aralık hesaplanır ve butonun altında gösterilir).

## Test — okunuş (Quiz.dc.html)
- "N5 testi", "3 / 10", ince ilerleme çizgisi.
- "S3 · OKUNUŞ", soru, altı çizili kelimeli cümle, 4 şık (A–D, BIZ UDPGothic). Seçince doğru/yanlış renklenir, açıklama çıkar.
- "Sonraki soru", "Testi bitir".

## Test — kanji seçimi (QuizKanji.dc.html)
- "S4 · KANJİ SEÇİMİ", "Boşluğa hangi kanji gelmeli?", cümlede boşluk + üstünde okunuş (vurgu renginde furigana).
- 2×2 büyük kanji karoları. Cevaplanınca boşluk doğru kanjiyle dolar; altta dört kanjinin okunuşu ve anlamı.
- Çeldirici üretimi: aynı okunuşa sahip seviyeye uygun kanjiler + şekil olarak benzer kanjiler (ortak bileşen/radikal).

## Profil ve temalar (Profile.dc.html)
- Avatar (köşede kalem rozeti → Profil fotoğrafı), ad, seviye, dikey 記録.
- İstatistik: öğrenilen kanji · seri (alev ikonu) · bekleyen tekrar.
- Son 20 hafta çalışma takvimi (7 satır ısı haritası).
- **Ayarlar 設定**: Tema (8 tema 4×2 karo, her karoda temanın kanjisi ve vurgu noktası) · Vurgu rengi (yalnız Açık/Fildişi/Gece) · Günlük yeni kanji (3/5/10) · ふりがな göster · Günlük hatırlatıcı saati.
- Ayrıca eklenecek: **Hakkında / Jenerik** satırı (veri ve ses lisansları).

## Profil fotoğrafı (AvatarPicker.dc.html)
- Büyük önizleme + ad + Japonca alt satır.
- **Manzaralar 風景**: Fuji, Kyoto, Miyajima, Furano, Okinawa, Tokyo.
- **Kültür 文化**: Turna, Koi, Daruma, Fener, Sakura, Dalga.
- **Sevdiğin kanji 好きな漢字**: 道 夢 和 心 力 空 + kendi kanjini yaz (son karakter alınır) + mühür rengi (washi, shu, ai, matcha, sumi).
- "Kaydet".
