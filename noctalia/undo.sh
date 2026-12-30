#!/usr/bin/env bash
set -Eeuo pipefail

data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
destination="$data_home/icons/Adwaita-Noctalia"
state_dir="$state_home/adwaita-noctalia"
state_file="$state_dir/original-icon-theme"
current=""
can_read_current=0

if [[ "${ADWAITA_NOCTALIA_DISABLE_GSETTINGS:-0}" != "1" ]] && command -v gsettings >/dev/null 2>&1 && \
   gsettings list-schemas 2>/dev/null | grep -Fxq 'org.gnome.desktop.interface'; then
  if current_raw="$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null)" && [[ -n "$current_raw" ]]; then
    current="${current_raw#\'}"; current="${current%\'}"
    [[ "$current" =~ ^[A-Za-z0-9._-]+$ ]] && can_read_current=1
  fi
  original=""
  [[ -f "$state_file" ]] && IFS= read -r original < "$state_file" || true
  if [[ "$current" == "Adwaita-Noctalia" && "$original" =~ ^[A-Za-z0-9._-]+$ ]]; then
    gsettings set org.gnome.desktop.interface icon-theme "$original" 2>/dev/null || \
      echo "Warning: could not restore the previous GSettings icon theme ($original)." >&2
    current="$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null || true)"
    current="${current#\'}"; current="${current%\'}"
  fi
fi

if [[ -d "$destination" && -f "$destination/.adwaita-noctalia-managed" ]]; then
  if [[ "$can_read_current" != "1" && "${ADWAITA_NOCTALIA_FORCE_REMOVE:-0}" == "1" ]]; then
    rm -rf -- "$destination"
  elif [[ "$can_read_current" != "1" ]]; then
    echo "Keeping $destination because the active icon theme cannot be inspected. Remove it manually after switching away from Adwaita-Noctalia." >&2
    exit 0
  fi
  if [[ "$current" == "Adwaita-Noctalia" ]]; then
    echo "Keeping $destination because it is still the selected icon theme." >&2
    exit 1
  fi
  rm -rf -- "$destination"
  if command -v gtk-update-icon-cache >/dev/null 2>&1 && [[ -d "$data_home/icons" ]]; then
    # gtk-update-icon-cache expects an individual theme directory, so update
    # the remaining Adwaita theme only when it exists.
    if [[ -d "$data_home/icons/Adwaita" ]]; then
      gtk-update-icon-cache -f "$data_home/icons/Adwaita" >/dev/null 2>&1 || true
    fi
  fi
fi

rm -f -- "$state_file"
rmdir "$state_dir" 2>/dev/null || true
echo "Adwaita-Noctalia has been undone."
