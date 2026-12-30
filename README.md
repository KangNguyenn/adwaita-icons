# Adwaita-Noctalia

A dynamically generated Adwaita icon-theme overlay that follows Noctalia's original wallpaper-extracted `source_color`, rather than its derived `primary` role. The icon theme is generated from the current HEX value; no fixed color variants are shipped.

## Coverage

| Context | Source | Behavior |
|---|---|---|
| Places | Installed Adwaita `scalable/places/` | Recursively scans SVGs and emits only those containing allow-listed accent colors. |
| Status | Installed Adwaita `scalable/status/` | Same scan-and-overlay behavior as Places. |
| Applications | Pinned Adwaita-Colors blue SVGs | Recolors mapped tokens and copies valid SVGs unchanged where needed. |
| Mimetypes | Pinned Adwaita-Colors blue SVGs | Recolors mapped tokens and creates safe relative aliases when target icons exist. |

The system Adwaita theme is never modified or copied wholesale. Places semantic exceptions are recorded in `noctalia/manifests/skip-icons.txt`; aliases are recorded in `noctalia/manifests/mimetypes/aliases.txt`. Other icons fall back through `Inherits=Adwaita,hicolor`.

## Color mapping

The six original Adwaita source anchors remain unchanged: `#3f8ae5`, `#438de6`, `#62a0ea`, `#a4caee`, `#afd4ff`, and `#c0d5ea`. The explicit extension covers blue accents used by the bundled source SVGs; other brand and semantic colors are not added to the allow-list. Hue follows Noctalia while saturation and lightness offsets are retained with the existing HSL anchor-offset algorithm.

## Noctalia user template

1. Clone this repository to `$XDG_DATA_HOME/noctalia-user-templates/adwaita-icons` (default: `~/.local/share/noctalia-user-templates/adwaita-icons`).
2. Merge `noctalia/user-template.toml.example` into `~/.config/noctalia/config.toml`.
3. Enable the `adwaita_icons` user template in Noctalia Settings → Templates.
4. Noctalia renders `noctalia/colors.txt.template` to the configured cache path; it reads `colors.source_color.default.hex`, the source seed extracted from the wallpaper before Material 3 derives `primary`. This requires a wallpaper-generated palette. Its synchronous post-hook builds and installs the overlay after the source color changes.

Noctalia v5.8.0 user-template entries expose `post_hook` but not `undo_hook`. The supplied `noctalia/undo.sh` is therefore run manually when uninstalling. This project is not submitted to the community catalog while the integration is user-template-only.

See [the integration guide](noctalia/README.md) for installation paths, safety behavior, manual build and undo instructions.

## Requirements and tests

Linux, Bash, Python 3.9+, and an installed Adwaita icon theme. GSettings and `gtk-update-icon-cache` are optional.

```sh
python3 -m compileall -q noctalia/scripts tests
python3 -m unittest discover -s tests -v
bash tests/test_build.sh
bash tests/test_apply.sh
shellcheck noctalia/apply.sh noctalia/undo.sh noctalia/scripts/*.sh tests/*.sh scripts/*.sh
```

GitHub Actions runs Python, multi-context build, integration, ShellCheck, TOML, SVG and alias validation on pushes and pull requests. The workflow also builds ZIP/TAR.GZ packages and SHA256 checksums.

## Bundled source and license

Bundled apps and mimetype SVGs are copied from the blue variant of [dpejoh/Adwaita-Colors](https://github.com/dpejoh/Adwaita-Colors) at revision [`4bc0052caac32d594b8aac49ce713d4f7a771615`](https://github.com/dpejoh/Adwaita-Colors/tree/4bc0052caac32d594b8aac49ce713d4f7a771615). See [asset attribution](noctalia/assets/README.md) and the bundled GPL-3.0 license.

## License

GPL-3.0. See [LICENSE](LICENSE).
