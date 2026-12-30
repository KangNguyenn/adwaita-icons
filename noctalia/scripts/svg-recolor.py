#!/usr/bin/env python3
"""Safely recolor SVG trees using exact HEX tokens and a JSON palette."""
from __future__ import annotations

import argparse
import json
import re
import shutil
import sys
import xml.etree.ElementTree as ET
from pathlib import Path, PurePosixPath
from typing import Any, Iterator

# Do not match substrings inside longer hexadecimal tokens or identifiers.
HEX_TOKEN = re.compile(r"(?<![0-9a-zA-Z])#([0-9a-fA-F]{6})(?![0-9a-zA-Z])")


def _safe_relative_path(raw: str, origin: str, line_number: int) -> str:
    value = raw.strip().replace("\\", "/")
    path = PurePosixPath(value)
    if not value or path.is_absolute() or ".." in path.parts or len(path.parts) == 0:
        raise ValueError(f"{origin}:{line_number}: paths must stay inside the source directory")
    if path.suffix.lower() != ".svg" or any(part in ("", ".") for part in path.parts):
        raise ValueError(f"{origin}:{line_number}: expected a relative .svg path")
    return path.as_posix()


def read_path_list(path: Path, *, allow_empty: bool = False) -> list[str]:
    entries: list[str] = []
    for line_number, raw_line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        value = raw_line.strip()
        if not value or value.startswith("#"):
            continue
        entry = _safe_relative_path(value, str(path), line_number)
        if entry not in entries:
            entries.append(entry)
    if not entries and not allow_empty:
        raise ValueError(f"List is empty: {path}")
    return entries


def read_manifest(path: Path) -> list[str]:
    """Read an explicit list of relative SVG paths (subdirectories allowed)."""
    return read_path_list(path)


def read_skip_list(path: Path | None) -> set[str]:
    return set(read_path_list(path, allow_empty=True)) if path else set()


def load_mapping(path: Path) -> dict[str, str]:
    data: Any = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(data, dict):
        raise ValueError("Color mapping JSON must be an object")
    raw_mapping = data.get("mapping")
    if not isinstance(raw_mapping, dict) or not raw_mapping:
        raise ValueError("Color mapping JSON must contain a non-empty 'mapping' object")
    mapping: dict[str, str] = {}
    for source, target in raw_mapping.items():
        if not isinstance(source, str) or not isinstance(target, str):
            raise ValueError(f"Invalid mapping pair: {source!r} -> {target!r}")
        if not re.fullmatch(r"#[0-9a-fA-F]{6}", source) or not re.fullmatch(r"#[0-9a-fA-F]{6}", target):
            raise ValueError(f"Invalid mapping pair: {source!r} -> {target!r}")
        key = source.lower()
        if key in mapping and mapping[key] != target.lower():
            raise ValueError(f"Conflicting mapping for {source}")
        mapping[key] = target.lower()
    return mapping


def recolor_text(text: str, mapping: dict[str, str]) -> tuple[str, int]:
    """Replace complete six-digit HEX tokens only, case-insensitively."""
    replacements = 0

    def replace(match: re.Match[str]) -> str:
        nonlocal replacements
        source = "#" + match.group(1).lower()
        target = mapping.get(source)
        if target is None:
            return match.group(0)
        replacements += 1
        return target

    return HEX_TOKEN.sub(replace, text), replacements


def validate_svg(content: str, label: str) -> None:
    try:
        root = ET.fromstring(content)
    except ET.ParseError as exc:
        raise ValueError(f"Invalid SVG XML ({label}): {exc}") from exc
    if root.tag.rsplit("}", 1)[-1] != "svg":
        raise ValueError(f"Input is not an SVG document: {label}")


def recolor_file(source: Path, destination: Path, mapping: dict[str, str], *, copy_unchanged: bool = False) -> int:
    original = source.read_text(encoding="utf-8")
    validate_svg(original, str(source))
    recolored, count = recolor_text(original, mapping)
    if count == 0 and not copy_unchanged:
        return 0
    validate_svg(recolored, str(source))
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(recolored, encoding="utf-8")
    shutil.copystat(source, destination, follow_symlinks=True)
    return count


def iter_sources(
    source_dir: Path,
    manifest: Path | None,
    skip_list: set[str],
    allow_missing: bool,
    allowed_root: Path | None = None,
) -> Iterator[tuple[str, Path]]:
    root = source_dir.resolve(strict=True)
    boundary = (allowed_root or source_dir).resolve(strict=True)
    if not root.is_dir():
        raise ValueError(f"Source path is not a directory: {source_dir}")
    try:
        root.relative_to(boundary)
    except ValueError as exc:
        raise ValueError(f"Source directory escapes allowed root: {root} -> {boundary}") from exc

    if manifest:
        relative_paths = read_manifest(manifest)
    else:
        relative_paths = sorted(
            item.relative_to(root).as_posix()
            for item in root.rglob("*.svg")
            if item.is_file() or item.is_symlink()
        )

    seen: set[str] = set()
    for relative in relative_paths:
        if relative in skip_list:
            continue
        if relative in seen:
            continue
        seen.add(relative)
        unresolved = root.joinpath(*PurePosixPath(relative).parts)
        if not unresolved.exists():
            if allow_missing:
                print(f"Skipping unavailable SVG: {relative}", file=sys.stderr)
                continue
            raise ValueError(f"SVG source does not exist: {unresolved}")
        resolved = unresolved.resolve(strict=True)
        try:
            resolved.relative_to(boundary)
        except ValueError as exc:
            raise ValueError(f"Symlink escapes allowed root: {relative} -> {resolved}") from exc
        if not resolved.is_file():
            raise ValueError(f"SVG source is not a regular file: {relative}")
        yield relative, resolved


def process_tree(
    source_dir: Path,
    output_dir: Path,
    mapping: dict[str, str],
    *,
    manifest: Path | None = None,
    skip_list: set[str] | None = None,
    allow_missing: bool = False,
    copy_unchanged: bool = False,
    allowed_root: Path | None = None,
) -> tuple[int, int, int]:
    output_dir.mkdir(parents=True, exist_ok=True)
    processed = changed = occurrences = 0
    for relative, source in iter_sources(source_dir, manifest, skip_list or set(), allow_missing, allowed_root):
        destination = output_dir.joinpath(*PurePosixPath(relative).parts)
        count = recolor_file(source, destination, mapping, copy_unchanged=copy_unchanged)
        if count == 0 and not copy_unchanged:
            continue
        processed += 1
        occurrences += count
        changed += count > 0
    return processed, changed, occurrences


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-dir", required=True, type=Path)
    parser.add_argument("--allowed-root", type=Path, help="Optional shared root that internal symlinks may target")
    parser.add_argument("--mapping", required=True, type=Path)
    parser.add_argument("--output-dir", required=True, type=Path)
    parser.add_argument("--manifest", type=Path, help="Optional explicit SVG manifest; default scans recursively")
    parser.add_argument("--skip-list", type=Path, help="Optional list of relative SVG paths to leave untouched")
    parser.add_argument("--allow-missing", action="store_true")
    parser.add_argument("--copy-unchanged", action="store_true", help="Copy valid SVGs even if no mapped color occurs")
    parser.add_argument("--allow-empty", action="store_true", help="Succeed when a context contains no recolorable SVGs")
    args = parser.parse_args()

    try:
        mapping = load_mapping(args.mapping)
        processed, changed, occurrences = process_tree(
            args.source_dir,
            args.output_dir,
            mapping,
            manifest=args.manifest,
            skip_list=read_skip_list(args.skip_list),
            allow_missing=args.allow_missing,
            copy_unchanged=args.copy_unchanged,
            allowed_root=args.allowed_root,
        )
        if processed == 0 and not args.allow_empty:
            raise ValueError(f"No SVG files were emitted from {args.source_dir}")
        print(f"Processed {processed} SVG(s); recolored {changed} file(s), {occurrences} color occurrence(s).")
    except (OSError, ValueError, json.JSONDecodeError) as exc:
        print(f"svg-recolor.py: error: {exc}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
