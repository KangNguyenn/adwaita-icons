#!/usr/bin/env bash
set -Eeuo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state"
export XDG_CACHE_HOME="$HOME/.cache"
export ADWAITA_ICON_DIR="$root/tests/fixtures/adwaita"
export ADWAITA_NOCTALIA_ASSETS_DIR="$root/tests/fixtures/bundled-assets"
export ADWAITA_NOCTALIA_SKIP_LIST="$root/noctalia/manifests/skip-icons.txt"
export ADWAITA_NOCTALIA_ALIAS_FILE="$root/noctalia/manifests/mimetypes/aliases.txt"
mockbin="$tmp/mockbin"
mkdir -p "$mockbin"
cat > "$mockbin/gsettings" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
state="${MOCK_GSETTINGS_STATE:?}"
case "$1" in
  list-schemas) printf 'org.gnome.desktop.interface\n' ;;
  get)
    value="Adwaita"
    [[ -f "$state" ]] && IFS= read -r value < "$state"
    printf "'%s'\n" "$value"
    ;;
  set) printf '%s\n' "$4" > "$state" ;;
  *) exit 2 ;;
esac
MOCK
chmod +x "$mockbin/gsettings"
export PATH="$mockbin:$PATH"
export MOCK_GSETTINGS_STATE="$tmp/gsettings-state"
mkdir -p "$XDG_CACHE_HOME/noctalia/adwaita-icons"
printf '#384379\n#DEE0FF\n' > "$XDG_CACHE_HOME/noctalia/adwaita-icons/colors-final"
bash "$root/noctalia/apply.sh"
theme="$XDG_DATA_HOME/icons/Adwaita-Noctalia"
[[ -f "$theme/index.theme" && -f "$theme/.adwaita-noctalia-managed" ]]
[[ -f "$theme/scalable/apps/sample-accent.svg" ]]
[[ -f "$theme/scalable/mimetypes/x-office-document.svg" ]]
[[ -f "$theme/scalable/status/network-transmit-receive.svg" ]]
grep -q '#384379' "$theme/scalable/places/folder.svg"
grep -q '#dee0ff' "$theme/scalable/places/folder.svg"
[[ "$(cat "$MOCK_GSETTINGS_STATE")" == "Adwaita-Noctalia" ]]
first_hash="$(sha256sum "$theme/scalable/places/folder.svg" | cut -d' ' -f1)"
bash "$root/noctalia/apply.sh"
second_hash="$(sha256sum "$theme/scalable/places/folder.svg" | cut -d' ' -f1)"
[[ "$first_hash" == "$second_hash" ]]
# If Noctalia is still selected, undo restores the icon theme captured on first apply.
bash "$root/noctalia/undo.sh"
[[ "$(cat "$MOCK_GSETTINGS_STATE")" == "Adwaita" ]]
[[ ! -e "$theme" ]]

# A user who selected another theme after applying must keep that choice.
bash "$root/noctalia/apply.sh"
printf 'Papirus\n' > "$MOCK_GSETTINGS_STATE"
bash "$root/noctalia/undo.sh"
[[ "$(cat "$MOCK_GSETTINGS_STATE")" == "Papirus" ]]
[[ ! -e "$theme" ]]

# Never replace an existing theme that is not marked as owned by this project.
mkdir -p "$theme"
printf 'keep me\n' > "$theme/user-owned.txt"
if bash "$root/noctalia/apply.sh"; then
  echo "apply.sh unexpectedly replaced an unmanaged theme." >&2
  exit 1
fi
[[ "$(cat "$theme/user-owned.txt")" == "keep me" ]]
[[ ! -e "$theme/.adwaita-noctalia-managed" ]]
echo 'Apply/undo integration test passed.'
