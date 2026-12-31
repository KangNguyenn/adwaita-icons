#!/usr/bin/env bash
set -Eeuo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
python3 "$root/noctalia/scripts/color.py" '#D580A5' --output "$tmp/mapping.json"
cp "$root/noctalia/manifests/mimetypes/aliases.txt" "$tmp/aliases.txt"
printf 'missing-target.svg does-not-exist.svg\n' >> "$tmp/aliases.txt"
bash "$root/noctalia/scripts/build-theme.sh" \
  --source-theme "$root/tests/fixtures/adwaita" \
  --assets-dir "$root/tests/fixtures/bundled-assets" \
  --skip-list "$root/noctalia/manifests/skip-icons.txt" \
  --alias-file "$tmp/aliases.txt" \
  --mapping "$tmp/mapping.json" \
  --output "$tmp/Adwaita-Noctalia"
theme="$tmp/Adwaita-Noctalia"
[[ -f "$theme/index.theme" && -f "$theme/.adwaita-noctalia-managed" ]]
for context in apps mimetypes places status; do
  grep -q "Directories=.*scalable/$context" "$theme/index.theme"
done
[[ -f "$theme/scalable/places/folder.svg" ]]
[[ -f "$theme/scalable/places/folder-download.svg" ]]
[[ -f "$theme/scalable/status/network-transmit-receive.svg" ]]
[[ -f "$theme/scalable/apps/sample-accent.svg" ]]
[[ -f "$theme/scalable/apps/sample-semantic.svg" ]]
[[ -f "$theme/scalable/mimetypes/x-office-document.svg" ]]
[[ -L "$theme/scalable/mimetypes/application-vnd.google-apps.document.svg" ]]
[[ "$(readlink "$theme/scalable/mimetypes/application-vnd.google-apps.document.svg")" == "x-office-document.svg" ]]
[[ -L "$theme/scalable/mimetypes/model-obj.svg" ]]
[[ ! -e "$theme/scalable/places/network-server.svg" ]]
[[ ! -e "$theme/scalable/places/network-workgroup.svg" ]]
[[ ! -e "$theme/scalable/places/user-trash.svg" ]]
if grep -Rqi '#438de6\|#3f8ae5\|#a4caee\|#3584e4\|#1a5fb4\|#98c1f1\|#99c1f1\|#b3d3f9\|#d7e8fc' \
  "$theme/scalable/places" "$theme/scalable/status" "$theme/scalable/apps" "$theme/scalable/mimetypes"; then
  echo "Original accent colors remain in generated SVG outputs." >&2
  exit 1
fi
grep -q '#306998' "$theme/scalable/apps/sample-semantic.svg"
grep -q 'Inherits=Adwaita,hicolor' "$theme/index.theme"
if [[ -L "$theme/scalable/mimetypes/missing-target.svg" ]]; then
  echo "Alias was created without its target SVG." >&2
  exit 1
fi

# Verify separate --icon-mapping recolors non-folder icons without changing folder colors.
python3 "$root/noctalia/scripts/color.py" '#384379' --front-color '#79B88C' --output "$tmp/folder-mapping.json"
python3 "$root/noctalia/scripts/color.py" '#79B88C' --output "$tmp/icon-mapping.json"
bash "$root/noctalia/scripts/build-theme.sh" \
  --source-theme "$root/tests/fixtures/adwaita" \
  --assets-dir "$root/noctalia/assets" \
  --skip-list "$root/noctalia/manifests/skip-icons.txt" \
  --alias-file "$root/noctalia/manifests/mimetypes/aliases.txt" \
  --mapping "$tmp/folder-mapping.json" \
  --icon-mapping "$tmp/icon-mapping.json" \
  --output "$tmp/Adwaita-Noctalia-Split"
split_theme="$tmp/Adwaita-Noctalia-Split"
grep -q '#384379' "$split_theme/scalable/places/folder.svg"
grep -q '#79b88c' "$split_theme/scalable/places/folder.svg"
grep -q '#384379' "$split_theme/scalable/mimetypes/inode-directory.svg"
grep -q '#79b88c' "$split_theme/scalable/mimetypes/inode-directory.svg"
expected_primary_3584e4="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["mapping"]["#3584e4"])' "$tmp/icon-mapping.json")"
grep -q "$expected_primary_3584e4" "$split_theme/scalable/apps/org.gnome.Nautilus.svg"
grep -q "$expected_primary_3584e4" "$split_theme/scalable/mimetypes/application-x-executable.svg"
echo 'Multi-context theme build test passed.'
