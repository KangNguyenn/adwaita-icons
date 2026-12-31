# Adwaita-Noctalia Setup Guide

This folder contains the Noctalia user template that generates and installs the `Adwaita-Noctalia` icon theme overlay.

## Install

1. Clone the repository:

   ```sh
   git clone https://github.com/KangNguyenn/adwaita-icons.git \
     "${XDG_DATA_HOME:-$HOME/.local/share}/noctalia-user-templates/adwaita-icons"
   ```

2. Add this section to `~/.config/noctalia/config.toml`:

   ```toml
   [theme.templates.user.adwaita_icons]
   input_path = "$XDG_DATA_HOME/noctalia-user-templates/adwaita-icons/noctalia/colors.txt.template"
   output_path = "$XDG_CACHE_HOME/noctalia/adwaita-icons/colors-final"
   post_hook = "bash \"$(printenv XDG_DATA_HOME || printf %s \"$HOME/.local/share\")/noctalia-user-templates/adwaita-icons/noctalia/apply.sh\""
   hook_async = false
   ```

3. Save the file and reload Noctalia (or re-apply your wallpaper / color scheme).

Whenever Noctalia updates your wallpaper or color scheme, the theme is rebuilt at `~/.local/share/icons/Adwaita-Noctalia`.

## How colors are applied

- **Folders** (`places` and `inode-directory`): `primary_container` for the back tab and `primary` for the front surface (using `.dark.hex` so folders look consistent in both Dark and Light mode).
- **Other icons** (`apps`, `mimetypes`, `status`): tinted using `primary`.

## Uninstall

Remove the `[theme.templates.user.adwaita_icons]` block from `~/.config/noctalia/config.toml`, then run:

```sh
bash "${XDG_DATA_HOME:-$HOME/.local/share}/noctalia-user-templates/adwaita-icons/noctalia/undo.sh"
```

This restores your previous icon theme (if `Adwaita-Noctalia` is still active) and removes the generated folder.

## Manual build (optional)

You can also build the theme directly without Noctalia:

```sh
python3 noctalia/scripts/color.py '#384379' --front-color '#B5C4FF' --output /tmp/folder.json
python3 noctalia/scripts/color.py '#B5C4FF' --output /tmp/icons.json
bash noctalia/scripts/build-theme.sh \
  --source-theme /usr/share/icons/Adwaita \
  --mapping /tmp/folder.json \
  --icon-mapping /tmp/icons.json \
  --output /tmp/Adwaita-Noctalia
```

## Credits

Bundled app and file-type SVGs come from [dpejoh/Adwaita-Colors](https://github.com/dpejoh/Adwaita-Colors) (GPL-3.0). See [assets/README.md](assets/README.md).
