#!/usr/bin/env bash
set -Eeuo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
version="${1:-dev}"
if [[ ! "$version" =~ ^[A-Za-z0-9._+-]+$ ]]; then
  echo "Invalid package version: $version" >&2
  exit 2
fi
dist="$root/dist"
name="adwaita-icons-noctalia-$version"
rm -rf "$dist"
mkdir -p "$dist/staging/$name"
cp -a "$root/noctalia" "$dist/staging/$name/"
cp "$root/README.md" "$root/LICENSE" "$dist/staging/$name/"
find "$dist/staging" -type d -name __pycache__ -prune -exec rm -rf {} +
find "$dist/staging" -type f -name "*.py[co]" -delete
(
  cd "$dist/staging"
  tar -czf "$dist/$name.tar.gz" "$name"
  zip -qr "$dist/$name.zip" "$name"
)
(
  cd "$dist"
  sha256sum "$name.tar.gz" "$name.zip" > SHA256SUMS
)
rm -rf "$dist/staging"
echo "Packages created in $dist"
