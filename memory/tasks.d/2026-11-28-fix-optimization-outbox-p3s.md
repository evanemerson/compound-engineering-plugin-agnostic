# Residuals — fix/optimization/outbox-p3s (punch-list L69, findings #16-#26)

Worker: tab58@optimization (task_3fd96d1f977c). coord@main owns the punch
list; this shard holds what this branch did not close. Findings file:
todos/review-2026-11-02-094119-feat-gain-coord-outbox.md. #15 stays as the
operator decided (keep the 7-day re-show); it is still `status: pending` in
that file, because the operator's "keep" was recorded on L69, not there.

Closed 2026-12-31: all 12 items are about the `coord:<repo>` resolver, the
outbox or its drain, which cepa 1.68.0 removed (tools-bot item 997,
memory/tasks.d/2026-12-31-refactor-formulation-remove-coord-path.md). None was
fixed; the code they name is gone.

## Undone items (2026-11-28)

- [x] 1. [P3] (finding #20) Each pending coord: send with an alert kind
  writes its own alert, and orca-health.sh keys each one by its file name
  (`key = "outbox:%s:%s:%s" % (orepo, cls, n)` in orca-health.sh, read on
  this branch). Recommended fix: key resolver alerts by kind, target and UTC
  hour, as health keys its other repeating alerts. Needs an operator choice:
  one ack would then silence every send of that kind and target for the
  hour, and the key lives in orca-health.sh, outside this item's files.
- [x] 2. [P3] (finding #23, compliance) Drained bodies stay on disk for 7
  days, as every other status does. Options: delete a file on ack, or keep
  `.drained` 24 h; and/or refuse a body that matches the repo's PHI scrub
  patterns. A compliance surface (autonomy §4 carve-out): the operator's call.
- [x] 3. [P3] (finding #22, second option) The outbox key is slug(<repo>),
  not a repo identity. The limit is now stated in orca-send.sh (THE SLUG
  LIMIT) and orca-outbox.sh (STATED LIMITS). A repo identity (for example a
  common-dir hash in the header and the directory name) is a format change
  for the writer, the drain and health: an operator design choice.
- [x] 4. [P3] (finding #25, second half) When the move of a refused coord:
  message to refused/ fails, refuse() still writes its send_refused alert
  (so the alert half does not hold), but the file stays in <repo>/ and the
  drain shows it as "pending: no live coord@main could take it". A fix needs
  a choice: delete it (its text is then gone) or mark it some other way.
- [x] 5. [P3] (finding #26, one gap) The drain's crash hook (an uncaught
  error exits 3, the wrapper prints the ending and exits 5) has no case. No
  input reaches it from outside: every read path catches its own errors. A
  test needs a fault hook in the reader, which is new code to review.

## Undone items from the PR #156 review (2026-11-28)

Findings file: todos/review-2026-11-28-074504-fix-optimization-outbox-p3s.md.

- [x] 6. [P3] (finding 8) The drain cap counts decoded body bytes, not
  printed bytes: short lines, `[line removed …]` replacements and U+FFFD
  for invalid UTF-8 can print up to about 3x the 64 KiB; the `skipped`
  lines have no cap. Choose the budget unit (printed bytes) and cap the
  skipped lines at 10 plus a count.
- [x] 7. [P3] (finding 9) `orca-send.sh` prune: a failed `find` prints
  `could not prune old .new files` with no reason. Print its first stderr
  line through the alert's `tr -c ' -~' '?'` filter, or accept as is.
- [x] 8. [P3] (finding 11) `orca-outbox.sh` `live_handles` has no
  hasLivePty guard: a dropped key labels live handles "not live now"
  (shows more, never less). Mirror the sender's own-row guard with the
  drain's own handle.
- [x] 9. [P3] (finding 12) CEPA_ORCA_RESOLVE_DEADLINE: no case for a bad
  value (`0`, `abc`, `91` fall back to 90 with no word) and the 90 default
  is unpinned (needs a 90 s wait or a test hook).
- [x] 10. [P3] (finding 13) Coverage gaps the PR #156 test review named:
  the prune's `-type f`, depth bounds and a 30-minute file; the guard's
  `claimed` leg (keyless own row, no Run claiming the repo); a chained
  `send` then `health` for both new reasons; a multibyte cap body and the
  exact 64 KiB boundary; show, ack the 10, show the rest.
- [x] 11. [P3] (finding 2) The text-lost line is asserted at two of the
  outbox write's refusals (relative root, symlinked root); the mkdir,
  mktemp and write failures have no case.
- [x] 12. [P3] (finding 14) The cap orders by the name's stamp, which the
  sender chooses: a same-user flood with early stamps and ~60 KB bodies
  delays real messages a turn per file. Order by mtime, or list the queued
  names; an operator choice.
