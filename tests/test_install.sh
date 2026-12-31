#!/usr/bin/env bash
set -Eeuo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

export HOME="$tmp/home"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_STATE_HOME="$HOME/.local/state"
export XDG_CACHE_HOME="$HOME/.cache"
export ADWAITA_ICON_DIR="$root/tests/fixtures/adwaita"
export ADWAITA_NOCTALIA_ASSETS_DIR="$root/tests/fixtures/bundled-assets"
# Prepare a local repo with a real 'main' branch (works even on detached HEAD in CI).
git clone --quiet "$root" "$tmp/origin"
git -C "$tmp/origin" checkout -B main --quiet
export ADWAITA_NOCTALIA_REPO_URL="$tmp/origin"
export ADWAITA_NOCTALIA_BRANCH="main"

mockbin="$tmp/mockbin"
mkdir -p "$mockbin"
cat > "$mockbin/gsettings" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
state="${MOCK_GSETTINGS_STATE:?}"
case "$1" in
  list-schemas) printf 'org.gnome.desktop.interface\n' ;;
  get)
    value="Papirus-Dark"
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

# Seed an existing config.toml and colors-final to test merge + immediate apply.
mkdir -p "$XDG_CONFIG_HOME/noctalia" "$XDG_CACHE_HOME/noctalia/adwaita-icons"
cat > "$XDG_CONFIG_HOME/noctalia/config.toml" <<'TOML'
[general]
example = true
TOML
printf '#384379\n#79B88C\n' > "$XDG_CACHE_HOME/noctalia/adwaita-icons/colors-final"

bash "$root/install.sh"

install_dir="$XDG_DATA_HOME/noctalia-user-templates/adwaita-icons"
[[ -d "$install_dir/.git" ]]
grep -q '^\[general\]$' "$XDG_CONFIG_HOME/noctalia/config.toml"
grep -q '^\[theme\.templates\.user\.adwaita_icons\]$' "$XDG_CONFIG_HOME/noctalia/config.toml"
[[ "$(cat "$MOCK_GSETTINGS_STATE")" == "Adwaita-Noctalia" ]]
[[ -d "$XDG_DATA_HOME/icons/Adwaita-Noctalia" ]]

# Re-running install should update cleanly without duplicating the TOML section.
bash "$root/install.sh"
section_count="$(grep -c '^\[theme\.templates\.user\.adwaita_icons\]$' "$XDG_CONFIG_HOME/noctalia/config.toml")"
[[ "$section_count" == "1" ]]

# --uninstall should restore icon theme, clean config.toml, cache, and install dir.
bash "$root/install.sh" --uninstall
[[ "$(cat "$MOCK_GSETTINGS_STATE")" == "Papirus-Dark" ]]
[[ ! -e "$XDG_DATA_HOME/icons/Adwaita-Noctalia" ]]
[[ ! -e "$install_dir" ]]
[[ ! -e "$XDG_CACHE_HOME/noctalia/adwaita-icons" ]]
grep -q '^\[general\]$' "$XDG_CONFIG_HOME/noctalia/config.toml"
if grep -q '^\[theme\.templates\.user\.adwaita_icons\]$' "$XDG_CONFIG_HOME/noctalia/config.toml"; then
  echo "adwaita_icons section was not removed from config.toml" >&2
  exit 1
fi

echo 'Install/uninstall script test passed.'
