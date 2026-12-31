import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).parents[1]
ASSETS = ROOT / "noctalia" / "assets"
ALIASES = ROOT / "noctalia" / "manifests" / "mimetypes" / "aliases.txt"
PINNED = "4bc0052caac32d594b8aac49ce713d4f7a771615"


class BundledAssetTests(unittest.TestCase):
    def test_source_and_license_are_documented(self):
        readme = (ASSETS / "README.md").read_text(encoding="utf-8")
        self.assertIn(PINNED, readme)
        self.assertEqual((ASSETS / "LICENSE").read_bytes(), (ROOT / "LICENSE").read_bytes())

    def test_application_and_mimetype_assets_parse(self):
        apps = sorted((ASSETS / "apps").glob("*.svg"))
        mimes = sorted((ASSETS / "mimetypes").glob("*.svg"))
        self.assertGreaterEqual(len(apps), 6)
        self.assertGreaterEqual(len(mimes), 10)
        for path in apps + mimes:
            with self.subTest(path=path.relative_to(ASSETS)):
                root = ET.parse(path).getroot()
                self.assertEqual(root.tag.rsplit("}", 1)[-1], "svg")

    def test_noctalia_template_uses_primary_container_and_on_primary_container(self):
        template = (ROOT / "noctalia" / "colors.txt.template").read_text(encoding="utf-8")
        lines = [line.strip() for line in template.splitlines() if line.strip()]
        self.assertEqual(
            lines,
            [
                "{{ colors.primary_container.default.hex }}",
                "{{ colors.on_primary_container.default.hex }}",
            ],
        )

    def test_all_alias_targets_exist(self):
        mime_dir = ASSETS / "mimetypes"
        aliases = []
        for raw in ALIASES.read_text(encoding="utf-8").splitlines():
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            parts = line.split()
            self.assertEqual(len(parts), 2, line)
            alias, target = parts
            self.assertTrue((mime_dir / target).is_file(), target)
            aliases.append(alias)
        self.assertGreaterEqual(len(aliases), 20)
        self.assertEqual(len(aliases), len(set(aliases)))


if __name__ == "__main__":
    unittest.main()
