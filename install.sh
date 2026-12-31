#!/usr/bin/env bash
set -Eeuo pipefail

REPO_URL="${ADWAITA_NOCTALIA_REPO_URL:-https://github.com/KangNguyenn/adwaita-icons.git}"
BRANCH="${ADWAITA_NOCTALIA_BRANCH:-main}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
INSTALL_DIR="${ADWAITA_NOCTALIA_INSTALL_DIR:-$DATA_HOME/noctalia-user-templates/adwaita-icons}"
NOCTALIA_CONFIG="${NOCTALIA_CONFIG:-$CONFIG_HOME/noctalia/config.toml}"
CACHE_DIR="$CACHE_HOME/noctalia/adwaita-icons"

usage() {
  cat <<'USAGE'
Usage: install.sh [--uninstall] [-h|--help]

Installs (or updates) Adwaita-Noctalia as a Noctalia user template.

Options:
  --uninstall   Restore previous icon theme, remove config entry, and delete installed files
  -h, --help    Show this help message
USAGE
}

mode="install"
while (($#)); do
  case "$1" in
    --uninstall) mode="uninstall"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Error: required command not found: $1" >&2
    exit 1
  fi
}

update_noctalia_config() {
  local action="$1"
  python3 - "$action" "$NOCTALIA_CONFIG" "$INSTALL_DIR" <<'PY'
import re
import sys
from pathlib import Path

action, config_path_raw, install_dir = sys.argv[1], sys.argv[2], sys.argv[3]
config_path = Path(config_path_raw)

section_header = "[theme.templates.user.adwaita_icons]"
section_re = re.compile(
    r"(?ms)^\[theme\.templates\.user\.adwaita_icons\]\s*\n.*?(?=^\[|\Z)"
)

block = (
    f"{section_header}\n"
    f'input_path = "{install_dir}/noctalia/colors.txt.template"\n'
    'output_path = "$XDG_CACHE_HOME/noctalia/adwaita-icons/colors-final"\n'
    f'post_hook = "bash \\"{install_dir}/noctalia/apply.sh\\""\n'
    "hook_async = false\n"
)

if action == "install":
    config_path.parent.mkdir(parents=True, exist_ok=True)
    text = config_path.read_text(encoding="utf-8") if config_path.exists() else ""
    if section_re.search(text):
        updated = section_re.sub(block + "\n", text, count=1)
    else:
        if text and not text.endswith("\n"):
            text += "\n"
        if text and not text.endswith("\n\n"):
            text += "\n"
        updated = text + block
    config_path.write_text(updated, encoding="utf-8")
elif action == "uninstall":
    if not config_path.exists():
        sys.exit(0)
    text = config_path.read_text(encoding="utf-8")
    if not section_re.search(text):
        sys.exit(0)
    updated = section_re.sub("", text, count=1)
    updated = re.sub(r"\n{3,}", "\n\n", updated).rstrip() + ("\n" if updated.strip() else "")
    config_path.write_text(updated, encoding="utf-8")
else:
    raise SystemExit(f"Unknown action: {action}")
PY
}

do_install() {
  require_cmd git
  require_cmd python3

  if [[ -d "$INSTALL_DIR/.git" ]]; then
    echo "Updating existing installation in $INSTALL_DIR..."
    git -C "$INSTALL_DIR" pull --ff-only
  elif [[ -e "$INSTALL_DIR" ]]; then
    echo "Error: $INSTALL_DIR already exists and is not a git repository." >&2
    exit 1
  else
    echo "Cloning Adwaita-Noctalia into $INSTALL_DIR..."
    mkdir -p "$(dirname "$INSTALL_DIR")"
    git clone --branch "$BRANCH" --depth 1 "$REPO_URL" "$INSTALL_DIR"
  fi

  echo "Updating Noctalia config at $NOCTALIA_CONFIG..."
  update_noctalia_config install

  if [[ -f "$CACHE_DIR/colors-final" ]]; then
    echo "Applying icon theme using existing Noctalia colors..."
    bash "$INSTALL_DIR/noctalia/apply.sh"
  fi

  echo ""
  echo "Done! Reload Noctalia (or re-apply your wallpaper / color scheme) to apply Adwaita-Noctalia."
}

do_uninstall() {
  require_cmd python3

  if [[ -f "$INSTALL_DIR/noctalia/undo.sh" ]]; then
    echo "Restoring previous icon theme and removing Adwaita-Noctalia..."
    bash "$INSTALL_DIR/noctalia/undo.sh" || true
  fi

  if [[ -f "$NOCTALIA_CONFIG" ]]; then
    echo "Removing template entry from $NOCTALIA_CONFIG..."
    update_noctalia_config uninstall
  fi

  if [[ -d "$CACHE_DIR" ]]; then
    rm -rf -- "$CACHE_DIR"
  fi

  if [[ -d "$INSTALL_DIR" && -f "$INSTALL_DIR/noctalia/apply.sh" ]]; then
    echo "Removing $INSTALL_DIR..."
    rm -rf -- "$INSTALL_DIR"
  fi

  echo "Adwaita-Noctalia has been uninstalled."
}

if [[ "$mode" == "uninstall" ]]; then
  do_uninstall
else
  do_install
fi
