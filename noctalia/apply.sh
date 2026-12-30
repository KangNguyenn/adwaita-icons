#!/usr/bin/env bash
set -Eeuo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cache_home="${XDG_CACHE_HOME:-$HOME/.cache}"
color_file="${NOCTALIA_ADWAITA_COLOR_FILE:-$cache_home/noctalia/adwaita-icons/colors-final}"
work_root="$cache_home/noctalia/adwaita-icons"

if [[ ! -f "$color_file" ]]; then
  echo "Noctalia accent output not found: $color_file" >&2
  echo "Enable the template and verify its output_path points to this file." >&2
  exit 1
fi
accent="$(head -n 1 "$color_file" | tr -d '[:space:]')"
if [[ ! "$accent" =~ ^#?[[:xdigit:]]{6}$ ]]; then
  echo "Invalid accent color in $color_file: ${accent:-<empty>} (expected #RRGGBB)" >&2
  exit 1
fi

adwaita_dir="${ADWAITA_ICON_DIR:-}"
if [[ -n "$adwaita_dir" ]]; then
  [[ -d "$adwaita_dir/scalable/places" ]] || {
    echo "ADWAITA_ICON_DIR must contain scalable/places/: $adwaita_dir" >&2
    exit 1
  }
else
  for candidate in \
    "${XDG_DATA_HOME:-$HOME/.local/share}/icons/Adwaita" \
    "$HOME/.icons/Adwaita" \
    /usr/local/share/icons/Adwaita \
    /usr/share/icons/Adwaita \
    /var/usr/local/share/icons/Adwaita; do
    if [[ -d "$candidate/scalable/places" ]]; then
      adwaita_dir="$candidate"
      break
    fi
  done
fi

if [[ -z "$adwaita_dir" ]]; then
  echo "Could not find the installed Adwaita icon theme (expected scalable/places/)." >&2
  echo "Install adwaita-icon-theme or set ADWAITA_ICON_DIR." >&2
  exit 1
fi

mkdir -p "$work_root"
work_dir="$(mktemp -d "$work_root/build.XXXXXX")"
cleanup() { rm -rf -- "$work_dir"; }
trap cleanup EXIT

python3 "$script_dir/scripts/color.py" "$accent" --output "$work_dir/mapping.json"
bash "$script_dir/scripts/build-theme.sh" \
  --source-places "$adwaita_dir/scalable/places" \
  --manifest "${ADWAITA_NOCTALIA_MANIFEST:-$script_dir/manifests/folders/standard.txt}" \
  --mapping "$work_dir/mapping.json" \
  --output "$work_dir/Adwaita-Noctalia"
bash "$script_dir/scripts/install-theme.sh" "$work_dir/Adwaita-Noctalia"
