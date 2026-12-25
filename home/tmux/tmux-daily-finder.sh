#!/usr/bin/env bash
# tmux-daily-finder.sh — pick from the Daily Notes and open in its own tmux session.
#
# daily-note.sh handles sessions for both the picker and desktop shortcuts.
set -euo pipefail

NOTES_DIR="${PJ_NOTES_DIR:-$HOME/pj_notes/2_Areas/_Daily-Notes}"

command -v fzf >/dev/null || { echo "fzf not on PATH"; sleep 2; exit 1; }
[[ -d "$NOTES_DIR" ]] || { echo "missing $NOTES_DIR"; sleep 2; exit 1; }

# use bat for markdown rendering if available; otherwise use cat.
if command -v bat >/dev/null; then
  PREVIEW='bat --color=always --style=plain --language=markdown -- {}'
else
  PREVIEW='cat -- {}'
fi

# Daily-note filenames are YYYY-MM-DD.md
selection=$(
  cd "$NOTES_DIR" || exit 1
  shopt -s nullglob
  notes=( [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9].md )
  ((${#notes[@]})) || exit 0
  printf '%s\n' "${notes[@]}" | sort -r \
    | fzf --prompt 'daily-note > ' \
          --preview "$PREVIEW" \
          --preview-window 'right:60%:wrap'
) || exit 0
[ -z "$selection" ] && exit 0

exec "$(dirname -- "$0")/daily-note.sh" attach "${selection%.md}"
