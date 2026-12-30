#!/usr/bin/env python3
"""Generate an Adwaita-compatible six-tone color mapping from an accent HEX."""

from __future__ import annotations

import argparse
import colorsys
import json
import re
import sys
from pathlib import Path
from typing import Any

# These are the six accent blues used by Adwaita Colors' current variants.conf.
SOURCE_COLORS = (
    "#3f8ae5",
    "#438de6",
    "#62a0ea",
    "#a4caee",
    "#afd4ff",
    "#c0d5ea",
)
REFERENCE_COLOR = "#438de6"
HEX_RE = re.compile(r"^#?(?:[0-9a-fA-F]{6})$")


def normalize_hex(value: str) -> str:
    """Return a normalized #RRGGBB value or raise ValueError."""
    value = value.strip()
    if not HEX_RE.fullmatch(value):
        raise ValueError(f"Invalid accent color {value!r}; expected #RRGGBB")
    return "#" + value.lstrip("#").lower()


def clamp(value: float, low: float, high: float) -> float:
    return max(low, min(high, value))


def hex_to_hsl(value: str) -> tuple[float, float, float]:
    rgb = tuple(int(value[i : i + 2], 16) / 255.0 for i in (1, 3, 5))
    # colorsys returns HLS, not HSL.
    hue, lightness, saturation = colorsys.rgb_to_hls(*rgb)
    return hue, saturation, lightness


def hsl_to_hex(hue: float, saturation: float, lightness: float) -> str:
    rgb = colorsys.hls_to_rgb(hue % 1.0, clamp(lightness, 0.08, 0.94), clamp(saturation, 0.0, 1.0))
    channels = tuple(round(channel * 255) for channel in rgb)
    return "#" + "".join(f"{channel:02x}" for channel in channels)


def build_mapping(accent: str) -> dict[str, Any]:
    """Shift the source palette to the accent hue while preserving tonal offsets.

    The middle Adwaita blue (#438de6) anchors the palette. Each source tone keeps
    its relative HSL lightness and saturation compared with that anchor, while
    adopting the requested accent hue and saturation. This retains separate
    dark/light tones for gradients instead of replacing every source blue with
    one flat color.
    """
    accent = normalize_hex(accent)
    target_h, target_s, target_l = hex_to_hsl(accent)
    ref_h, ref_s, ref_l = hex_to_hsl(REFERENCE_COLOR)
    del ref_h  # The source hue is intentionally replaced with the accent hue.

    mapping: dict[str, str] = {}
    for source in SOURCE_COLORS:
        _source_h, source_s, source_l = hex_to_hsl(source)
        if ref_s > 0.0001:
            saturation_ratio = source_s / ref_s
        else:  # Defensive; the fixed Adwaita reference is saturated.
            saturation_ratio = 1.0
        new_s = clamp(target_s * saturation_ratio, 0.0, 1.0)
        new_l = clamp(target_l + (source_l - ref_l), 0.08, 0.94)
        mapping[source] = hsl_to_hex(target_h, new_s, new_l)

    return {
        "schema_version": 1,
        "accent": accent,
        "algorithm": "hsl-anchor-offset-v1",
        "mapping": mapping,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("accent", help="Accent color in #RRGGBB or RRGGBB form")
    parser.add_argument("--output", type=Path, help="Write JSON mapping to this path (stdout if omitted)")
    args = parser.parse_args()

    try:
        result = build_mapping(args.accent)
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
