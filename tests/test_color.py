import importlib.util
import unittest
from pathlib import Path

SCRIPT = Path(__file__).parents[1] / "noctalia" / "scripts" / "color.py"
SPEC = importlib.util.spec_from_file_location("color", SCRIPT)
color = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
SPEC.loader.exec_module(color)


class ColorTests(unittest.TestCase):
    def test_normalizes_hex(self):
        self.assertEqual(color.normalize_hex(" D580A5 "), "#d580a5")
        self.assertEqual(color.normalize_hex("#D580A5"), "#d580a5")

    def test_rejects_invalid_hex(self):
        for value in ("red", "#123", "#12345678", "12345g", "#12 3456"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                color.normalize_hex(value)

    def test_original_six_mapping_is_unchanged(self):
        expected = {
            "#3f8ae5": "#d47ca2",
            "#438de6": "#d580a5",
            "#62a0ea": "#de9ab8",
            "#a4caee": "#edd1dd",
            "#afd4ff": "#f9e1eb",
            "#c0d5ea": "#f2e4ea",
        }
        result = color.build_mapping("#D580A5")
        self.assertEqual({k: result["mapping"][k] for k in color.SOURCE_COLORS}, expected)

    def test_extended_mapping_contains_bundled_blue_anchors(self):
        result = color.build_mapping("#79B88C")
        self.assertEqual(set(result["mapping"]), set(color.ALL_SOURCE_COLORS))
        self.assertTrue(set(color.EXTENDED_SOURCE_COLORS).issubset(result["mapping"]))
        self.assertEqual(result["accent"], "#79b88c")
        self.assertEqual(result["algorithm"], "hsl-anchor-offset-v1")

    def test_semantic_blue_and_brand_colors_are_not_mapped(self):
        self.assertNotIn("#306998", color.ALL_SOURCE_COLORS)  # Python brand blue
        self.assertIn("#1c71d8", color.ALL_SOURCE_COLORS)  # Nautilus accent stripe
        self.assertIn("#b3d3f9", color.ALL_SOURCE_COLORS)  # HTML/web globe accent tint
        self.assertIn("#d7e8fc", color.ALL_SOURCE_COLORS)  # HTML/web globe highlight
        self.assertNotIn("#cb2b31", color.ALL_SOURCE_COLORS)

    def test_different_accents_produce_different_palettes(self):
        pink = color.build_mapping("#D580A5")["mapping"]
        green = color.build_mapping("#79B88C")["mapping"]
        self.assertNotEqual(pink, green)

    def test_front_color_overrides_front_surface_token(self):
        result = color.build_mapping("#384379", front_color="#DEE0FF")
        self.assertEqual(result["mapping"]["#438de6"], "#384379")
        self.assertEqual(result["mapping"]["#a4caee"], "#dee0ff")
        self.assertEqual(result["front_color"], "#dee0ff")

    def test_invalid_front_color_raises(self):
        with self.assertRaises(ValueError):
            color.build_mapping("#384379", front_color="not-a-hex")


if __name__ == "__main__":
    unittest.main()
