# Residuals — fix/optimization/chat-retakes-run (L114)

## 2026-11-28 — tab65@optimization, build

- [ ] P2 — live path not measured here. orca-lab re-measures after merge:
  note the bot's Run id, `bot new-chat`, then run rule 2's re-bind block in
  the new chat with that Run as `run:`. Expected `ORCA rebind: ok — took
  <run> back: …`, exit 0, and `orchestration run-current --json --full`
  then reports the Run. — `plugins/cepa/scripts/orca-rebind.sh` (THE
  RESTARTED CHAT)
- [ ] P3 — a `structworker_` holder still asks from a restarted chat. THE
  STRUCTURED HOLDER says a structured session's `run-create` can record
  one, so a bot whose Run shows such a holder still gets the old ask after
  a restart. Not taken because that holder may be a live structured
  session. Needs orca-lab to measure whether a restart leaves the
  `structworker_` holder in place. — `orca-rebind.sh` THE RESTARTED CHAT
- [ ] P3 — no recheck between run-show and run-use on the chat path, and a
  chat cannot tell a Run another live chat holds from one a restart left
  (both read null). Stated in the header's STATED LIMITS; the `run:` line is
  the ownership claim. — `orca-rebind.sh` STATED LIMITS

## 2026-11-28 — tab65@optimization, /cepa:review (todos/review-2026-11-28-225422-fix-optimization-chat-retakes-run.md)

- [ ] P3 — the chat take-back's messages print `run-use ran (exit 1)` for a
  timeout too: `cepa_rb_orca` returns 1 for every failure (finding 11). Same
  shape as #113 finding 16 on the terminal path
  (`2026-11-01-fix-roles-run-rebind-on-restart.md`); fix both together.
  — `plugins/cepa/scripts/orca-rebind.sh` THE RESTARTED CHAT
- Finding 12 (no confirm and no recheck on the chat path) is the second P3
  above; not re-filed.
