#!/usr/bin/env bash
# NRL click actions.
#   action.sh copy <index>   copy that screenshot to the clipboard
#   action.sh open <index>   open it in the default image viewer
#   action.sh purge          clear the screenshot folder (trash or delete)
set -u
# shellcheck source=lib.sh
. "$(dirname "$(readlink -f "$0")")/lib.sh"

case "${1:-}" in
  copy | open)
    [[ "${2:-}" =~ ^[0-9]+$ ]] || exit 1
    f="$(nrl_nth "$2")"
    [ -n "$f" ] && [ -f "$f" ] || exit 1
    if [ "$1" = copy ]; then
      xclip -selection clipboard -t "$(file -b --mime-type "$f")" -i "$f"
    else
      xdg-open "$f" >/dev/null 2>&1 &
    fi
    ;;
  purge)
    if ! nrl_dir_is_safe; then
      echo "NRL: refusing to purge '$SCREENSHOT_DIR'; point SCREENSHOT_DIR at a screenshot-only folder." >&2
      exit 1
    fi
    nrl_list | cut -f2- | while IFS= read -r f; do
      if [ "$PURGE_MODE" = delete ]; then
        rm -f -- "$f"
      else
        gio trash -- "$f"
      fi
    done
    ;;
  *)
    echo "usage: $0 copy|open <index> | purge" >&2
    exit 1
    ;;
esac
