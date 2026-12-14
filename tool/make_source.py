"""SideStore / AltStore kaynağı (source JSON) üretir ya da yeni sürümü ekler.

Kullanım: make_source.py eski.json yeni.json --build N --url IPA_URL --size BAYT --notes notlar.txt --icon ICON_URL
"""
import argparse
import datetime
import json
import pathlib

p = argparse.ArgumentParser()
p.add_argument("old")
p.add_argument("new")
p.add_argument("--build", type=int, required=True)
p.add_argument("--url", required=True)
p.add_argument("--size", type=int, required=True)
p.add_argument("--notes", default="")
p.add_argument("--icon", required=True)
p.add_argument("--version", default="")
p.add_argument("--min-os", default="15.0")
a = p.parse_args()

try:
    src = json.loads(pathlib.Path(a.old).read_text())
except Exception:
    src = {}
if not isinstance(src, dict) or "apps" not in src:
    src = {
        "name": "FormulaSea",
        "identifier": "com.formulasea.source",
        "subtitle": "FormulaSea uygulamaları",
        "iconURL": a.icon,
        "tintColor": "#B4471B",
        "apps": [],
        "news": [],
    }

BUNDLE = "com.formulasea.kanjido"
app = next((x for x in src["apps"] if x.get("bundleIdentifier") == BUNDLE), None)
if app is None:
    app = {"bundleIdentifier": BUNDLE, "versions": []}
    src["apps"].append(app)
app.update({
    "name": "Kanjido",
    "developerName": "FormulaSea",
    "subtitle": "JLPT N5'ten N1'e kanji: yazılış sırası, okunuş, örnek cümle",
    "localizedDescription": (
        "Kanjidō 漢字道 ile her gün birkaç kanji öğren: yazılış sırasını izle, parmağınla yaz, "
        "okunuşunu dinle, seviyene uygun cümlelerle pekiştir. Aralıklı tekrar (FSRS) ve "
        "başlangıç dostu testler."
    ),
    "iconURL": a.icon,
    "tintColor": "#B4471B",
    "category": "education",
    "appPermissions": {"entitlements": [], "privacy": {}},
})
notes = pathlib.Path(a.notes).read_text().strip() if a.notes and pathlib.Path(a.notes).exists() else ""
version = {
    "version": a.version or f"1.0.{a.build}",
    "buildVersion": str(a.build),
    "date": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "localizedDescription": notes or f"Yapı {a.build}",
    "downloadURL": a.url,
    "size": a.size,
    "minOSVersion": a.min_os,
}
app["versions"] = [version] + [v for v in app.get("versions", []) if v.get("buildVersion") != str(a.build)][:4]
# Eski AltStore sürümleri için üst düzey alanlar.
app.update({k: version[k] for k in ("version", "downloadURL", "size")})
app["versionDate"] = version["date"]
app["versionDescription"] = version["localizedDescription"]
pathlib.Path(a.new).write_text(json.dumps(src, ensure_ascii=False, indent=2))
print("kaynak güncellendi:", version["version"])
