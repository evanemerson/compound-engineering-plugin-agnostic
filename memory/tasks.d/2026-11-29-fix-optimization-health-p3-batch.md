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

- [ ] The alert directory still grows by one file per failed send (Evan:
  never delete an alert file). An operator who wants it smaller deletes acked
  files by hand; DEAD ACKS then drops their markers on the next check.
- [ ] The hour rule assumes the clock does not run back across an hour. If it
  does, an alert acked in that hour is asked once more. The stale floor rule
  assumes Orca's `lastHeartbeatAt` never moves back; a reset asks once more.
  Both fail toward an extra question, never a lost alert.
