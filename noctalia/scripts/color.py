#!/usr/bin/env python3
"""Generate a dynamic Adwaita accent palette from a validated HEX color."""
from __future__ import annotations

import argparse
import colorsys
import json
import re
import sys
from pathlib import Path
from typing import Any

# Keep these six original anchors first and unchanged. They are the Adwaita
# folder/status accent palette from Adwaita Colors' pinned blue source.
SOURCE_COLORS = (
    "#3f8ae5",
    "#438de6",
    "#62a0ea",
    "#a4caee",
    "#afd4ff",
    "#c0d5ea",
)

# Additional accent tones present in the pinned Adwaita-Colors blue app and
# mimetype source SVGs. Other blue-looking values (for example brand/semantic
# colors such as Python blue, calendar category colors, and network states)
# are deliberately not included.
EXTENDED_SOURCE_COLORS = (
    "#1a5fb4",  # darker accent/shadow used by bundled icons
    "#3584e4",  # primary app/mimetype blue
    "#98c1f1",  # light highlight (executable mimetype)
    "#99c1f1",  # light highlight (model mimetype)
    "#1c71d8",  # Nautilus icon accent stripe in the pinned blue asset
    "#b3d3f9",  # light accent tint in bundled HTML/web globe icons
    "#d7e8fc",  # pale accent highlight in bundled HTML/web globe icons
)
ALL_SOURCE_COLORS = tuple(dict.fromkeys(SOURCE_COLORS + EXTENDED_SOURCE_COLORS))
REFERENCE_COLOR = "#438de6"
FRONT_SURFACE_COLOR = "#a4caee"
HEX_RE = re.compile(r"^#?[0-9a-fA-F]{6}$")


def normalize_hex(value: str) -> str:
    """Return a normalized #rrggbb value or raise ValueError."""
    value = value.strip()
    if not HEX_RE.fullmatch(value):
        raise ValueError(f"Invalid accent color {value!r}; expected #RRGGBB")
    return "#" + value.lstrip("#").lower()


def clamp(value: float, low: float, high: float) -> float:
    return max(low, min(high, value))


def hex_to_hsl(value: str) -> tuple[float, float, float]:
    rgb = tuple(int(value[i : i + 2], 16) / 255.0 for i in (1, 3, 5))
    hue, lightness, saturation = colorsys.rgb_to_hls(*rgb)
    return hue, saturation, lightness


def hsl_to_hex(hue: float, saturation: float, lightness: float) -> str:
    rgb = colorsys.hls_to_rgb(
        hue % 1.0,
        clamp(lightness, 0.08, 0.94),
        clamp(saturation, 0.0, 1.0),
    )
    return "#" + "".join(f"{round(channel * 255):02x}" for channel in rgb)


def build_mapping(accent: str, front_color: str | None = None) -> dict[str, Any]:
    """Shift accent hue and retain each source color's HSL offsets.

    The original six mappings are calculated with the original algorithm and
    reference anchor. Extending the source list does not alter those results.
    When ``front_color`` is provided (e.g. Material 3 ``on_primary_container``),
    it directly overrides the front folder surface token (``#a4caee``).
    """
    accent = normalize_hex(accent)
    target_h, target_s, target_l = hex_to_hsl(accent)
    _ref_h, ref_s, ref_l = hex_to_hsl(REFERENCE_COLOR)

    mapping: dict[str, str] = {}
    for source in ALL_SOURCE_COLORS:
        _source_h, source_s, source_l = hex_to_hsl(source)
        saturation_ratio = source_s / ref_s if ref_s > 0.0001 else 1.0
        new_s = clamp(target_s * saturation_ratio, 0.0, 1.0)
        new_l = clamp(target_l + (source_l - ref_l), 0.08, 0.94)
        mapping[source] = hsl_to_hex(target_h, new_s, new_l)

    result: dict[str, Any] = {
        "schema_version": 1,
        "accent": accent,
        "algorithm": "hsl-anchor-offset-v1",
        "mapping": mapping,
    }
    if front_color is not None:
        normalized_front = normalize_hex(front_color)
        mapping[FRONT_SURFACE_COLOR] = normalized_front
        result["front_color"] = normalized_front

    return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("accent", help="Accent color in #RRGGBB or RRGGBB form")
    parser.add_argument("--front-color", help="Optional override for the front folder surface (#a4caee)")
    parser.add_argument("--output", type=Path, help="Write JSON mapping to this path (stdout if omitted)")
    args = parser.parse_args()
    try:
        result = build_mapping(args.accent, front_color=args.front_color)
    except ValueError as exc:
        print(f"color.py: error: {exc}", file=sys.stderr)
        return 2

    payload = json.dumps(result, indent=2, sort_keys=True) + "\n"
    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(payload, encoding="utf-8")
    else:
        sys.stdout.write(payload)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
