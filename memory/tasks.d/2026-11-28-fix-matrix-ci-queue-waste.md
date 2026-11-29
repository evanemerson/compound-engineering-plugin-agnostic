# Residuals — fix/matrix/ci-queue-waste (PR #162, punch-list L115)

## Measured before (2026-11-28, origin/main a75a941..d08b92f)

Probe: `gh run list --workflow <wf>.yml --status completed` (10 latest
pull_request + 5 latest push runs), then `gh run view <id> --json
jobs,createdAt`; queue wait = job `startedAt` - run `createdAt`. Script:
the PR #162 body gives the command.

- residual-integrity: 65 jobs every run; 345-376 job-minutes a run; first
  job waited 0-75 min, last job 28-118 min; created-to-done 36-133 min.
- anchor-counts (1 job), model-pins (3 jobs), writeback-gap (1 job): each
  job under 9 min, but waited 0-60 min behind residual-integrity's jobs.
- Per-job hosted times (run 46210946528): nudge shards 293-488 s (540
  mutants, 17 a shard); lane shards 181-302 s (153 mutants); stack-gate 1155
  s; orca-outbox 1134 s; the other non-shard jobs 54-287 s.

## What changed, and every check kept

No check was dropped. Every step name of the old file is still a step of
the new file, with the same `run:` line, except the shard lines (lane
`--shard I/24` became `--shard I/3`, nudge `--shard I/32` became `--shard I/6`). Job (check) names that changed:

- Jobs merged into `check`: orca-detection, orca-nudge (the check only),
  orca-lane (the check only), stack-gate, lane-stack, orca-cli-path,
  orca-attention.
- orca-lane-4 to orca-lane-24 are gone (lane controls now 3 shards).
- orca-nudge-7 to orca-nudge-32 are gone (nudge controls now 6 shards).
- New: `residual-integrity-main / tested-tree` and, on an untested tree,
  `residual-integrity-main / full / <job>` on pushes to main.

## Residuals

- [x] P1 — fold the nudge controls from 32 jobs to 4. Was blocked on #161
  (it edited scripts/check-orca-nudge-controls.sh); #161 merged 2026-11-29
  03:10 UTC, so PR #162 merged main and did it: anchors from the workflow's
  own N (as in check-orca-lane-controls.sh). 4 shards measured 2,198-2,765 s
  hosted (run 46223505116; about 18.7 s a mutant, 92% of a 50-min bound), so
  6 jobs of `--shard I/6`, step bound 60, job bound 70: about 200 + 91 x 18.7
  = 1,900 s, 32 min a shard (547 mutants after #161).
- [x] P2 (punch-list L116) — DONE on fix/matrix/memory-only-main-push: a memory-only push
  to main now runs the `light` job (residual-integrity-main.yml). Was: it ran the full
  matrix (12 of the last 25 main commits were direct docs(residuals) pushes).
  No heavy job reads `memory/` or `todos/` (probe: grep
  `memory/|tasks.d|todos/|glob|os.walk` in each `scripts/check-*.sh`; only the
  `check` job's residual-integrity, findings-file and fenced-block checks
  hit). A light mode would run only those on such a push. Not built: it needs
  a second copy of those step lines in residual-integrity-main.yml, or a
  job-level `if:` that the shard controls forbid. Decision for coord@main.
- [ ] P3 — orca-outbox controls took 1,099 s of their 25-min step bound in
  run 46210946528 (73%), up from 12.5 min with PR #156. Next growth needs a
  shard or a bound decision.
- [ ] P3 — stack-gate controls run 3 at a time "to keep timing slack" but
  the check is sleep-bound (local: 27 s wall, 6 s CPU). 6 workers would cut
  about 9 of its 19 minutes. Needs a flake check before changing.
- [ ] P3 — the gate's `select(.expired | not)` filter is not covered by the
  stub test (the stub ignores `--jq`); an expired artifact still needs a
  green run to be accepted, so the failure mode is only a wasted lookup.

## 2026-11-28 — deferred review findings (todos/review-2026-11-28-210353-fix-matrix-ci-queue-waste.md)

- [x] P2 — `.github/workflows/residual-integrity.yml` orca-lane-1/2 — lane
  shard bound headroom: about 32 min mean, about 43 min at the slowest old
  per-mutant rate, under a 50-minute step bound. Decide from the hosted lane
  times: 3 shards or a wider bound (finding 3). DONE in PR #162: 3 shards
  after the hosted 2-shard run measured 1,549 s and 2,366 s.
- [x] P3 — `.github/workflows/residual-integrity-main.yml` gate `case` —
  exact match on the run's `.path`; an `@ref` suffix would disable the skip
  (fails safe). The proof run's gate rerun settles it (finding 9). DONE:
  run 46218078591 attempt 2 matched and skipped; no change needed.
- [ ] P3 — `.github/workflows/residual-integrity-main.yml` gate — no
  per-call `gh` timeout; bounded by the 5-minute job and fails open
  (finding 10).
- [ ] P3 — `.github/workflows/residual-integrity.yml` `check` job — the
  critical path rises from about 19 to about 40 minutes; split stack-gate
  into its own job if that matters more than one slot (finding 11).

## Learnings (cepa:task Phase 5, inline)

- `if: always()` is still true after a cancel. In a multi-step job under
  `cancel-in-progress`, it keeps a cancelled run's job running every
  remaining step. Use `if: ${{ !cancelled() }}`. Proved on run 46222977967:
  the cancelled `check` job stopped with 18 steps skipped. Found by the
  adversarial reviewer, not by reading. Proposed CLAUDE.md rule (coord@main
  decides).
- A control that names one shard (`orca-nudge-32`, `--shard 4/24`) blocks
  every re-shard behind an edit to the control. Derive the anchors from the
  workflow's own N; both controls now do.
- An exact-tree gate dedups a push run only when main did not move between
  the PR run and the merge: 5 of the last 16 merges. Direct docs pushes to
  main are about half of all main commits, so most push-run savings need the
  memory-only light mode (P2 above).
- A push-only workflow cannot run before merge. A TEMP commit that adds the
  PR branch to its `push:` trigger proved it (runs 46218078591 attempts 1
  and 2: full, then skip), and a revert removed it before review.
