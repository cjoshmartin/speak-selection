#!/bin/bash
# Install Speak Selection, or update it after changing something in this folder.
#
#   ./install.sh               install or update
#   ./install.sh --check       list installed files that differ from this folder; changes nothing
#   ./install.sh --files-only  copy the files, but leave services, shortcuts and the bar alone
set -euo pipefail
case "${1:-}" in
  "") MODE=install ;; --check) MODE=check ;; --files-only) MODE=files ;;
  *) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac

PLUGIN="josh.speak-selection"
VOICE="en_US-lessac-medium"
cd "$(dirname "$(readlink -f "$0")")"
CONFIG="$HOME/.config"
changed=0

# Copy one file into place, only if it differs. With --check, just say so.
put() { # source destination mode
  cmp -s "$1" "$2" && return 0
  changed=1
  if [[ $MODE == check ]]; then echo "differs: ${2/#$HOME/\~}"; return 0; fi
  install -D -m "$3" "$1" "$2"
  echo "installed: ${2/#$HOME/\~}"
}

need() { command -v "$1" >/dev/null || missing+=("$2"); }

put bin/speak-selection "$HOME/.local/bin/speak-selection" 755
for f in lib/*.py; do put "$f" "$HOME/.local/lib/speak-selection/${f##*/}" 644; done
for f in plugin/*; do put "$f" "$CONFIG/omarchy/plugins/$PLUGIN/${f##*/}" 644; done
for f in systemd/*; do put "$f" "$CONFIG/systemd/user/${f##*/}" 644; done
put hypr/speak-selection.lua "$CONFIG/hypr/speak-selection.lua" 644

[[ $MODE == check ]] && { ((changed)) || echo "Everything installed matches this folder."; exit 0; }
[[ $MODE == files ]] && exit 0

missing=()
need wl-copy wl-clipboard; need jq jq; need perl perl; need pw-cat pipewire-audio
need notify-send libnotify; need uv uv
if ((${#missing[@]})); then
  echo "Install these first, then run this again: omarchy pkg add ${missing[*]}" >&2
  exit 1
fi
[[ -x $HOME/.local/bin/piper ]] || uv tool install piper-tts
[[ -s $HOME/.local/share/piper-voices/$VOICE.onnx ]] || "$HOME/.local/bin/speak-selection" download "$VOICE"

systemctl --user daemon-reload
systemctl --user enable --now speak-selection-voice.socket
((changed)) && systemctl --user try-restart speak-selection-voice.service

line='require("hypr.speak-selection")'
if ! grep -qxF "$line" "$CONFIG/hypr/hyprland.lua"; then
  cp "$CONFIG/hypr/hyprland.lua" "$CONFIG/hypr/hyprland.lua.bak.$(date +%s)"
  printf '\n-- Speak Selection shortcuts (Alt+Escape, Alt+Shift+Escape)\n%s\n' "$line" >> "$CONFIG/hypr/hyprland.lua"
fi
omarchy bar put "$PLUGIN" --section right
((changed)) && omarchy restart shell
echo "Speak Selection is installed."
