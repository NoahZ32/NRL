#!/usr/bin/env bash
# NRL uninstaller. Removes NRL's config and launcher.
# Leaves eww, system packages and your screenshots in place.
set -euo pipefail

NRL_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nrl"
BIN_DIR="$HOME/.local/bin"
EWW="$(command -v eww || echo "$BIN_DIR/eww")"

[ -x "$EWW" ] && "$EWW" -c "$NRL_DIR" kill >/dev/null 2>&1 || true
rm -f "$BIN_DIR/nrl"

if [ -d "$NRL_DIR" ]; then
  read -r -p "Remove $NRL_DIR (including nrl.conf and theme edits)? [y/N] " ans
  case "$ans" in
    [yY]*) rm -rf "$NRL_DIR"; echo "Removed $NRL_DIR" ;;
    *) echo "Kept $NRL_DIR" ;;
  esac
fi

cat <<EOF
NRL removed. Not touched:
  - eww ($EWW); remove with: rm $BIN_DIR/eww
  - your screenshots
  - any keybind or autostart lines you added; remove those by hand
EOF
