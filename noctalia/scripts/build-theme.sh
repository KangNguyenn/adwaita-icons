#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage: build-theme.sh --source-theme DIR --mapping FILE --output DIR [options]
  --assets-dir DIR       Bundled apps/ and mimetypes/ source (default: ../assets)
  --skip-list FILE       Relative SVG paths to protect in system contexts
  --alias-file FILE      Relative mimetype alias list (alias target per line)
  --manifest FILE        Optional places manifest; default scans all SVGs
  --source-places DIR    Legacy alternative to --source-theme
  --source-status DIR    Optional status source when using --source-places"
