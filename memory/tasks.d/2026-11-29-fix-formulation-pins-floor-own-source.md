# Residuals — fix/formulation/pins-floor-own-source (PR #166, punch-list L111)

## Measured before (2026-11-29, checker at origin/main e45d32b)

Probe: control 29b's first cut (kept only `scripts/check-model-pins.sh`,
stripped the section sign from every other scannable file in every citation
root), run as `bash scripts/check-model-pins-controls.sh --only 29b` on this
branch's first commit with the e45d32b checker still in place. That run
printed `section citations checked: 27 distinct (qualifier, anchor) pairs
across 5 of 5 roots` and `-- 0 MISS, 0 WARN --`. All 27 rows came from the
checker's own source, so the `checked -eq 0` floor could fire only if that
file was gone.

Review (adversarial, PR #166) then measured the first cut's fix in a copy:
with every section sign stripped from `plugins`, `.github`, `CLAUDE.md` and
`README.md` (`grep -rlZ § plugins .github CLAUDE.md README.md | xargs -0 sed
-i 's/§/S-/g'`), the checker still printed `57 distinct ... pairs (37
outside scripts/check-model-pins.sh)` and 0 MISS. The sibling tooling files
met the floor in place of the checker.

## What changed

- The floor counts only rows cited outside the TOOLING root
  (`CITE_FLOOR_SKIP='scripts'`). Citations in `scripts/` are still resolved.
  Choice: exclude the checker's tooling, by root. Excluding only the checker's
  own file (the first cut) left the floor met by its siblings. Per-root
  coverage was rejected, because a root may legitimately cite nothing
  (control 18).
- Each match is parsed once: the floor rows, then only the matches seen
  solely in `scripts/` (`comm -23`). The first cut parsed every match twice
  and cost about 55% of runtime (2.23 s to 3.44 s, review measurement).
- The real tree after the fix: `bash scripts/check-model-pins.sh | grep
  'section citations checked'` prints 213 pairs, 189 of them outside
  `scripts`, and the run ends `-- 0 MISS, 0 WARN --`.
- Control 29b: strip every root except `scripts/`, expect exactly 1 MISS
  (the new floor message). Control 29: its pattern runs past the dash into
  the first arm's own words, and it forbids the second arm's message.
- Mutants `l4-floor-skip` and `l4-floor-arm`, both expected to be killed by
  29b only. `l4-delimiter` re-anchored (the parse loop is now the function
  `cite_pairs_of`). Three survivor line refs and the controls' `CITE_EXTS`
  line ref moved.
- Sweep runs (`run-mutation-sweep.sh --mutants <ids> --partial-ok`): on the
  first cut, `l4-checked-zero` was SURVIVED-UNDECLARED, because with
  checked==0 the second arm fires too and control 29's pattern matched both
  messages; fixed by the pattern and forbid above. The final results are in
  the PR #166 body.

## Residuals

- [ ] P3 — **`roots_scanned` still shares its numerator and denominator
  with `CITE_ROOTS`.** The L111 source line also said this. The new floor
  closes the vacuous pass, but the INFO line `N of M roots` still cannot show
  a root dropped from the list (mutant `l4-root-scripts` is killed by
  control 27, not by the INFO line). Not a defect on its own; recorded so the
  next reader does not re-derive it.
- [ ] P3 — **open P3 items in `2026-08-03-fix-hang-path-executable-guard.md`
  cite `check-model-pins-controls.sh` by line number** (`:1059`, `:1076`,
  `:1113`). This PR moved those lines, and they may already have drifted.
  Re-anchor them to control ids when those items are worked.
- [ ] coord — **punch-list L111 is still `status: pending`.** Workers do not
  write the punch list; coord@main flips it when PR #166 merges.
