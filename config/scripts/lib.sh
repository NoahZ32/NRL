#!/usr/bin/env bash
# shellcheck disable=SC2034  # variables are used by scripts that source this file
# NRL shared helpers: loads the config and lists screenshots.
# Sourced by feed.sh, action.sh and the nrl launcher.

NRL_DIR="${NRL_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/nrl}"

# Defaults, overridden by nrl.conf
SCREENSHOT_DIR="$HOME/Pictures/NRL"
SHOW=5
KEEP=0
PURGE_MODE="trash"
MONITOR="0"

# shellcheck source=/dev/null
[ -f "$NRL_DIR/nrl.conf" ] && . "$NRL_DIR/nrl.conf"

SCREENSHOT_DIR="${SCREENSHOT_DIR%/}"
[[ "$SHOW" =~ ^[0-9]+$ ]] || SHOW=5
[[ "$KEEP" =~ ^[0-9]+$ ]] || KEEP=0

# Refuse destructive actions on folders that clearly aren't screenshot-only.
nrl_dir_is_safe() {
  case "$SCREENSHOT_DIR" in
    "" | "/" | "$HOME" | "$HOME/Pictures" | "$HOME/Desktop" | "$HOME/Downloads" | "$HOME/Documents")
      return 1 ;;
  esac
  return 0
}

# Newest first, one per line: <mtime>\t<path>
nrl_list() {
  find "$SCREENSHOT_DIR/" -maxdepth 1 -type f \
    \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \) \
    -printf '%T@\t%p\n' 2>/dev/null | sort -rn
}

# Path of the Nth newest screenshot (0 = newest)
nrl_nth() {
  nrl_list | sed -n "$(( $1 + 1 ))p" | cut -f2-
}
