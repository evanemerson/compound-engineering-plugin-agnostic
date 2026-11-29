# Residuals — fix/optimization/health-p3-batch (punch-list L53)

tab70@optimization started L53 (WIP `687b214`); tab71@optimization finished
it on Evan's 2026-11-29 decisions.

## 2026-11-29 — what landed (1.63.7)

- review-2026-10-31-214500 #24 (THE CLOCK), #31 (OUTCOMES; a settled
  `unexpected` alerts as `failed:<dispatch>`), #32 (THE ALERT DIRECTORY),
  review-2026-10-31-230000 #7 (the PATH reason): fixed in `orca-health.sh`.
- 214500 #29: no longer true (measured in `687b214`'s body). No change.
- 214500 #21: DEAD ACKS. Each check removes only ack markers that can never
  match again: hour keys of a past hour, `stale:` keys of a dispatch read
  settled or read live with a newer heartbeat, and `send-failed:` /
  `outbox:…:<file>` markers whose alert file is gone (only when the alert
  directory was read). Alert files are never deleted.
- 214500 #23: DECIDED by Evan, not deferred. The stated limit stays in the
  header; no quiet-period mechanism. L82 LIFE (#135) covers a job that prints
  or commits.

## Stated limits (not filed as work)

- The alert directory still grows by one file per failed send (Evan:
  never delete an alert file). An operator who wants it smaller deletes acked
  files by hand; DEAD ACKS then drops their markers on the next check.
- The hour rule assumes the clock does not step forward an hour and back. If it
  does, an alert acked in that hour is asked once more. The stale floor rule
  assumes Orca's `lastHeartbeatAt` never moves back; a reset asks once more.
  Both fail toward an extra question, never a lost alert.

## 2026-11-29 — /cepa:review of PR #168 (todos/ findings file)

Applied: `unexpected` outranks a settled copy across pages; an outcome
outside OUTCOMES is not settled for DEAD ACKS; no stale floor prune while
THE CLOCK alerts; a FILED marker is re-checked against the alert file at
prune time; the acked/ parent gets the shape check; the list step takes its
output paths as arguments. The rank, outcome, clock and parent fixes each
have a HEALTH case and a mutant; the prune-time re-check replaced the
listing test (same two mutants), and the argument paths need none.

Left (P3, judgment, beyond the stated threat model):
- [ ] THE ALERT DIRECTORY TOCTOU: an alert file is lstat-checked, then
  opened by path. In a directory other users can write, a swap to a FIFO
  between the two blocks the read. Fix shape: `os.open(O_NOFOLLOW |
  O_NONBLOCK)` and `fstat`. Not taken here: a FIFO read with O_NONBLOCK
  returns EOF, so the S_ISREG check would have no case able to kill its
  mutant. Needs a FIFO-with-writer fixture first.
- [ ] The PATH reason still admits a 200-char `[A-Za-z0-9._/-]` prefix
  before an Orca CLI name (one spaceless token). Cosmetic; tighten to the
  basename if it ever matters.
