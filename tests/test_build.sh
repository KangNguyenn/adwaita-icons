#!/usr/bin/env bash
set -Eeuo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

python3 "$root/noctalia/scripts/color.py" '#D580A5' --output "$tmp/mapping.json"
bash "$root/noctalia/scripts/build-theme.sh" \
  --source-places "$root/tests/fixtures/adwaita/scalable/places" \
  --manifest "$root/tests/fixtures/standard.txt" \
  --mapping "$tmp/mapping.json" \
  --output "$tmp/Adwaita-Noctalia"

[[ -f "$tmp/Adwaita-Noctalia/index.theme" ]]
[[ -f "$tmp/Adwaita-Noctalia/.adwaita-noctalia-managed" ]]
[[ -f "$tmp/Adwaita-Noctalia/scalable/places/folder.svg" ]]
[[ -f "$tmp/Adwaita-Noctalia/scalable/places/folder-download.svg" ]]
if grep -Rqi '#438de6\|#3f8ae5\|#a4caee' "$tmp/Adwaita-Noctalia/scalable/places"; then
  echo "Original accent colors remain in the generated theme." >&2
  exit 1
fi
grep -q 'Inherits=Adwaita,hicolor' "$tmp/Adwaita-Noctalia/index.theme"

# Simulate an older system Adwaita package with only the primary folder icon.
partial_source="$tmp/partial-places"
mkdir -p "$partial_source"
cp "$root/tests/fixtures/adwaita/scalable/places/folder.svg" "$partial_source/folder.svg"
bash "$root/noctalia/scripts/build-theme.sh" \
  --source-places "$partial_source" \
  --manifest "$root/noctalia/manifests/folders/standard.txt" \
  --mapping "$tmp/mapping.json" \
  --output "$tmp/Adwaita-Noctalia-partial"
[[ -f "$tmp/Adwaita-Noctalia-partial/scalable/places/folder.svg" ]]
[[ ! -e "$tmp/Adwaita-Noctalia-partial/scalable/places/folder-download.svg" ]]
echo 'Theme build test passed.'
