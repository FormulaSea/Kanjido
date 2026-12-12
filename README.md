# Kanjidō 漢字道

JLPT N5'ten N1'e kanji öğrenme uygulaması (Android öncelikli, Expo + React Native + TypeScript).

- **Yazılış sırası:** KanjiVG çizgileriyle numaralı gösterim, animasyon ve parmakla yazma (İzle / Kılavuzlu / Serbest). Her çizginin sırası, yönü ve biçimi kontrol edilir.
- **Kullanım:** Furiganalı örnek cümleler; cümleler yalnızca o seviyeye kadarki kanjileri içerir (veri hattı bunu denetler).
- **Tekrar:** FSRS aralıklı tekrar (Bildim / Emin değilim / Bilemedim).
- **Test:** okunuş ve kanji seçimi soruları (eş sesli ve görünüşü benzer çeldiriciler).
- **Bugünkü ders:** yeni kanjiler → yazılış → tekrar → test.
- 8 tema (Açık, Fildişi, Gece + Sakura, Matcha, Aizome, Sumi, Momiji), Japon manzaralı/kültürel avatarlar ve kanji mührü.

## Çalıştırma

```bash
npm install
npx expo start
```

Telefonda **Expo Go** uygulamasıyla terminaldeki QR kodu tara. Bilgisayar ve telefon aynı ağda olmalı (olmuyorsa `npx expo start --tunnel`).

## Android APK

```bash
npx eas-cli@latest login
npx eas-cli@latest build -p android --profile preview
```

Derleme bulutta yapılır; bitince APK indirme bağlantısı verilir.

## Veri

`node scripts/build-data.mjs --strict` veriyi `src/data/generated/` altına üretir ve denetler.

| Kaynak | İçerik | Lisans |
|---|---|---|
| [KanjiVG](https://github.com/KanjiVG/kanjivg) | Çizgi yolları ve sırası | CC BY-SA 3.0 |
| [kanji-data](https://github.com/davidluzgouveia/kanji-data) (KANJIDIC + JLPT seviyeleri) | Okunuş, çizgi sayısı, İngilizce anlam, seviye | Veri: KANJIDIC © EDRDG CC BY-SA 4.0; seviyeler: J. Waller CC BY; betikler MIT |
| `content/` | Türkçe anlamlar, kelimeler, örnek cümleler | Kanjidō |

Şu an N5 (79 kanji) tam içerikli; N4 için çizgi verisi var, Türkçe anlam/cümleler henüz yok. N3–N1 kanjileri İngilizce anlamla listelenir.

İçerik eklemek: `content/tr-meanings.json`, `content/words.tsv`, `content/sentences.tsv` dosyalarını düzenle (`[漢字|かな]` biçimi), sonra veri hattını çalıştır. Hedef seviyeyi aşan bir kanji kullanılırsa betik hata verir.

## Yapı

```
src/app/            ekranlar (expo-router)
src/components/     ortak bileşenler (KanjiStrokes, Ruby, MountainMap, Avatar…)
src/data/           veri ve soru üreticileri
src/store/app.ts    ayarlar, ilerleme, FSRS (AsyncStorage'da saklanır)
src/theme/          temalar ve yazı tipleri
docs/design/        onaylanmış tasarım kaynakları
```
