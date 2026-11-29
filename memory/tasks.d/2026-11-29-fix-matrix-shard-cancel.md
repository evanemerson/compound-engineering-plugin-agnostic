# fix/matrix/shard-cancel — residuals (punch-list L117, tab69@matrix, 2026-11-29)

Shard jobs in residual-integrity.yml (orca-lane-1..3, orca-nudge-1..6) now
run their one check step on `if: ${{ !cancelled() }}`, not `always()`, so a
cancelled PR run's shards stop and the newer run is not held `pending` in the
concurrency group. Both controls pin the new form and plant `always()` as a
red case.

## Why `!cancelled()` and not no `if:`

The `always()` came from #111 (`16dcd7c`): the first nudge-controls shard was
then a LATER step in a multi-step job, after `check-orca-nudge.sh`, and every
step kept the `if: always()` it had so a red check did not skip the controls.
#111's review pinned that form in `wf_problems()`. Today each shard is its
job's only check step after checkout, so no `if:` would also work. But
`!cancelled()` keeps the original guarantee if a step is ever added before the
shard, matches the `check` job's form, and goes false on a cancel. GitHub
re-evaluates a running step's `if:` on cancel: `always()` stays true (the step
keeps running), `!cancelled()` turns false (the step is cancelled).

## Other `always()` in workflows

- anchor-counts.yml, model-pins.yml (3 steps), writeback-gap.yml: PR + push
  workflows with `cancel-in-progress` on PRs. Changed to `!cancelled()`, same
  reason; comments updated.
- mutation-sweep.yml (job `if: always()` on the merge job, step on the fetch):
  schedule / workflow_dispatch only, concurrency group with
  `cancel-in-progress: false`, so no newer run ever cancels it. Kept: a manual
  cancel there is rare, and the merge must run after a failed or timed-out
  shard. Not in scope of L117.

## Learnings (cepa:task Phase 5, inline)

- A control that pins a form pins the rationale of the day it was written:
  #111 pinned `always()` because the step was then the 2nd step of a job; L42
  and L115 moved it to a one-step job and the reason was gone, but the pin
  kept the form alive. When a step's position changes, re-read why its `if:`
  is there.

## Undone

None from the build. Review findings, if any, are added below.
