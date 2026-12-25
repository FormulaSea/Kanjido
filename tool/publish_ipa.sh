#!/bin/bash
# Kullanım: N=<yapı> GH_TOKEN=<...> tool/publish_ipa.sh
set -euo pipefail
if [ -z "$GH_TOKEN" ]; then echo "RELEASES_TOKEN yok: IPA yayınlanmadı."; exit 0; fi
REPO=FormulaSea/FormulaSea-Releases-Repo
IPA=$(ls apple/Kanjido-ios-2.0.$N.ipa)
SIZE=$(stat -f%z "$IPA")
git log -1 --pretty=%B | sed '/^$/d;/Co-Authored-By/d' > notes.txt
gh release create "ios-kanjido-$N" "$IPA" --repo "$REPO" \
  --title "Kanjidō iOS (Swift) · yapı $N" --notes-file notes.txt
URL="https://github.com/$REPO/releases/download/ios-kanjido-$N/$(basename "$IPA")"
ICON=https://raw.githubusercontent.com/$REPO/main/kanjido-icon.png
SHA=""
if gh api "repos/$REPO/contents/sidestore.json" > meta.json 2>/dev/null; then
  SHA=$(python3 -c "import json;print(json.load(open('meta.json'))['sha'])")
  python3 -c "import json,base64;open('old.json','wb').write(base64.b64decode(json.load(open('meta.json'))['content']))"
else
  echo '{}' > old.json
fi
python3 -m pip install --quiet --break-system-packages pillow 2>/dev/null || true
python3 tool/make_source.py old.json sidestore.json --build "$N" --version "2.0.$N" --min-os 17.0 --url "$URL" --size "$SIZE" --notes notes.txt --icon "$ICON"
python3 -c "import base64;print(base64.b64encode(open('sidestore.json','rb').read()).decode())" > src.b64
if [ -n "$SHA" ]; then
  gh api -X PUT "repos/$REPO/contents/sidestore.json" -f message="Kanjidō iOS $N" -f content="$(cat src.b64)" -f sha="$SHA" > /dev/null
else
  gh api -X PUT "repos/$REPO/contents/sidestore.json" -f message="Kanjidō iOS $N" -f content="$(cat src.b64)" > /dev/null
fi
