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
        src = '<svg><path fill="#438DE6"/><path style="stroke:#a4caee"/></svg>'
        out, count = svg.recolor_text(src, {"#438de6": "#d580a5", "#a4caee": "#f0c2d5"})
        self.assertEqual(count, 2)
        self.assertIn('fill="#d580a5"', out)
        self.assertIn("stroke:#f0c2d5", out)

    def test_partial_and_unmapped_hex_are_untouched(self):
        src = '<svg><path fill="#1438DE"/><path fill="#438de6ff"/><path fill="#12345"/><path stroke="#ffffff"/></svg>'
        out, count = svg.recolor_text(src, {"#438de6": "#d580a5"})
        self.assertEqual(count, 0)
        self.assertEqual(out, src)

    def test_manifest_rejects_path_traversal(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "manifest.txt"
            path.write_text("../escape.svg\n", encoding="utf-8")
            with self.assertRaises(ValueError):
                svg.read_manifest(path)

    def test_nested_manifest_paths_are_supported(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "manifest.txt"
            path.write_text("status/network.svg\n", encoding="utf-8")
            self.assertEqual(svg.read_manifest(path), ["status/network.svg"])

    def test_recolor_validates_xml_before_and_after(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "source.svg"
            target = Path(directory) / "target.svg"
            source.write_text('<svg xmlns="http://www.w3.org/2000/svg"><path fill="#438de6"/></svg>', encoding="utf-8")
            self.assertEqual(svg.recolor_file(source, target, {"#438de6": "#d580a5"}), 1)
            self.assertIn("#d580a5", target.read_text(encoding="utf-8"))
            source.write_text("<svg><path></svg>", encoding="utf-8")
            with self.assertRaises(ValueError):
                svg.recolor_file(source, target, {"#438de6": "#d580a5"})

    def test_mapping_json_must_be_an_object(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "mapping.json"
            path.write_text("[]", encoding="utf-8")
            with self.assertRaises(ValueError):
                svg.load_mapping(path)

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
            (source_dir / "real.svg").write_text("<svg/>", encoding="utf-8")
            (source_dir / "alias.svg").symlink_to("real.svg")
            entries = list(svg.iter_sources(source_dir, None, set(), False))
            self.assertEqual({name for name, _ in entries}, {"real.svg", "alias.svg"})
            outside = root / "outside.svg"
            outside.write_text("<svg/>", encoding="utf-8")
            (source_dir / "escape.svg").symlink_to(outside)
            with self.assertRaises(ValueError):
                list(svg.iter_sources(source_dir, None, set(), False))


    def test_symlink_between_adwaita_contexts_is_allowed_with_shared_root(self):
        with tempfile.TemporaryDirectory() as directory:
            scalable = Path(directory) / "scalable"
            places = scalable / "places"
            status = scalable / "status"
            places.mkdir(parents=True)
            status.mkdir()
            (places / "folder.svg").write_text("<svg/>", encoding="utf-8")
            (status / "folder-open.svg").symlink_to("../places/folder.svg")
            entries = list(svg.iter_sources(status, None, set(), False, scalable))
            self.assertEqual(entries, [("folder-open.svg", (places / "folder.svg").resolve())])

    def test_symlink_outside_shared_root_is_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            scalable = root / "scalable"
            status = scalable / "status"
            status.mkdir(parents=True)
            outside = root / "outside.svg"
            outside.write_text("<svg/>", encoding="utf-8")
            (status / "escape.svg").symlink_to(outside)
            with self.assertRaisesRegex(ValueError, "Symlink escapes allowed root"):
                list(svg.iter_sources(status, None, set(), False, scalable))

    def test_skip_list_omits_exact_relative_paths(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "source"
            source.mkdir()
            for name in ("keep.svg", "skip.svg"):
                (source / name).write_text("<svg/>", encoding="utf-8")
            found = [name for name, _ in svg.iter_sources(source, None, {"skip.svg"}, False)]
            self.assertEqual(found, ["keep.svg"])


if __name__ == "__main__":
    unittest.main()
