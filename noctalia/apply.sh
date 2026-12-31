#!/usr/bin/env bash
set -Eeuo pipefail
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cache_home="${XDG_CACHE_HOME:-$HOME/.cache}"
color_file="${NOCTALIA_ADWAITA_COLOR_FILE:-$cache_home/noctalia/adwaita-icons/colors-final}"
work_root="$cache_home/noctalia/adwaita-icons"
assets_dir="${ADWAITA_NOCTALIA_ASSETS_DIR:-$script_dir/assets}"
if [[ ! -f "$color_file" ]]; then
  echo "Noctalia accent output not found: $color_file" >&2
  echo "Enable the template and verify its output_path points to this file." >&2
  exit 1
fi
accent="$(sed -n '1p' "$color_file" | tr -d '[:space:]')"
if [[ ! "$accent" =~ ^#?[[:xdigit:]]{6}$ ]]; then
  echo "Invalid accent color in $color_file: ${accent:-<empty>} (expected #RRGGBB)" >&2
  exit 1
fi
front_color="$(sed -n '2p' "$color_file" | tr -d '[:space:]')"
if [[ -n "$front_color" && ! "$front_color" =~ ^#?[[:xdigit:]]{6}$ ]]; then
  echo "Invalid front surface color in $color_file: $front_color (expected #RRGGBB)" >&2
  exit 1
fi
adwaita_dir="${ADWAITA_ICON_DIR:-}"
if [[ -n "$adwaita_dir" ]]; then
  [[ -d "$adwaita_dir/scalable/places" ]] || {
    echo "ADWAITA_ICON_DIR must contain scalable/places/: $adwaita_dir" >&2; exit 1;
  }
else
  candidates=(
    "${XDG_DATA_HOME:-$HOME/.local/share}/icons/Adwaita"
    "$HOME/.icons/Adwaita"
    /usr/local/share/icons/Adwaita
    /usr/share/icons/Adwaita
    /var/usr/local/share/icons/Adwaita
  )
  IFS=: read -r -a data_dirs <<< "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
  for data_dir in "${data_dirs[@]}"; do
    [[ -n "$data_dir" ]] && candidates+=("$data_dir/icons/Adwaita")
  done
  for candidate in "${candidates[@]}"; do
    if [[ -d "$candidate/scalable/places" ]]; then adwaita_dir="$candidate"; break; fi
  done
fi
if [[ -z "$adwaita_dir" ]]; then
  echo "Could not find installed Adwaita icons (expected scalable/places/)." >&2
  echo "Install adwaita-icon-theme or set ADWAITA_ICON_DIR." >&2
  exit 1
fi
mkdir -p "$work_root"
work_dir="$(mktemp -d "$work_root/build.XXXXXX")"
cleanup() { rm -rf -- "$work_dir"; }
trap cleanup EXIT
color_args=("$accent" --output "$work_dir/mapping.json")
build_args=(
  --source-theme "$adwaita_dir"
  --assets-dir "$assets_dir"
  --skip-list "${ADWAITA_NOCTALIA_SKIP_LIST:-$script_dir/manifests/skip-icons.txt}"
  --alias-file "${ADWAITA_NOCTALIA_ALIAS_FILE:-$script_dir/manifests/mimetypes/aliases.txt}"
  --mapping "$work_dir/mapping.json"
  --output "$work_dir/Adwaita-Noctalia"
)
if [[ -n "$front_color" ]]; then
  color_args+=(--front-color "$front_color")
  python3 "$script_dir/scripts/color.py" "$front_color" --output "$work_dir/icon-mapping.json"
  build_args+=(--icon-mapping "$work_dir/icon-mapping.json")
fi
python3 "$script_dir/scripts/color.py" "${color_args[@]}"
bash "$script_dir/scripts/build-theme.sh" "${build_args[@]}"
bash "$script_dir/scripts/install-theme.sh" "$work_dir/Adwaita-Noctalia"
