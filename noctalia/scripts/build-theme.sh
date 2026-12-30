#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage: build-theme.sh --source-places DIR --manifest FILE --mapping FILE --output DIR
Builds a minimal Adwaita-Noctalia icon-theme overlay from an explicit SVG manifest.
USAGE
}

source_places=""
manifest=""
mapping=""
output=""
while (($#)); do
  case "$1" in
    --source-places) source_places="${2:?missing value}"; shift 2 ;;
    --manifest) manifest="${2:?missing value}"; shift 2 ;;
    --mapping) mapping="${2:?missing value}"; shift 2 ;;
    --output) output="${2:?missing value}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -n "$source_places" && -n "$manifest" && -n "$mapping" && -n "$output" ]] || { usage >&2; exit 2; }
[[ -d "$source_places" ]] || { echo "Adwaita places directory not found: $source_places" >&2; exit 1; }
[[ -f "$manifest" && -f "$mapping" ]] || { echo "Manifest or mapping file is missing." >&2; exit 1; }

if [[ -L "$output" ]]; then
  echo "Refusing to build through a symlink: $output" >&2
  exit 1
fi
if [[ -e "$output" ]]; then
  if [[ ! -f "$output/.adwaita-noctalia-managed" ]]; then
    echo "Refusing to replace an output directory not marked as Adwaita-Noctalia-managed: $output" >&2
    exit 1
  fi
  rm -rf -- "$output"
fi

mkdir -p "$output/scalable/places"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
python3 "$script_dir/svg-recolor.py" \
  --source-dir "$source_places" \
  --manifest "$manifest" \
  --mapping "$mapping" \
  --output-dir "$output/scalable/places" \
  --allow-missing

cat > "$output/index.theme" <<'INDEX'
[Icon Theme]
Name=Adwaita-Noctalia
Comment=Adwaita folder icons recolored with the Noctalia accent color
Example=folder
Inherits=Adwaita,hicolor
Directories=scalable/places

[scalable/places]
Context=Places
Size=128
MinSize=8
MaxSize=512
Type=Scalable
INDEX

printf 'Managed by KangNguyenn/adwaita-icons. Do not edit manually.\n' > "$output/.adwaita-noctalia-managed"
echo "Built Adwaita-Noctalia theme at $output"
