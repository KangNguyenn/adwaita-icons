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
        for value in ("red", "#123", "#12345678", "12345g"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                color.normalize_hex(value)

    def test_mapping_has_all_six_source_colors(self):
        mapping = color.build_mapping("#D580A5")
        self.assertEqual(set(mapping["mapping"]), set(color.SOURCE_COLORS))
        self.assertEqual(mapping["accent"], "#d580a5")
        self.assertEqual(len(set(mapping["mapping"].values())), 6)

    def test_different_accents_produce_different_palettes(self):
        pink = color.build_mapping("#D580A5")["mapping"]
        green = color.build_mapping("#79B88C")["mapping"]
        self.assertNotEqual(pink, green)


if __name__ == "__main__":
    unittest.main()
