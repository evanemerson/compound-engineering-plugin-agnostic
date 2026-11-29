# Residuals — fix/matrix/memory-only-main-push (punch-list L116)

## Measured before

Probe (GNU grep from a script file, not the interactive ugrep wrapper):

```
since=$(date -u -d '7 days ago' +%Y-%m-%dT%H:%M:%SZ)
for c in $(git log --first-parent --since="$since" --format=%H origin/main); do
  f=$(git diff --name-only "$c^" "$c")
  [ -n "$f" ] && ! grep -qv '^memory/' <<<"$f" && echo "$c"
done | wc -l
```

On origin/main e45d32b (2026-11-29): 35 of 53 first-parent commits since
2026-11-22T06:41Z changed only `memory/`. Each ran the full matrix (about 279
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
  enforces it. A gate would need the three-tree probe above in CI.
- [ ] P3 — the shard jobs in residual-integrity.yml still use `if: always()`
  on their single step (their controls require that form). Not touched here.

## Learnings (cepa:task Phase 5, inline)

- A controls file can read live repo data too: check-residual-integrity
  controls pin the live tree's finding set, so a memory-only push that adds a
  WARN turns the CONTROLS red, not only the checker. A static grep of the
  checker alone would have left the controls out of the light set.
- Probing "does check X read dir D" works by running X on three trees (as is,
  D deleted, D with hostile plants) and diffing output. No strace needed.
