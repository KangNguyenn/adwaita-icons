# Adwaita-Noctalia

Dynamic Adwaita icon theme that follows your [Noctalia](https://github.com/noctalia-dev/noctalia-shell) Material 3 palette.

Instead of shipping fixed color variants, it builds a lightweight `Adwaita-Noctalia` overlay whenever your theme changes:

- **Folders** use `primary_container` (back tab) and `primary` (front surface), locked to dark-mode tones so contrast stays consistent in both Dark and Light mode.
- **Apps, file types, and status icons** follow your `primary` accent color.
- **Everything else** falls back cleanly to Adwaita — your system icon theme is never modified.

## Requirements

- Linux with the **Adwaita** icon theme installed
- Bash and Python 3.9+

## Install

Quick install:

```sh
curl -fsSL https://raw.githubusercontent.com/KangNguyenn/adwaita-icons/main/install.sh | bash
```

Then reload Noctalia (or re-apply your wallpaper / color scheme) to generate and activate the `Adwaita-Noctalia` icon theme automatically.

<details>
<summary>Manual install</summary>

1. Clone the repository into your Noctalia user templates folder:

   ```sh
   git clone https://github.com/KangNguyenn/adwaita-icons.git \
     "${XDG_DATA_HOME:-$HOME/.local/share}/noctalia-user-templates/adwaita-icons"
   ```

2. Add the template block from [noctalia/user-template.toml.example](noctalia/user-template.toml.example) to `~/.config/noctalia/config.toml`:

   ```toml
   [theme.templates.user.adwaita_icons]
   input_path = "$XDG_DATA_HOME/noctalia-user-templates/adwaita-icons/noctalia/colors.txt.template"
   output_path = "$XDG_CACHE_HOME/noctalia/adwaita-icons/colors-final"
   post_hook = "bash \"$(printenv XDG_DATA_HOME || printf %s \"$HOME/.local/share\")/noctalia-user-templates/adwaita-icons/noctalia/apply.sh\""
   hook_async = false
   ```

3. Save the file and reload Noctalia (or re-apply your wallpaper / color scheme).

</details>

## Uninstall

```sh
curl -fsSL https://raw.githubusercontent.com/KangNguyenn/adwaita-icons/main/install.sh | bash -s -- --uninstall
```

Or if you cloned the repository locally, run `./install.sh --uninstall`.

See [noctalia/README.md](noctalia/README.md) for manual builds and extra options.

## Credits & License

Bundled app and file-type icons are adapted from [dpejoh/Adwaita-Colors](https://github.com/dpejoh/Adwaita-Colors). See [noctalia/assets/README.md](noctalia/assets/README.md) for attribution.

Licensed under **GPL-3.0**. See [LICENSE](LICENSE).
