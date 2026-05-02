#!/usr/bin/env bash
# worklog-eod-remind.sh — Stop hook
# Reminds Claude to write an eod: entry before the session ends.
# Uses systemMessage (not hookSpecificOutput) per the Stop hook schema.

set -euo pipefail

REPO_ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel 2>/dev/null)" || {
    echo '{"error":"worklog-eod-remind.sh: not inside a git repository"}' >&2
    exit 1
}

read -r D_DATE D_MONTH < <(LC_ALL=C date +"%Y-%m-%d %Y-%m")
MONTH_FILE="$REPO_ROOT/docs/worklog/${D_MONTH}.md"

#Guard: worklog file must exist
if [[ ! -f "$MONTH_FILE" ]]; then
    echo "worklog-eod-remind.sh: WARNING — ${MONTH_FILE} not found; skipping eod reminder" >&2
    exit 0
fi

#Guard: today's heading must exist
if ! grep -qF "## ${D_DATE}" "$MONTH_FILE"; then
    echo "worklog-eod-remind.sh: WARNING — no heading for ${D_DATE} found; skipping eod reminder" >&2
    exit 0
fi

#Check if a start entry exists (warn if not)
HAS_START=true
# Look for any timestamped entry under today (rough check: "- HH:MM" pattern)
if ! sed -n "/^## ${D_DATE}/,/^## /p" "$MONTH_FILE" | grep -qE '^\- [0-9]{2}:[0-9]{2}'; then
    HAS_START=false
fi

if [[ "$HAS_START" == "false" ]]; then
    cat <<EOF
{
  "systemMessage": "Before ending this session: no start or mid entries were found for today in docs/worklog/${D_MONTH}.md — please append a combined summary entry with eod: tag covering what was done this session."
}
EOF
else
    cat <<EOF
{
  "systemMessage": "Before ending this session: check docs/worklog/${D_MONTH}.md for today and append an eod: entry summarising what shipped and what is next."
}
EOF
fi

#Clean up mid-reminder flag
rm -f "/tmp/worklog-mid-done-${D_DATE}" 2>/dev/null || true
