# Residuals — fix/optimization/outbox-p3s (punch-list L69, findings #16-#26)

Worker: tab58@optimization (task_3fd96d1f977c). coord@main owns the punch
list; this shard holds what this branch did not close. Findings file:
todos/review-2026-11-02-094119-feat-gain-coord-outbox.md. #15 stays as the
operator decided (keep the 7-day re-show); it is still `status: pending` in
that file, because the operator's "keep" was recorded on L69, not there.

## Undone items (2026-11-28)

- [ ] 1. [P3] (finding #20) Each pending coord: send with an alert kind
  writes its own alert, and orca-health.sh keys each one by its file name
  (`key = "outbox:%s:%s:%s" % (orepo, cls, n)` in orca-health.sh, read on
  this branch). Recommended fix: key resolver alerts by kind, target and UTC
  hour, as health keys its other repeating alerts. Needs an operator choice:
  one ack would then silence every send of that kind and target for the
  hour, and the key lives in orca-health.sh, outside this item's files.
- [ ] 2. [P3] (finding #23, compliance) Drained bodies stay on disk for 7
  days, as every other status does. Options: delete a file on ack, or keep
  `.drained` 24 h; and/or refuse a body that matches the repo's PHI scrub
  patterns. A compliance surface (autonomy §4 carve-out): the operator's call.
- [ ] 3. [P3] (finding #22, second option) The outbox key is slug(<repo>),
  not a repo identity. The limit is now stated in orca-send.sh (THE SLUG
  LIMIT) and orca-outbox.sh (STATED LIMITS). A repo identity (for example a
  common-dir hash in the header and the directory name) is a format change
  for the writer, the drain and health: an operator design choice.
- [ ] 4. [P3] (finding #25, second half) When the move of a refused coord:
  message to refused/ fails, refuse() still writes its send_refused alert
  (so the alert half does not hold), but the file stays in <repo>/ and the
  drain shows it as "pending: no live coord@main could take it". A fix needs
  a choice: delete it (its text is then gone) or mark it some other way.
- [ ] 5. [P3] (finding #26, one gap) The drain's crash hook (an uncaught
  error exits 3, the wrapper prints the ending and exits 5) has no case. No
  input reaches it from outside: every read path catches its own errors. A
  test needs a fault hook in the reader, which is new code to review.
