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
`--shard I/24` became `--shard I/3`). Job (check) names that changed:

- Jobs merged into `check`: orca-detection, orca-nudge (the check only),
  orca-lane (the check only), stack-gate, lane-stack, orca-cli-path,
  orca-attention.
- orca-lane-4 to orca-lane-24 are gone (lane controls now 3 shards).
- New: `residual-integrity-main / tested-tree` and, on an untested tree,
  `residual-integrity-main / full / <job>` on pushes to main.

## Residuals

- [ ] P1 — fold the nudge controls from 32 jobs to 4 (blocked: overlaps
  #161). `scripts/check-orca-nudge-controls.sh` names `orca-nudge-2`,
  `orca-nudge-32` and `--shard 32/32`/`2/32` in its planted workflow edits
  (`J2`, `J3`, `R3`); a 4-job layout makes those anchors miss. Fix: the same
  change PR #162 made in check-orca-lane-controls.sh (anchors from the
  workflow's own N, `timeout-minutes` before `if:` in the shard step), then
  4 jobs of `--shard I/4`, step bound 50, job bound 60. Arithmetic: about
  200 s baseline + 135 x 12 s = 1,820 s, 30 min a shard (hosted model fit to
  run 46210946528's 13,181 job-seconds; local 1/99 = 137 s for 6 mutants,
  1/16 = 288 s for 34). Result: 8 jobs, about 243 job-minutes a run.
- [ ] P2 — a push to main that changes only `memory/` still runs the full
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
