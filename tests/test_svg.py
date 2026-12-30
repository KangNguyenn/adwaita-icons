import importlib.util
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).parents[1] / "noctalia" / "scripts" / "svg-recolor.py"
SPEC = importlib.util.spec_from_file_location("svg_recolor", SCRIPT)
svg = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
SPEC.loader.exec_module(svg)


class SvgTests(unittest.TestCase):
    def test_recolors_exact_hex_tokens(self):
        original = '<svg><path fill="#438DE6"/><path style="stroke:#a4caee"/></svg>'
        mapping = {"#438de6": "#d580a5", "#a4caee": "#f0c2d5"}
        updated, count = svg.recolor_text(original, mapping)
        self.assertEqual(count, 2)
        self.assertIn('fill="#d580a5"', updated)
        self.assertIn("stroke:#f0c2d5", updated)

    def test_does_not_replace_partial_hex_or_unmapped_color(self):
        original = '<svg><path fill="#1438DE"/><path stroke="#ffffff"/></svg>'
        updated, count = svg.recolor_text(original, {"#438de6": "#d580a5"})
        self.assertEqual(count, 0)
        self.assertEqual(updated, original)

    def test_manifest_rejects_path_traversal(self):
        with tempfile.TemporaryDirectory() as directory:
            manifest = Path(directory) / "bad.txt"
            manifest.write_text("../escape.svg\n", encoding="utf-8")
            with self.assertRaises(ValueError):
                svg.read_manifest(manifest)

    def test_recolor_file_validates_xml(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source.svg"
            target = root / "target.svg"
            source.write_text(
                '<svg xmlns="http://www.w3.org/2000/svg"><path fill="#438de6"/></svg>',
                encoding="utf-8",
            )
            count = svg.recolor_file(source, target, {"#438de6": "#d580a5"})
            self.assertEqual(count, 1)
            self.assertIn("#d580a5", target.read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
