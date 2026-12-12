# Kanjidō 漢字道

JLPT N5'ten N1'e kanji öğrenme uygulaması — **Flutter** (Android öncelikli).

- **Bugünkü ders:** tek ekranda sırayla Öğren → Yaz → Tekrar → Test. Yarıda bırakılırsa aynı adımdan sürer.
- **Yazılış sırası:** KanjiVG çizgileriyle numaralı gösterim, animasyon ve parmakla yazma (İzle / Kılavuzlu / Serbest). Her çizginin sırası, yönü ve biçimi kontrol edilir.
- **Kullanım:** Furiganalı örnek cümleler; cümleler yalnızca o seviyeye kadarki kanjileri içerir (veri hattı denetler). Cihazın Japonca sesiyle dinleme.
- **Tekrar:** FSRS-4.5 aralıklı tekrar (Bildim / Emin değilim / Bilemedim).
- **Test:** okunuş ve "boşluğa hangi kanji" soruları (eş sesli ve görünüşü benzer çeldiriciler).
- 8 tema (Açık, Fildişi, Gece + Sakura, Matcha, Aizome, Sumi, Momiji), Japon manzaralı/kültürel avatarlar ve kanji mührü.

## Çalıştırma

```bash
flutter create --platforms=android --org com.formulasea --project-name kanjido .   # android/ klasörü (git'te tutulmuyor)
python3 tool/patch_android.py .   # uygulama adı + simge (Pillow gerekir)
flutter run
```

## APK

`android-flutter` dalına her push'ta GitHub Actions analiz + test + `flutter build apk` çalıştırır ve APK'yı **Releases** altına `flutter-apk-N` olarak koyar.

## Veri

`assets/data/*.json` dosyaları `scripts/build-data.mjs` ile üretilir (`node scripts/build-data.mjs --strict`). Kaynaklar ve lisanslar: `docs/`.

- KANJIDIC (EDRDG, CC BY-SA 4.0), kanji-data (MIT), JLPT seviyeleri: Jonathan Waller (CC BY)
- Yazılış: KanjiVG, Ulrich Apel (CC BY-SA 3.0)
- Yazı tipleri: SIL OFL 1.1 (`assets/fonts/OFL.txt`)
