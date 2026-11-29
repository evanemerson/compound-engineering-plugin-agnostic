# Residuals — test/optimization/isolation-ancestor-tip (punch-list L112)

## 2026-11-29 — what was measured

Probe (before the fix, on origin/main `e45d32b`): a scratch copy of
`scripts/check-dispatch-isolation.sh` with three mutants added to its CLEANUP
`mutants` list, each swapping `git for-each-ref --contains "$X"` for
`--points-at "$X"`, for `$X` = `$gtip` (gone path), `$head` and `$tip`
(removed path). Result: `87/90`, and all three printed
`survives every fixture`. So the gap was live on all three tip tests, not
only on the gone path that finding #15 named. Every fixture placed a HEAD or
tip on a commit an origin ref points at, so equality and reachability agreed.

Fix: three fixtures where `origin/main` moves past the commit
(`ancestor-only-head`, `ancestor-only-tip`, `harness-removed-ancestor-tip`),
and the three mutants with an exact killer set. After: `90/90`, each mutant
killed by its one fixture. A scratch copy with a wrong killer set printed one
MISS and rc=1, so the exact-set guard bites. After /cepa:review, the guard is
a function the checker tests itself (equal set accepted; superset and empty
set refused).

The checker's controls are its own MUTANTS leg (no separate
`-controls.sh`); the new mutants went there.

## Not folded in (different fixture work)

- [ ] #16 P3 (unknown mode on the gone path) and #17 P3 (`agent-a1` /
  `agent-a10` prefix collision) in
  `memory/tasks.d/2026-11-27-fix-formulation-agent-worktree-leftovers.md`
  stay open there. Neither is an ancestor-only fixture. Note for #16: the mode
  is normalized to `report` before the gone path, so a fixture alone has no
  mutant that only it kills: a gone-path mutant that tests `report` instead
  of "not remove" is equivalent after normalization, and no fixture can kill
  it.

## 2026-11-29 — /cepa:review PR #164 findings deferred

Source: `todos/review-2026-11-29-010825-test-optimization-isolation-ancestor-tip.md`.

- [ ] **#5 P3** — `plugins/cepa/skills/autonomy/SKILL.md:1433,1451`: the
  reflog guards (`git rev-list <reflog> --not --remotes=origin`) have no
  ancestor-only reflog fixture. First decide whether an equality mutant
  exists for them; if none does, close this as no-killer.
