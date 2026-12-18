# Speak Selection

Reads highlighted text aloud on Omarchy, like Speak Selection on a Mac. The voice runs on this computer, so the text is never sent anywhere.

| Press | Does |
|---|---|
| Alt + Escape | Reads what's highlighted. Press again to stop. |
| Alt + Shift + Escape | Reads what's highlighted, or selects everything in the window and reads that |

The bar menu has play and stop, the speed, and a choice of voices:

<img src="screenshots/menu.png" width="330" alt="The Speak Selection menu, with a Read highlighted text button, a speed slider and a list of seven voices">

## Install or update

```bash
./install.sh
```

To see which installed files differ from this folder, without changing anything:

```bash
./install.sh --check
```

Make changes here, then run the installer. It only copies files that changed.

## What's in here

| Path | What it is | Installed to |
|---|---|---|
| `bin/speak-selection` | The command that finds the highlighted text and reads it | `~/.local/bin` |
| `lib/` | Keeps the voice loaded, so reading starts quickly | `~/.local/lib/speak-selection` |
| `plugin/` | The bar menu | `~/.config/omarchy/plugins/josh.speak-selection` |
| `systemd/` | Starts the voice helper the first time it's needed | `~/.config/systemd/user` |
| `hypr/speak-selection.lua` | The keyboard shortcuts | `~/.config/hypr` |

The speed and voice you chose are in `~/.config/speak-selection/settings.json`. Voices (about 63 MB each) are in `~/.local/share/piper-voices`. Neither is kept here.

## Good to know

- **Finding the highlight:** the script copies it, then puts your clipboard back. It uses a temporary marker rather than emptying the clipboard, because Omarchy restores the last copy whenever the clipboard goes empty.
- **Passwords:** if a password manager has put a password on the clipboard, the script leaves the clipboard alone.
- **Holding S or A:** on the T480s, the Keyboard Layers app sends these same shortcuts when S or A is held. That setup isn't part of this project.

## Licence

MIT, see [`LICENSE`](LICENSE). Piper and the voices aren't included here and have their own licences: Piper is GPL-3.0-or-later, and each voice's licence is in its model card.

Speech is by [Piper](https://pypi.org/project/piper-tts/), with voices from [rhasspy/piper-voices](https://huggingface.co/rhasspy/piper-voices).
