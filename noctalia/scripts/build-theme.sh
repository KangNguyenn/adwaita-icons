#!/usr/bin/env bash
set -Eeuo pipefail
usage() {
  cat <<'USAGE'
Usage: build-theme.sh --source-theme DIR --mapping FILE --output DIR [options]
  --assets-dir DIR       Bundled apps/ and mimetypes/ source (default: ../assets)
  --icon-mapping FILE    Optional mapping for non-folder icons (apps, mimetypes, status)
  --skip-list FILE       Relative Places SVG paths to protect
  --alias-file FILE      Relative mimetype alias list (alias target per line)
  --manifest FILE        Optional Places manifest; default scans all SVGs
  --source-places DIR    Legacy alternative to --source-theme
  --source-status DIR    Optional status source when using --source-places
USAGE
}
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source_theme=""; source_places=""; source_status=""; source_scalable=""
assets_dir="$script_dir/../assets"
mapping=""; icon_mapping=""; output=""
skip_list="$script_dir/../manifests/skip-icons.txt"
alias_file="$script_dir/../manifests/mimetypes/aliases.txt"
manifest=""
while (($#)); do
  case "$1" in
    --source-theme) source_theme="${2:?missing value}"; shift 2 ;;
    --source-places) source_places="${2:?missing value}"; shift 2 ;;
    --source-status) source_status="${2:?missing value}"; shift 2 ;;
    --assets-dir) assets_dir="${2:?missing value}"; shift 2 ;;
    --mapping) mapping="${2:?missing value}"; shift 2 ;;
    --icon-mapping) icon_mapping="${2:?missing value}"; shift 2 ;;
    --output) output="${2:?missing value}"; shift 2 ;;
    --skip-list) skip_list="${2:?missing value}"; shift 2 ;;
    --alias-file) alias_file="${2:?missing value}"; shift 2 ;;
    --manifest) manifest="${2:?missing value}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done
[[ -n "$mapping" && -n "$output" ]] || { usage >&2; exit 2; }
[[ -f "$mapping" ]] || { echo "Mapping file not found: $mapping" >&2; exit 1; }
if [[ -n "$icon_mapping" ]]; then
  [[ -f "$icon_mapping" ]] || { echo "Icon mapping file not found: $icon_mapping" >&2; exit 1; }
else
  icon_mapping="$mapping"
fi
[[ -d "$assets_dir/apps" && -d "$assets_dir/mimetypes" ]] || {
  echo "Bundled assets must contain apps/ and mimetypes/: $assets_dir" >&2; exit 1;
}
if [[ -n "$source_theme" ]]; then
  source_scalable="$source_theme/scalable"
  source_places="$source_scalable/places"
  source_status="$source_scalable/status"
fi
[[ -d "$source_places" ]] || { echo "Adwaita places directory not found: $source_places" >&2; exit 1; }
if [[ -z "$source_status" ]]; then
  echo "No Adwaita status directory supplied; status context will be omitted." >&2
elif [[ ! -d "$source_status" ]]; then
  echo "Adwaita status directory not found; status context will be omitted: $source_status" >&2
  source_status=""
fi
[[ -f "$skip_list" ]] || { echo "Skip list not found: $skip_list" >&2; exit 1; }
[[ -f "$alias_file" ]] || { echo "Mimetype alias list not found: $alias_file" >&2; exit 1; }
if [[ -L "$output" ]]; then
  echo "Refusing to build through a symlink: $output" >&2; exit 1
fi
if [[ -e "$output" ]]; then
  [[ -f "$output/.adwaita-noctalia-managed" ]] || {
    echo "Refusing to replace an unmanaged output directory: $output" >&2; exit 1;
  }
  rm -rf -- "$output"
fi
mkdir -p "$output/scalable/places" "$output/scalable/status" "$output/scalable/apps" "$output/scalable/mimetypes"
recolor="$script_dir/svg-recolor.py"
places_args=(--source-dir "$source_places" --mapping "$mapping" --output-dir "$output/scalable/places" --skip-list "$skip_list" --allow-empty)
[[ -n "$manifest" ]] && places_args+=(--manifest "$manifest")
[[ -n "$source_scalable" ]] && places_args+=(--allowed-root "$source_scalable")
python3 "$recolor" "${places_args[@]}"
if [[ -n "$source_status" ]]; then
  status_args=(--source-dir "$source_status" --mapping "$icon_mapping" --output-dir "$output/scalable/status" --skip-list "$skip_list" --allow-missing --allow-empty)
  [[ -n "$source_scalable" ]] && status_args+=(--allowed-root "$source_scalable")
  python3 "$recolor" "${status_args[@]}"
fi
python3 "$recolor" --source-dir "$assets_dir/apps" --mapping "$icon_mapping" --output-dir "$output/scalable/apps" --copy-unchanged
python3 "$recolor" --source-dir "$assets_dir/mimetypes" --mapping "$icon_mapping" --output-dir "$output/scalable/mimetypes" --copy-unchanged
if [[ "$icon_mapping" != "$mapping" && -f "$assets_dir/mimetypes/inode-directory.svg" ]]; then
  inode_manifest="$(mktemp)"
  trap 'rm -f -- "$inode_manifest"' EXIT
  printf 'inode-directory.svg\n' > "$inode_manifest"
  python3 "$recolor" --source-dir "$assets_dir/mimetypes" --manifest "$inode_manifest" --mapping "$mapping" --output-dir "$output/scalable/mimetypes" --copy-unchanged
fi
while read -r alias target extra; do
  [[ -z "${alias:-}" || "$alias" == \#* ]] && continue
  [[ -z "${extra:-}" ]] || { echo "Invalid alias entry: $alias $target $extra" >&2; exit 2; }
  [[ "$alias" =~ ^[A-Za-z0-9._+-]+\.svg$ && "$target" =~ ^[A-Za-z0-9._+-]+\.svg$ ]] || {
    echo "Invalid mimetype alias: $alias $target" >&2; exit 2;
  }
  if [[ -f "$output/scalable/mimetypes/$target" && ! -e "$output/scalable/mimetypes/$alias" ]]; then
    ln -s -- "$target" "$output/scalable/mimetypes/$alias"
  fi
done < "$alias_file"
cat > "$output/index.theme" <<'INDEX'
[Icon Theme]
Name=Adwaita-Noctalia
Comment=Adwaita icons recolored with the current Noctalia accent color
Example=folder
Inherits=Adwaita,hicolor
Directories=scalable/apps,scalable/mimetypes,scalable/places,scalable/status

[scalable/apps]
Context=Applications
Size=128
MinSize=8
MaxSize=512
Type=Scalable

[scalable/mimetypes]
Context=MimeTypes
Size=128
MinSize=8
MaxSize=512
Type=Scalable

[scalable/places]
Context=Places
Size=128
MinSize=8
MaxSize=512
Type=Scalable

[scalable/status]
Context=Status
Size=128
MinSize=8
MaxSize=512
Type=Scalable
INDEX
printf 'Managed by KangNguyenn/adwaita-icons. Do not edit manually.\n' > "$output/.adwaita-noctalia-managed"
echo "Built Adwaita-Noctalia theme at $output"
