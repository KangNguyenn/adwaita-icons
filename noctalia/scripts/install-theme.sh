#!/usr/bin/env bash
set -Eeuo pipefail

if [[ $# -ne 1 || ! -d "$1" || ! -f "$1/index.theme" || ! -f "$1/.adwaita-noctalia-managed" ]]; then
  echo "Usage: install-theme.sh BUILT_THEME_DIR" >&2
  exit 2
fi

built_theme="$(cd "$1" && pwd)"
data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
icon_dir="$data_home/icons"
destination="$icon_dir/Adwaita-Noctalia"
state_dir="$state_home/adwaita-noctalia"
state_file="$state_dir/original-icon-theme"

mkdir -p "$icon_dir" "$state_dir"
if [[ -L "$destination" ]]; then
  echo "Refusing to replace a symlink at $destination" >&2
  exit 1
fi
if [[ -e "$destination" && ! -f "$destination/.adwaita-noctalia-managed" ]]; then
  echo "Refusing to overwrite an existing, unmanaged theme: $destination" >&2
  exit 1
fi

candidate="$(mktemp -d "$icon_dir/.Adwaita-Noctalia.new.XXXXXX")"
backup=""
cleanup() {
  [[ -n "$candidate" && -d "$candidate" ]] && rm -rf -- "$candidate"
  if [[ -n "$backup" && -d "$backup" && ! -e "$destination" ]]; then
    mv -- "$backup" "$destination" || true
  fi
}
trap cleanup EXIT
cp -a "$built_theme/." "$candidate/"
[[ -f "$candidate/index.theme" && -f "$candidate/.adwaita-noctalia-managed" ]] || {
  echo "Built theme validation failed." >&2
  exit 1
}

if [[ -e "$destination" ]]; then
  backup="$icon_dir/.Adwaita-Noctalia.backup.$$"
  mv -- "$destination" "$backup"
fi
mv -- "$candidate" "$destination"
candidate=""
if [[ -n "$backup" ]]; then
  rm -rf -- "$backup"
  backup=""
fi

if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f "$destination" >/dev/null 2>&1 || \
    echo "Warning: gtk-update-icon-cache failed; the theme is installed but the cache may need updating." >&2
else
  echo "Note: gtk-update-icon-cache not found; the theme is installed without a generated cache." >&2
fi

# Automatically activate Adwaita-Noctalia via GSettings, saving the original
# icon theme once so undo.sh can restore it later.
if [[ "${ADWAITA_NOCTALIA_DISABLE_GSETTINGS:-0}" != "1" ]] && command -v gsettings >/dev/null 2>&1 && \
   gsettings list-schemas 2>/dev/null | grep -Fxq 'org.gnome.desktop.interface'; then
  current=""
  if current_raw="$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null)" && [[ -n "$current_raw" ]]; then
    current="${current_raw#\'}"; current="${current%\'}"
  fi
  saved=""
  if [[ -f "$state_file" ]]; then
    IFS= read -r saved < "$state_file" || true
  fi
  if [[ -n "$current" && "$current" != "Adwaita-Noctalia" && -z "$saved" ]]; then
    printf '%s\n' "$current" > "$state_file"
    chmod 600 "$state_file"
  fi
  if [[ "$current" == "Adwaita-Noctalia" ]]; then
    # Briefly toggle so running GTK apps reload the newly recolored icons.
    gsettings set org.gnome.desktop.interface icon-theme 'Adwaita' 2>/dev/null || true
  fi
  gsettings set org.gnome.desktop.interface icon-theme 'Adwaita-Noctalia' 2>/dev/null || \
    echo "Warning: could not switch the GSettings icon theme; select Adwaita-Noctalia manually." >&2
else
  echo "GSettings integration is unavailable or disabled; select Adwaita-Noctalia manually if desired."
fi

echo "Installed Adwaita-Noctalia to $destination"
