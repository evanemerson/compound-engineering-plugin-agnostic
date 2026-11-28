# Residuals — test/matrix/block-select-check (punch-list L56)

Closed here: L56 instance 4 and the mechanical check (shard
`2026-11-27-docs-matrix-shard-flip-and-block-select-rules.md`, its first two
Residuals lines).

Probe for instance 4, re-run before the fix on origin/main 24712d8: apply
`block-unquoted-delimiter` to SKILL.md and run the BLOCK leg's two selectors
→ clean `1 True`, mutant `1 False` (as the shard said).

Found while fixing: with the block running under the mutant, `BLOCK hostile
message is sent as text` still passes (the message comes from a file, and the
filled field values held no shell text). So no behaviour case caught an
unquoted delimiter; the selector failure hid that. The new case `BLOCK shell
text in a field runs nothing` (session `coord@main$(touch …)`) kills it.

## Residuals

- [ ] P3 — The selector control covers only SKILL.md mutants of this checker. `check-orca-detection-controls.sh` runs rule 6's rename block (TITLE leg) by its own selector, with no such check. Fix: the same SELECTORS + select-mode pattern there.
- [ ] P3 — `CEPA_NUDGE_CHECK_LEGS=select` exits 0 with no case run. A leaked variable in CI or a shell would turn the check green without testing anything (before #157 an unknown value was a MISS). Fix: gate select mode on a second variable only the controls set, or print a non-PASS marker the workflow refuses (review of #157, silent-failure-hunter P3-d).
- [ ] P3 — Select mode does not model a leg's fills (placeholder replacement). They are per field by reading only (fill2 was all-or-nothing until review of #157). Fix: report each leg's placeholders found in select mode, so a fill that edits text no mutant may drop becomes checkable (review of #157, adversarial finding 1).

## Review of #157 (todos/review-2026-11-28-*-test-matrix-block-select-check.md)

Applied in the fix commit: per-field fill2 (`rule2-no-confirm-line` now dies on the 2 cases that need a confirm line, not 6 by an unfilled `<cli>`); BLOCK `|| true` pinned by a new case and mutant `block-no-or-true`; the field case has its own mark and asserts the hostile value was filled; `selects()` catches subprocess errors; a RULE2BLOCK gate plant; #150 finding 12 → applied.
