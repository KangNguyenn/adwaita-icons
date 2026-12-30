# Adwaita Icons

Dynamic accent-color folder icons for the Adwaita icon theme, integrated through a Noctalia user template.

## First release: standard folders

The first version reads Noctalia's rendered accent HEX and creates a user-level `Adwaita-Noctalia` icon-theme overlay. It recolors an explicit list of standard folder SVGs from the Adwaita theme installed on the user's machine. Other icons inherit from the original Adwaita theme.

- Arbitrary HEX accent colors; no preset palette selection.
- Six-tone mapping keeps the folder's light/dark shading.
- Only manifest-listed SVGs are touched.
- No root privileges; the system icon theme remains unchanged.
- Optional GSettings activation and GTK icon-cache refresh.
- Safe replacement marker and an undo hook.
- GitHub Actions tests, build artifacts, and tagged releases.

Branded/custom folders, application icons, status icons, and mimetypes are outside Phase 1.

## Requirements

Linux, installed Adwaita icon theme, Bash, Python 3.9+, and optionally `gtk-update-icon-cache` and GSettings.

## Install as a Noctalia user template

New catalog integrations with executable hooks require Noctalia maintainer approval, so this project is initially distributed as a user template.

1. Clone the repository to a stable path:

   ```sh
   git clone https://github.com/KangNguyenn/adwaita-icons.git \
     "$HOME/.local/share/noctalia-user-templates/adwaita-icons"
   ```

2. Merge `noctalia/user-template.toml.example` into `~/.config/noctalia/config.toml`.
3. Enable `adwaita_icons` in Noctalia Settings → Templates.
4. Change or re-apply your Noctalia theme. The hook reads the rendered color file and rebuilds the icon theme.

See [noctalia/README.md](noctalia/README.md) for requirements, installation behavior, manual use, and undo instructions.

## Development

```sh
python3 -m unittest discover -s tests -v
bash tests/test_build.sh
bash tests/test_apply.sh
bash scripts/package.sh 0.1.0
```

GitHub Actions runs lint and integration tests on pushes and pull requests, then uploads ZIP/TAR.GZ artifacts. Pushing a `v*` tag runs the release workflow and creates a GitHub Release with archives and SHA256 checksums.

## Phase 2 extension point

`noctalia/manifests/folders/standard.txt` is the Phase 1 input list. `custom.txt` is reserved for branded/custom folder SVGs. Phase 2 can add its source assets and populate that manifest while reusing the same color engine, SVG recolorer, Noctalia hooks, and installer.

## Acknowledgements

- [Adwaita Colors](https://github.com/dpejoh/Adwaita-Colors) for the six-color accent palette and recoloring approach.
- [GNOME Adwaita icon theme](https://github.com/GNOME/adwaita-icon-theme) for the SVG assets read from the user's installed theme.
- [Noctalia community templates](https://github.com/noctalia-dev/community-templates) for template conventions.

This project does not redistribute GNOME icon assets; it reads them from the user's installed Adwaita theme.
