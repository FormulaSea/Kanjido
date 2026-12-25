#!/bin/bash
# Sıradaki yapı numarası: açık sürüm reposundaki en büyük numara + 1.
# Kullanım: tool/next_build.sh kanjido | ios-kanjido   (GH_TOKEN gerekir)
set -euo pipefail
last=$(gh api --paginate "repos/FormulaSea/FormulaSea-Releases-Repo/releases?per_page=100" --jq '.[].tag_name' | sed -nE "s/^$1-([0-9]+)$/\\1/p" | sort -n | tail -1)
[ -n "$last" ] || { echo "Önceki $1 sürümü bulunamadı" >&2; exit 1; }
echo $((last + 1))
