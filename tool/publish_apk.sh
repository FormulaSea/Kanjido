#!/bin/bash
# Kullanım: N=<yapı> GH_TOKEN=<...> tool/publish_apk.sh
set -euo pipefail
if [ -z "$GH_TOKEN" ]; then echo "RELEASES_TOKEN yok: uygulama içi güncelleme yayınlanmadı."; exit 0; fi
REPO=FormulaSea/FormulaSea-Releases-Repo
# Boş repoya sürüm eklenemez: ilk seferde README oluştur.
if ! gh api "repos/$REPO/commits?per_page=1" >/dev/null 2>&1; then
  printf '# FormulaSea sürümleri\n\nUygulamaların APK dosyaları. Kanjidō sürümleri `kanjido-N` etiketiyle.\n' > README.md
  gh api -X PUT "repos/$REPO/contents/README.md" -f message="README" -f content="$(base64 < README.md | tr -d "\n")"
fi
git log -1 --pretty=%B | sed '/^$/d;/Co-Authored-By/d' > notes.txt
APK=$(ls Kanjido-flutter-*.apk)
gh release create "kanjido-$N" "$APK" \
  --repo "$REPO" \
  --title "Kanjidō · yapı $N" \
  --notes-file notes.txt
