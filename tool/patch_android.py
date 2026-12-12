"""CI: `flutter create` ile üretilen android/ klasörünü Kanjidō için ayarlar.

- Uygulama adı: Kanjidō
- Başlatıcı simgesi (eski PNG + uyarlanabilir simge)
- flutter_tts için TTS servis sorgusu (Android 11+)
"""
import pathlib
import re
import sys

from PIL import Image

root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".")
res = root / "android/app/src/main/res"
tool = root / "tool"

manifest = root / "android/app/src/main/AndroidManifest.xml"
m = manifest.read_text()
m = re.sub(r'android:label="[^"]*"', 'android:label="Kanjidō"', m, count=1)
tts = '<intent>\n            <action android:name="android.intent.action.TTS_SERVICE"/>\n        </intent>'
if "TTS_SERVICE" not in m:
    if "<queries>" in m:
        m = m.replace("<queries>", "<queries>\n        " + tts, 1)
    else:
        m = m.replace("</manifest>", "    <queries>\n        " + tts + "\n    </queries>\n</manifest>")
perms = ["android.permission.INTERNET", "android.permission.REQUEST_INSTALL_PACKAGES"]
for perm in perms:
    if perm not in m:
        m = m.replace("<application", f'<uses-permission android:name="{perm}"/>\n    <application', 1)
manifest.write_text(m)

dens = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
icon = Image.open(tool / "icon.png").convert("RGBA")
layers = {n: Image.open(tool / f"android-icon-{n}.png").convert("RGBA") for n in ("foreground", "background", "monochrome")}
for d, f in dens.items():
    folder = res / f"mipmap-{d}"
    folder.mkdir(parents=True, exist_ok=True)
    s = round(48 * f)
    icon.resize((s, s), Image.LANCZOS).save(folder / "ic_launcher.png")
    a = round(108 * f)
    for n, im in layers.items():
        im.resize((a, a), Image.LANCZOS).save(folder / f"ic_launcher_{n}.png")

any_dpi = res / "mipmap-anydpi-v26"
any_dpi.mkdir(parents=True, exist_ok=True)
(any_dpi / "ic_launcher.xml").write_text(
    '<?xml version="1.0" encoding="utf-8"?>\n'
    '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
    '    <background android:drawable="@mipmap/ic_launcher_background"/>\n'
    '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
    '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>\n'
    '</adaptive-icon>\n'
)
print("android/ ayarlandı")
