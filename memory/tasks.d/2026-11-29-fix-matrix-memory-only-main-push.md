# Residuals — fix/matrix/memory-only-main-push (punch-list L116)

## Measured before

Probe (GNU grep from a script file, not the interactive ugrep wrapper):

```
since=2026-11-22T00:00:00Z
for c in $(git log --first-parent --since="$since" --format=%H e45d32b); do
  f=$(git diff --no-renames --name-only "$c^" "$c")
  [ -n "$f" ] && ! grep -qv '^memory/' <<<"$f" && echo "$c"
done | wc -l
```

On origin/main e45d32b, with `--since=2026-11-22T00:00:00Z` and
`git diff --no-renames`: 34 of 52 first-parent commits changed only `memory/`.
(The first run used `--since='7 days ago'` and ran after one more commit had
landed, giving 35 of 53; review caught that the count did not hold on the SHA
it named.) Each ran the full matrix (about 279
job-minutes) because it had no PR run for `tested-tree` to find.

## Which folded checks read memory/

Probe: each check of residual-integrity.yml (except the four long controls)
ran in three copies of HEAD: as is, with `memory/` deleted, and with hostile
plants in `memory/tasks.d` (an open box with closure words, a box closed with
open words, two 2g block crossings). Output compared after path normalization.

- Changed output: `check-residual-integrity.sh` (legs 2-4 walk
  memory/tasks.d) and `check-residual-integrity-controls.sh` (case `real` runs
  the checker on the live tree and pins its WARN/MISS counts). KEPT in `light`.
- Same output in all three trees: `check-findings-file-controls.sh` (builds
  its own fixture memory/ dirs), `check-fenced-block-state.sh` and its
  controls (read plugins/cepa/commands/*.md only), and every other check.
  LEFT OUT.
- Read, not run: orca-lane, orca-nudge, orca-outbox and stack-gate controls.
  `grep -nE 'ls-files|os\.walk|glob|find \.|memory|live tree'` finds only a
  comment (nudge line 59) and RAM wording (stack-gate). LEFT OUT.

## Residuals

- [ ] P3 — the light set is kept by hand. A future check that reads memory/
  (or a new live-tree case in a controls file) must get a `light` step too.
  A comment above residual-integrity.yml's `check` job says so; no gate
  enforces it. A gate would need the three-tree probe above in CI. The light
  report also sees only single-line `run: bash scripts/…` steps, so a check
  written in another form is neither RUN nor SKIPPED (review finding 5,
  todos/review-2026-11-29-010347-fix-matrix-memory-only-main-push.md).
- [ ] P3 — the `parent` job holds one runner slot while the parent commit's
  push run is queued or running (up to its job bound of 150 minutes). Measure
  it on the first few memory-only pushes after a code merge.
- [x] P3 — the shard jobs in residual-integrity.yml still use `if: always()`
  on their single step (their controls require that form). Not touched here.
  DONE by L117 (fix/matrix/shard-cancel, tab69): every shard step now uses
  `if: ${{ !cancelled() }}`, and both controls refuse `always()`.

## Learnings (cepa:task Phase 5, inline)

- A path-scoped light run inherits the skipped checks' result from the parent
  commit, so it must CHECK that result. The first cut assumed it; a memory-only
  push right after a code merge would have turned HEAD green while the merge's
  full run was still running, or after it went red or was cancelled. Found by
  the adversarial reviewer. The fix (`parent` job) waits for the parent's push
  run and requires `success`, which makes the inheritance transitive.

- A controls file can read live repo data too: check-residual-integrity
  controls pin the live tree's finding set, so a memory-only push that adds a
  WARN turns the CONTROLS red, not only the checker. A static grep of the
  checker alone would have left the controls out of the light set.
- Probing "does check X read dir D" works by running X on three trees (as is,
  D deleted, D with hostile plants) and diffing output. No strace needed.
