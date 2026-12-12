# design/

Onaylanmış Kanjidō tasarımının kaynak dosyaları (Claude'un tasarım tuvalinden). Her `*.dc.html` bir telefon ekranı (390 px genişlik).

| Dosya | Ekran |
|---|---|
| AcademicMenu.dc.html | Bugün (ana ekran) |
| Session.dc.html | Bugünkü ders |
| Levels.dc.html | Seviyeler |
| KanjiDetail.dc.html | Kanji detayı |
| Sentences.dc.html | Örnek cümleler |
| Practice.dc.html | Yazılış |
| Review.dc.html | Tekrar |
| Quiz.dc.html | Test — okunuş |
| QuizKanji.dc.html | Test — kanji seçimi |
| Profile.dc.html | Profil ve temalar (tema paletleri kodun içinde de var) |
| AvatarPicker.dc.html | Profil fotoğrafı seç |
| Avatar.dc.html | Ortak avatar bileşeni (12 SVG illüstrasyon + kanji mührü) |
| Material-alternative.dc.html | İlk Material taslağı (yalnızca referans, kullanılmayacak) |
| themes.json | 8 tema + ortak ölçüler |

Okuma notları:
- Stiller inline `style="…"` içinde; değerleri birebir al.
- `{{ad}}` = veri yer tutucusu, `<sc-for>` = liste, `<sc-if>` = koşul, `<dc-import name="Avatar" …>` = Avatar bileşeni.
- Alttaki `<script type="text/x-dc">` bloğu ekranın örnek verisini ve küçük etkileşimlerini içerir.
- Dosyalar tarayıcıda tek başına çalışmaz (tasarım tuvalinin çalışma zamanına bağlı); görsel kontrol için tuvalden PNG dışa aktarıp `design/png/` altına koyabilirsin.
