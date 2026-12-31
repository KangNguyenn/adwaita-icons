# Adwaita-Noctalia — user-template integration

This integration creates a user-level icon-theme overlay from Noctalia's Material 3 `primary_container` role. It is intentionally distributed as a **user template** first, not a community-catalog entry.

> Noctalia v5.8.0 documents `undo_hook` for community templates, but user-template entries expose `pre_hook` and `post_hook` only. As this integration remains a user template, automatic disable-time undo is not supported by Noctalia. Run `undo.sh` manually when uninstalling.

## Generated contexts

- `scalable/places/` — only installed Adwaita Places SVGs containing a mapped accent token.
- `scalable/status/` — only installed Adwaita Status SVGs containing a mapped accent token.
- `scalable/apps/` — pinned upstream blue GNOME/application SVGs, copied unchanged where they do not use a mapped token.
- `scalable/mimetypes/` — pinned upstream blue mimetype SVGs plus relative aliases.

The system theme remains untouched. The generated theme declares `Inherits=Adwaita,hicolor`.

## Install

Install the repository at the documented default path (or adjust the template paths):

```sh
git clone https://github.com/KangNguyenn/adwaita-icons.git \
  "$XDG_DATA_HOME/noctalia-user-templates/adwaita-icons"
```

Merge `user-template.toml.example` into `~/.config/noctalia/config.toml`:

```toml
[theme.templates.user.adwaita_icons]
input_path = "$XDG_DATA_HOME/noctalia-user-templates/adwaita-icons/noctalia/colors.txt.template"
output_path = "$XDG_CACHE_HOME/noctalia/adwaita-icons/colors-final"
post_hook = "bash \"$(printenv XDG_DATA_HOME || printf %s \"$HOME/.local/share\")/noctalia-user-templates/adwaita-icons/noctalia/apply.sh\""
hook_async = false
```

Enable `adwaita_icons` under Noctalia Settings → Templates. The template input renders `{{ colors.primary_container.dark.hex }}` on line 1 (folder back tab / anchor) and `{{ colors.primary.dark.hex }}` on line 2 (folder front surface `#a4caee`, and the accent anchor for non-folder icons in `apps/`, `mimetypes/`, and `status/`). Locking `.dark.hex` keeps folder and icon contrast consistent across both Dark and Light modes. `hook_async = false` prevents overlapping rebuilds.

## Runtime and safety

1. Noctalia writes the active `primary_container` color role to the configured output path.
2. `apply.sh` validates the HEX value and locates installed Adwaita from `ADWAITA_ICON_DIR`, `XDG_DATA_HOME`, `XDG_DATA_DIRS`, and conventional locations.
3. `color.py` creates a palette using the unchanged six anchors plus explicit upstream blue accent tokens.
4. `build-theme.sh` scans Places and Status, processes bundled Applications and Mimetypes, and builds the four-context overlay.
5. `install-theme.sh` installs only a theme with this project's ownership marker and changes GSettings only when the current icon theme is Adwaita (or already this theme with an integration-owned saved previous value).

If a different icon theme such as Papirus is active, the installer does not replace it.

## XDG paths and overrides

- Theme: `$XDG_DATA_HOME/icons/Adwaita-Noctalia` (default `~/.local/share/icons`)
- State: `$XDG_STATE_HOME/adwaita-noctalia` (default `~/.local/state`)
- Build cache: `$XDG_CACHE_HOME/noctalia/adwaita-icons` (default `~/.cache`)
- `NOCTALIA_ADWAITA_COLOR_FILE` — rendered accent file override.
- `ADWAITA_ICON_DIR` — installed Adwaita source override.
- `ADWAITA_NOCTALIA_ASSETS_DIR` — bundled assets override for tests.
- `ADWAITA_NOCTALIA_SKIP_LIST`, `ADWAITA_NOCTALIA_ALIAS_FILE` — manifest overrides.
- `ADWAITA_NOCTALIA_DISABLE_GSETTINGS=1` — do not change GSettings.

## Manual build

```sh
python3 noctalia/scripts/color.py '#D580A5' --output /tmp/mapping.json
bash noctalia/scripts/build-theme.sh \
  --source-theme /usr/share/icons/Adwaita \
  --mapping /tmp/mapping.json \
  --output /tmp/Adwaita-Noctalia
```

The builder refuses to replace an output directory without the ownership marker.

## Undo / uninstall

Noctalia user templates currently have no disable-time `undo_hook`. Switch to another icon theme first, then run:

```sh
bash "$XDG_DATA_HOME/noctalia-user-templates/adwaita-icons/noctalia/undo.sh"
```

The script restores the saved icon theme only if `Adwaita-Noctalia` is still selected, then removes the output only when its ownership marker is present. If GSettings cannot be inspected, it conservatively keeps the installed theme unless `ADWAITA_NOCTALIA_FORCE_REMOVE=1` is explicitly set.

## Upstream assets

The blue app/mimetype SVGs are sourced from `dpejoh/Adwaita-Colors` revision `4bc0052caac32d594b8aac49ce713d4f7a771615`. The original GPL-3.0 license and a source inventory are included in `assets/`.
