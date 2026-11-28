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
