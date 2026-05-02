#!/usr/bin/env bash
# worklog-mid-remind.sh — PostToolBatch hook
# Fires once per session to remind Claude to write a mid entry.
# Uses a date-stamped flag file so the reminder only fires once.

set -euo pipefail

REPO_ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel 2>/dev/null)" || exit 0

read -r D_DATE D_MONTH < <(LC_ALL=C date +"%Y-%m-%d %Y-%m")
MONTH_FILE="$REPO_ROOT/docs/worklog/${D_MONTH}.md"
FLAG="/tmp/worklog-mid-done-${D_DATE}"
if [[ -f "$MONTH_FILE" ]] \
   && grep -qF "## ${D_DATE}" "$MONTH_FILE" \
   && [[ ! -f "$FLAG" ]]; then

    # Set the flag so this only fires once
    touch "$FLAG"

    cat <<EOF
{
  "continue": true,
  "suppressOutput": true,
  "hookSpecificOutput": {
    "hookEventName": "PostToolBatch",
    "additionalContext": "Mid-session checkpoint: if you have not yet written a mid entry in docs/worklog/${D_MONTH}.md under today's heading, do so now — one line summarising what has landed so far."
  }
}
EOF
else
    # No action needed — output minimal valid JSON
    echo '{"continue":true,"suppressOutput":true}'
fi
