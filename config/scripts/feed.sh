#!/usr/bin/env bash
# NRL feed: streams the newest screenshots to eww as JSON,
# re-emitting whenever the screenshot folder changes.
set -u
# shellcheck source=lib.sh
. "$(dirname "$(readlink -f "$0")")/lib.sh"

mkdir -p "$SCREENSHOT_DIR"

prune() {
  [ "$KEEP" -gt 0 ] || return 0
  nrl_dir_is_safe || return 0
  nrl_list | tail -n +"$((KEEP + 1))" | cut -f2- |
    while IFS= read -r f; do rm -f -- "$f"; done
}

emit() {
  nrl_list | head -n "$SHOW" | jq -R -s -c '
    split("\n")
    | map(select(length > 0) | split("\t"))
    | to_entries
    | map({
        idx:  .key,
        path: .value[1],
        name: (.value[1] | split("/") | last | sub("\\.[A-Za-z]+$"; "")),
        time: (.value[0] | tonumber | floor | strflocaltime("%H:%M"))
      })'
}

prune
emit
inotifywait -m -q -e close_write,moved_to,moved_from,delete "$SCREENSHOT_DIR" |
  while read -r _; do
    prune
    emit
  done
