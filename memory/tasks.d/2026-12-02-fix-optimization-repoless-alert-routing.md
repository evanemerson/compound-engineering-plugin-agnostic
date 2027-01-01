# Residuals — fix/optimization/repoless-alert-routing (punch-list L119)

## 2026-12-02 — what was measured (read only)

All probes ran on this machine, read only, before any change. No file under
`~/.local/state/cepa` was written, acked or moved.

- Repo-less alert files: `cd ~/.local/state/cepa/orca-alerts; grep -l '^repo=unknown$' *.alert | wc -l`
  gave 15; `ls | grep -c '\.alert$'` gave 235.
- Their sender/target shapes: a loop over those 15 files printing
  `kind sender target type` (handles shortened). Under the L119 rule, 14 name
  a session (a `term_`/`orca_session_id:` sender, or a `term_`, `coord:` or
  `bot:` target) and 1 names none: `send_unproven`, sender `unknown`, target
  `msg_a3c163427775`, type `reply`.
- Shared markers: `ls acked/_shared | wc -l` gave 15; each named a live alert
  file (a loop testing `[ -f <file> ]`). They are kept (orca-health.sh THE
  SHARED ACK says why).
- Live instance: `~/.local/state/cepa/outbox/artist360/refused/20261201T200657Z-uwMUuDcm.md`
  exists (`ls ../outbox/artist360/refused/`). Not read, acked, moved or edited.
  After this change it counts only in artist360's coordinator.
- A worker terminal's env (`env | grep ^ORCA`, Orca 1.4.282): ORCA_WORKTREE_ID
  and ORCA_WORKSPACE_ID are both `<repo id>::<absolute worktree path>`.
- Bot chats (`/proc/<pid>/cwd` and the names in `/proc/<pid>/environ` of the
  live `claude` processes whose cwd is under `~/.orca/bots/`): cwd is
  `~/.orca/bots/<name>` (fleet, orca-lab-bot), ORCA_STRUCTURED_SESSION=1,
  ORCA_AGENT_SESSION_ID set, and no ORCA_WORKTREE_ID, ORCA_WORKSPACE_ID or
  ORCA_TERMINAL_HANDLE. So a bot chat's repo comes only from its home name
  `<repo>-bot`; fleet's home is `fleet`, so fleet has no repo (correct: it
  has no workspace).

## Residuals

- [ ] **Fleet does not run orca-health.sh (ask 2, the fleet part).** A
  repo-less alert that names no session is now shown to no one. The ask was to
  send it to the fleet bot. Evidence: `~/.orca/bots/fleet/SOUL.md` (source:
  orca-lab `bots/fleet/SOUL.md`) has no health step, and its "Never" list says
  "Ack another session's mail or cepa alert files". Its sweep reads only
  `~/.local/state/cepa/outbox/<repo>/*.md` (top level). So there is no sound
  way for orca-health.sh to reach fleet today. Owner: orca-lab (fleet's SOUL).
  Options for orca-lab: (a) fleet's sweep also counts alert files whose
  `repo=unknown` and whose sender is `unknown` and target is a `msg_`,
  `dispatch:` or `invalid` (read only, a briefing line, no ack); or (b) a
  fleet mode in orca-health.sh (cwd `~/.orca/bots/fleet`) that shows only
  those files, once fleet's SOUL allows an ack. Count today: 1 such file
  (probe above).
- [ ] **A repo-less alert whose named session has ended is never shown.** Up
  to 1.63.7 the one-hour fallback showed it to every coordinator. The asks
  ruled that out. Same owner and options as above: fleet's sweep is the place
  for orphans.
- [x] (closed 2026-12-31: cepa 1.68.0 removed the outbox and its prune)
  **A repo whose name is not its own slug (`foo.bar`)**: its coordinator
  acks a refused outbox file under `acked/foo.bar/`, and orca-send.sh's prune
  looks under `acked/foo-bar/`, so it raises one extra `outbox_pruned` alert
  after 7 days. A duplicate, never a loss (orca-send.sh, cepa_send_obox_acked).
- [ ] **The ack form names no Run**, so a session named only as `run:<its Run>`
  acks for itself alone (no shared marker). Only matters when the sender is
  also a live session that runs the health check.

- [x] (closed 2026-12-31: cepa 1.68.0 removed the outbox and its alerts)
  (L120) **An outbox alert for repo X reaches no one when X has no live
  coordinator in its main checkout or bot** (PR #169 review, adversarial and
  silent-failure, both reproduced in a temp HOME). Cases: `outbox_mismatch`
  (the live claimant sits in a lane, so by definition not in the main
  checkout); a pending message to a repo with no coordinator, or a typo'd
  one, whose 7-day `outbox_pruned` alert then goes to the same empty place.
  Up to 1.63.7 the sender's repo saw these. Ask 3 of L119 says "shown only
  to X's coordinator, whatever its sender's repo", so the PR keeps that
  rule. Options for coord@main: (a) also show `outbox_mismatch`,
  `outbox_unreadable` and `outbox_pruned` to the sender (repo/worktree, or
  the named session when repo-less); (b) keep X-only and accept the loss.
  The sender sees only the one `Orca send pending` line at send time.
- [ ] **PR #169 review P3s, deferred:** `cepa_send_origin`'s `git -C "$ws"`
  has no timeout and walks up to a parent repo when `$ws` is no longer a
  checkout (fix: `timeout`, and require `--show-toplevel` == `$ws`); the
  ack writes `_shared` before the worktree marker, so a failed second write
  still hides it from the other named session; the "N alert files ... not
  shown" note cannot tell "another session's" from "nobody's"; a failed
  `git rev-parse` in the sender reads as a repo-less send with no note.
- [x] **Punch list L100 note** (memory/tasks.d/2026-10-02-punch-list.md,
  "The one-hour wait before other tabs see it is kept"): false after L119.
  coord@main writes the punch list; append "Wait removed by L119 (1.63.8)"
  when L119 closes.

## Control mutants (for the record)

- New legs, one mutant each. Each is killed by a case that no other new
  mutant kills (probe: the kill sets in the two controls files, compared
  set by set). Broad mutants such as `alert-not-on-refuse` also kill these
  cases, as they did before.
  - check-orca-nudge-controls.sh: alert-origin-workspace-ignored,
    alert-origin-workspace-loose, alert-origin-workspace-first,
    alert-origin-bot-ignored, alert-origin-bot-any-home,
    health-repoless-shown-to-all, health-repoless-run-unnamed,
    health-repoless-sender-unnamed, health-repoless-coord-unnamed,
    health-repoless-bot-unnamed, health-repoless-coord-any-checkout,
    health-outbox-alert-any-repo, health-outbox-alert-lane,
    health-outbox-alert-norepo-shown, health-ack-shares-unnamed,
    health-ack-named-target-only, health-ack-coord-unnamed.
  - check-orca-outbox-controls.sh: outbox-alert-any-checkout,
    outbox-alert-lane, outbox-alert-pending-counted,
    outbox-invalid-repoless-any, prune-receiver-ack-pending,
    prune-receiver-ack-ignored.
  - Review fix: health-outbox-alert-invalid-lost (an alert about
    `coord:_invalid` keeps the sender rules). Its two cases: "…shown to
    its sender's repo" is killed by no other new leg; the repo-less one
    is also killed by health-repoless-sender-unnamed. The review fix
    changed the exact sets of health-repoless-sender-unnamed,
    health-unbound-null-absent-key, health-old-page-cap,
    health-runshow-short, health-wlist-short and health-wshow-short
    (probe: `bash scripts/check-orca-nudge-controls.sh`, MISS lines).
- Removed with the rules they tested (the label, the one-hour wait):
  health-repoless-all-labeled, -no-wait, -wait-forever, -ack-local,
  -future-hidden, -target-unnamed, -outbox-unlabeled.
- Exact kill sets that changed: nudge alert-not-on-refuse,
  health-acks-shared, health-ack-missing-file-ok,
  health-norepo-alert-silent, health-bot-not-main,
  health-repoless-shared-ignored, health-unbound-null-absent-key,
  health-ack-own-marker-dropped, health-repoless-outbox-shared-ignored,
  health-old-page-cap, health-want-gate-dropped, health-runshow-short,
  health-runcur-short, health-wlist-short, health-wshow-short,
  health-bot-target-unknown; outbox prune-at-70-days,
  prune-pending-silent, prune-ack-ignored, prune-ack-any-worktree,
  reason-ambiguous-gone, reason-mismatch-gone, reason-unreadable-gone,
  key-oldest, class-key-lost, worktree-scope-off.
- health-repoless-ack-first-line and health-repoless-ack-quoted survived
  once: their cases acked as a session the file does not name, so the new
  "named only" gate kept the ack local with or without the mutant. The
  cases now name this session as the sender, and both mutants are killed.
