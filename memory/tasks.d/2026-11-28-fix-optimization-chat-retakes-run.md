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
