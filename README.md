# Worklog Hook Setup

Automated session journaling via two Claude Code hooks, one that creates today's
heading at session start and injects a mandatory reminder to write a start entry,
and one that injects an end-of-session reminder to write an `eod:` entry.

A third optional hook (`PostToolBatch`) handles the mid-session reminder so the
three-entry cadence (start → mid → eod) is fully enforced by hooks, not just rules.

---
## How it works

```
SessionStart
  └─ worklog-touch.sh
       ├─ validates git repo context (fails loud on error)
       ├─ captures date atomically (single call, LC_ALL=C, no race)
       ├─ creates docs/worklog/YYYY-MM.md if missing
       ├─ appends today's heading (## YYYY-MM-DD (Ddd)) if missing
       ├─ checks yesterday for missing eod: entry (backfill nudge)
       └─ injects additionalContext → Claude reads the file and writes a start entry

PostToolBatch (optional — fires once per session)
  └─ worklog-mid-remind.sh
       ├─ checks one-shot flag to avoid repeat reminders
       └─ if today's heading exists and no mid entry yet → injects additionalContext

Stop
  └─ worklog-eod-remind.sh
       ├─ validates worklog file exists (warns if missing)
       └─ if today's heading exists → injects systemMessage → Claude writes an eod: entry
```

Claude writes all entries manually (the hooks only create structure and inject
reminders). Three entries are expected every session: `start`, `mid`, `eod`.

---
## File structure

```
.claude/
  hooks/
    worklog-touch.sh ← SessionStart hook
    worklog-mid-remind.sh ← PostToolBatch hook (optional)
    worklog-eod-remind.sh ← Stop hook
  rules/
    worklog.md ← behavioural rules loaded into every session
  settings.json ( or settings.local.json for project scope) ← hook registrations

docs/
  worklog/
    YYYY-MM.md ← one file per calendar month
```

---

## Step 1: Create the hook scripts

All scripts live in `.claude/hooks/` relative to the repo root.

1. `worklog-touch.sh`
2. `worklog-mid-remind.sh`
3. `worklog-eod-remind.sh`

Then make all scripts executable so give permissions by running following from project root directory.

```bash
chmod +x .claude/hooks/worklog-touch.sh
chmod +x .claude/hooks/worklog-mid-remind.sh
chmod +x .claude/hooks/worklog-eod-remind.sh
```

---
## Step 2: Register the hooks in settings.local.json


```json
{
  "hooks": {
    "SessionStart": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": ".claude/hooks/worklog-touch.sh" // if you run into error with loading with realtive path change this to absolute path
          }
        ]
      }
    ],
    "PostToolBatch": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": ".claude/hooks/worklog-mid-remind.sh" // if you run into error with loading with realtive path change this to absolute path
          }
        ]
      }
    ],
    "Stop": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": ".claude/hooks/worklog-eod-remind.sh" // if you run into error with loading with realtive path change this to absolute path
          }
        ]
      }
    ]
  }
}
```

If you don't want the mid-session reminder, simply omit the `PostToolBatch` block.

---

## Step 3: Add the worklog rule file

Later setting up worklog rule so that claude knows what to enforce. Its in `.claude/rules/worklog.md`, and this rule gets loaded into every session as a memory file. It tells Claude the format, tags, append-only rule, and the three-entry cadence. The rule file is automatically picked up by Claude Code.

---

## Step 4: Create the worklog directory

```bash
mkdir -p docs/worklog
```

The first run of `worklog-touch.sh` will create the month file automatically. You can
also bootstrap it manually:

```bash
printf "# Worklog — %s\n\n" "$(date +"%B %Y")" > "docs/worklog/$(date +"%Y-%m").md"
```

---

## Entry format
```
docs/worklog/YYYY-MM.md

## YYYY-MM-DD (Ddd)

- HH:MM  feat: <what was built or changed>
- HH:MM  fix: <what was repaired>
- HH:MM  block: <what is stuck and why>
- HH:MM  meet: <decision made or discussed>
- HH:MM  eod: <end-of-day summary — one sentence>
```

### Tags

| Tag      | Use for                                          |
|----------|--------------------------------------------------|
| `feat:`  | New feature, page, or component shipped |
| `fix:`   | Bug squashed, broken thing repaired |
| `block:` | Anything that stopped progress; include the reason |
| `meet:`  | Decision reached, idea agreed on, direction changed |
| `eod:`   | End-of-day wrap-up — what landed, what's next |
---

## Step 5: Verification
After setup, start a new Claude Code session in this repo.
Follwoing should be populated:

1. No hook error in the session output (`suppressOutput: true` hides the success
   message, but errors still surface on stderr).
2. Claude reads `docs/worklog/YYYY-MM.md` before its first response.
3. Claude appends a timestamped `feat:` or `meet:` start entry.
4. After the first batch of tool use, Claude appends a mid entry (if PostToolBatch hook is enabled).
5. At session end, Claude appends an `eod:` entry before stopping.
---