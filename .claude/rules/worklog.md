# Worklog Rule

## Purpose

One canonical place to record what happened each day — timestamps, decisions, blockers,
and progress — so future sessions have a human-readable audit trail without replaying
conversation history.

## File layout

```
docs/worklog/
  YYYY-MM.md    ← one file per calendar month
```

Each month file uses this structure:

```markdown
## YYYY-MM-DD (Ddd)

- HH:MM  feat: <what was built or changed>
- HH:MM  fix: <what was repaired>
- HH:MM  block: <what is stuck and why>
- HH:MM  meet: <decision made or discussed>
- HH:MM  eod: <end-of-day summary — one sentence>
```

## Prefix tags

| Tag | Use for |
|-----|---------|
| `feat:` | New feature, page, or component shipped |
| `fix:` | Bug squashed, broken thing repaired |
| `block:` | Anything that stopped progress; include the reason |
| `meet:` | Decision reached, idea agreed on, direction changed |
| `eod:` | End-of-day wrap-up — what landed, what's next |

## Append-only

- **Never edit a prior day's entries.** Past entries are a historical record.
- Append new bullets under today's heading only.
- If a heading for today does not exist, add it; the hook does this automatically.

## What goes in

- Completed tasks (with enough context to be useful in 3 months)
- Blockers and their resolution (or current status if unresolved)
- Architectural or scope decisions and the reasoning behind them
- EOD summary before ending each session

## What stays out

- Raw code snippets — those live in commits and files
- Meeting notes longer than one line — link to a doc instead
- Speculative or cancelled work unless it reveals a constraint worth remembering

## Claude's role

1. **At session start** — read today's heading (if present) before starting non-trivial work.
   A fresh entry is often a stronger signal of intent than a settled spec.
2. **After meaningful chunks** — append a timestamped bullet describing what landed.
   Use the local machine time (`date +"%H:%M"`).
3. **At end of session** — append an `eod:` bullet summarising what shipped and what is next.
4. **Never edit prior days.** If a past entry is wrong, add a correction bullet today.

## Cadence

Three touchpoints per working session are expected:

| Point | Tag | When |
|-------|-----|------|
| Start | `feat:` or `meet:` | First thing — what you're picking up |
| Mid | any | After the first meaningful chunk lands |
| End | `eod:` | Before closing the session |
