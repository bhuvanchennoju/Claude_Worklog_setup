#!/usr/bin/env bash
# worklog-touch.sh — SessionStart hook
# Creates the current month's worklog file and today's heading if missing.
# Idempotent: safe to run multiple times per day.

set -euo pipefail

#Resolve repo root (fail loud — never fall back to ".")
REPO_ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel 2>/dev/null)" || {
    echo '{"error":"worklog-touch.sh: not inside a git repository"}' >&2
    exit 1
}

#Capture date atomically (single call — no midnight race)
# LC_ALL=C forces English day/month names regardless of system locale.
# Format: "2025-07-04 Fri 2025-07 July 2025"
read -r D_DATE D_DAY D_MONTH D_MONTH_LONG D_YEAR \
    < <(LC_ALL=C date +"%Y-%m-%d %a %Y-%m %B %Y")

WORKLOG_DIR="$REPO_ROOT/docs/worklog"
MONTH_FILE="$WORKLOG_DIR/${D_MONTH}.md"
TODAY_HEADING="## ${D_DATE} (${D_DAY})"

mkdir -p "$WORKLOG_DIR"

# Create month file with a title if it doesn't exist
if [[ ! -f "$MONTH_FILE" ]]; then
    printf "# Worklog — %s %s\n\n" "$D_MONTH_LONG" "$D_YEAR" > "$MONTH_FILE"
fi

# Append today's heading if not already present
if ! grep -qF "$TODAY_HEADING" "$MONTH_FILE"; then
    printf "\n%s\n\n" "$TODAY_HEADING" >> "$MONTH_FILE"
fi

#Clean up stale mid-reminder flag from previous sessions
rm -f "/tmp/worklog-mid-done-${D_DATE}" 2>/dev/null || true

#Missed eod recovery: check yesterday
# If yesterday's heading exists but has no eod: entry, nudge Claude to backfill.
# date -d (GNU) and date -v (BSD/macOS) — try both, skip if neither works.
YESTERDAY="$(LC_ALL=C date -d 'yesterday' +"%Y-%m-%d" 2>/dev/null \
          || LC_ALL=C date -v-1d +"%Y-%m-%d" 2>/dev/null || echo "")"
YESTERDAY_MONTH="$(echo "$YESTERDAY" | cut -c1-7)"
YESTERDAY_FILE="$WORKLOG_DIR/${YESTERDAY_MONTH}.md"

MISSED_EOD=""
if [[ -n "$YESTERDAY" && -f "$YESTERDAY_FILE" ]] \
   && grep -qF "## ${YESTERDAY}" "$YESTERDAY_FILE" \
   && ! sed -n "/^## ${YESTERDAY}/,/^## /p" "$YESTERDAY_FILE" \
      | grep -qE 'eod:'; then
    MISSED_EOD=" Also: yesterday (${YESTERDAY}) has no eod: entry — please backfill one if you can recall what shipped."
fi

cat <<EOF
{
  "continue": true,
  "suppressOutput": true,
  "hookSpecificOutput": {
    "hookEventName": "SessionStart",
    "additionalContext": "Worklog is at docs/worklog/${D_MONTH}.md — today heading already exists. REQUIRED before your first response: read today heading in that file, then append a timestamped start entry (feat: or meet: tag describing what you are picking up). Three entries are expected per session: start (now), mid (after first chunk lands), eod: (before session ends).${MISSED_EOD}"
  }
}
EOF
