# Residuals — fix/formulation/pins-floor-own-source (punch-list L111)

## Measured before (2026-11-29, origin/main e45d32b)

Probe: control 29b (`bash scripts/check-model-pins-controls.sh --only 29b`)
strips the section sign from every scannable file under `plugins`, `.github`
and `scripts`, and from `CLAUDE.md` and `README.md`, except
`scripts/check-model-pins.sh`. On the unfixed checker that run printed
`section citations checked: 27 distinct (qualifier, anchor) pairs across 5 of
5 roots` and `-- 0 MISS, 0 WARN --`. All 27 rows came from the checker's own
source, so the `checked -eq 0` floor could fire only if that file was gone.

## What changed

- The floor now counts only rows cited outside `CITE_SELF`
  (`scripts/check-model-pins.sh`). The checker's own citations are still
  resolved. Choice: exclude the checker's own source. Per-root coverage was
  rejected, because a root may legitimately cite nothing (control 18).
- The real tree after the fix: 213 pairs checked, 203 of them outside the
  checker's own source, 0 MISS.
- New control 29b (expects exactly 1 MISS, the new floor message). New
  mutants `l4-floor-self` and `l4-floor-arm`, both expected to be killed by
  29b only. `l4-delimiter` re-anchored (the parse loop is now the function
  `cite_pairs_of`, run once for the floor rows and once for all rows). Three
  survivor line refs and the controls' `CITE_EXTS` line ref moved.
- Sweep (`run-mutation-sweep.sh --mutants l4-floor-self,l4-floor-arm,l4-delimiter,l4-checked-zero --partial-ok`)
  first found `l4-checked-zero` SURVIVED-UNDECLARED. With checked==0 the new
  own-source arm fires too, and control 29's pattern matched both messages.
  Fixed in the same PR: 29 now matches the first arm's text up to its dash
  and forbids the own-source message. `l4-floor-self` and `l4-floor-arm` were
  CAUGHT by 29b only; `l4-delimiter` CAUGHT by 1-5, 19, V1.

## Residuals

- [ ] P3 — **`roots_scanned` still shares its numerator and denominator
  with `CITE_ROOTS`.** The L111 source line also said this. The new floor
  closes the vacuous pass, but the INFO line `N of M roots` still cannot show
  a root dropped from the list (mutant `l4-root-scripts` is killed by
  control 27, not by the INFO line). Not a defect on its own; recorded so the
  next reader does not re-derive it.
