# Adwaita Icons — Noctalia user template

This template syncs the standard Adwaita folder SVGs with Noctalia's rendered accent color.

## What it changes

It creates a user-level icon theme named `Adwaita-Noctalia` containing only the standard folder SVGs listed in `manifests/folders/standard.txt`. All other icons inherit from the installed `Adwaita` and `hicolor` themes.

It does not recolor branded/custom folder icons, app icons, status icons, or mimetypes in this release.

## Prerequisites

- Installed Adwaita icon theme with `scalable/places/` SVG assets.
- Python 3.9+ and Bash.
- `gtk-update-icon-cache` recommended; `gsettings` is optional.

## Install as a Noctalia user template

Clone the repository to a stable path and add this to `~/.config/noctalia/config.toml` (adjust the clone path if necessary):

```toml
[theme.templates.user.adwaita_icons]
input_path = "~/.local/share/noctalia-user-templates/adwaita-icons/noctalia/colors"
output_path = "$XDG_CACHE_HOME/noctalia/adwaita-icons/colors-final"
post_hook = "bash \"$HOME/.local/share/noctalia-user-templates/adwaita-icons/noctalia/apply.sh\""
undo_hook = "bash \"$HOME/.local/share/noctalia-user-templates/adwaita-icons/noctalia/undo.sh\""
```

Enable the `adwaita_icons` user template in Noctalia Settings → Templates. Re-applying or changing the Noctalia theme reruns the hook.

If the output file is not written under `$XDG_CACHE_HOME`, use an absolute path under `~/.cache` in `output_path`. Noctalia must render the template before the post hook runs.

## Activation policy

The hook builds the overlay every time it receives a valid accent color. If `gsettings` is available and the current icon theme is `Adwaita`, it records that original value and changes it to `Adwaita-Noctalia`. It does not replace another icon theme. If your desktop does not use GSettings, select `Adwaita-Noctalia` manually.

## Undo

Disabling the user template invokes `undo.sh`. It restores the previous icon theme if this template changed it and removes the generated theme only when its ownership marker is present and the theme is no longer selected.

## Development

The implementation is split into a color mapper, a manifest-driven SVG recolorer, a theme builder, and an installer. `custom.txt` is reserved for a future release that adds branded folder SVGs without changing the processing pipeline.
