"""CI: `flutter create --platforms=ios` ile üretilen ios/ klasörünü Kanjidō için ayarlar.

- Görünen ad: Kanjido (ASCII; Apple uygulama kimliği adında ō kabul etmiyor)
- Uygulama simgesi (iOS saydamlık kabul etmez: koyu zemine oturtulur)
"""
import json
import pathlib
import plistlib
import sys

from PIL import Image

root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".")
plist_path = root / "ios/Runner/Info.plist"
with plist_path.open("rb") as f:
    plist = plistlib.load(f)
# SideStore, Apple'da uygulama kimliğini bu adla oluşturur; Apple yalnızca ASCII kabul eder ("ō" reddedilir).
plist["CFBundleDisplayName"] = "Kanjido"
plist["CFBundleName"] = "Kanjido"
plist["ITSAppUsesNonExemptEncryption"] = False
with plist_path.open("wb") as f:
    plistlib.dump(plist, f)

icon = Image.open(root / "tool/icon.png").convert("RGBA")
flat = Image.new("RGB", icon.size, (0x1E, 0x1A, 0x15))
flat.paste(icon, mask=icon.split()[3])

iconset = root / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
contents = json.loads((iconset / "Contents.json").read_text())
for img in contents["images"]:
    name = img.get("filename")
    if not name:
        continue
    w = float(img["size"].split("x")[0])
    scale = int(img.get("scale", "1x").rstrip("x"))
    px = round(w * scale)
    flat.resize((px, px), Image.LANCZOS).save(iconset / name)
print("ios/ ayarlandı:", plist["CFBundleDisplayName"])
