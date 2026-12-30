import importlib.util
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).parents[1] / "noctalia" / "scripts" / "svg-recolor.py"
SPEC = importlib.util.spec_from_file_location("svg_recolor", SCRIPT)
svg = importlibb.util.module_from_spec(SPEC)
assert SPEC.loader is not None
SPEC.loader.exec_module(svg)


class SvgTests(unittest.TestCase):
    def test_recolors_exact_hex_tokens(self):
        original = '<svg><path fill="#438DE6"/><path style="stroke:#a4caee"/></svg>'
        updated, count = svg.recolor_text(original, {"#438de6": "#d580a5", "#a4caee": "#f0c2d5"})
        self.assertEqual(count, 2)
        self.assertIn('fill="#d580a5', updated)
        self.assertIn("stroke:#f0c2d5", updated)

    def test_does_not_replace_partial_or_unmapped_hex(self):
        original = '<svg><path fill="#1438DE"/><path fill="#438de6ff"/><path fill="#12345"/><path stroke="#ffffff"/></svg>'
        updated, count = svg.recolor_text(original, {"#438de6": "#d580a5"})
        self.assertEqual(count, 0)
        self.assertEqual(updated, original)

    def test_manifest_rejects_path_traversal(self):
        with tempfile.TemporaryDirectory() as directory:
            manifest = Path(directory) / "bad.txt"
            manifest.write_text("../escape.svg\n", encoding="utf-8")
            with self.assertRaises(ValueError):
                svg.read_manifest(manifest)

    def test_nested_manifest_paths_are_supported(self):
        with tempfile.TemporaryDirectory() as directory:
            manifest = Path(directory) / "items.txt"
            manifest.write_text("status/network.svg\n", encoding="utf-8")
            self.assertEqual(svg.read_manifest(manifest), ["status/network.svg"])

    def test_recolor_file_validates_xml(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source, target = root / "source.svg", root / "target.svg"
            source.write_text('<svg xmlns="http://www.w3.org/2000/svg"><path fill="#438de6"/></svg>', encoding="utf-8")
            self.assertEqual(svg.recolor_file(source, target, {"#438de6": "#d580a5"}), 1)
            self.assertIn("#d580a5", target.read_text(encoding="utf-8"))
            source.write_text("<svg><path></svg>", encoding="utf-8")
            with self.assertRaises(ValueError):
                svg.recolor_file(source, target, {"#438de6": "#d580a5"})

    def test_mapping_json_must_be_an_object(self):
        with tempfile.TemporaryDirectory() as directory:
            mapping_file = Path(directory) / "mapping.json"
            mapping_file.write_text("[]", encoding="utf-8")
            with self.assertRaises(ValueError):
                svg.load_mapping(mapping_file)

    def test_copy_unchanged_is_supported(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source, target = root / "source.svg", root / "out" / "source.svg"
            source.write_text('<svg><path fill="#306998"/></svg>', encoding="utf-8")
            self.assertEqual(svg.recolor_file(source, target, {"#438de6": "#d580a5"}, copy_unchanged=True), 0)
            self.assertEqual(source.read_text(), target.read_text())

    def test_symlink_inside_source_is_safe_and_escape_is_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source_dir = root / "source"
            source_dir.mkdir()
            (source_dir / "real.svg").write_text('<svg><path fill="#438de6"/></svg>', encoding="utf-8")
            (source_dir / "alias.svg").symlink_to("real.svg")
            items = list(svg.iter_sources(source_dir, None, set(), False))
            self.assertEqual({name for name, _ in items}, {"real.svg", "alias.svg"})
            outside = root / "outside.svg"
            outside.write_text('<svg/>', encoding="utf-8")
            (source_dir / "escape.svg").symlink_to(outside)
            with self.assertRaises(ValueError):
                list(svg.iter_sources(source_dir, None, set(), False))

    def test_skip_list_omits_exact_relative_paths(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source"
            source.mkdir()
            for name in ("keep.svg", "skip.svg"):
                (source / name).write_text('<svg/>', encoding="utf-8")
            self.assertEqual([p for p, _ in svg.iter_sources(source, None, {"skip.svg"}, False)], ["keep.svg"])


if __name__ == "__main__":
    unittest.main()
