# Residuals — test/optimization/rebind-hang-case (L110)

## 2026-11-28 — tab63@optimization, build

- [ ] P3 — `plugins/cepa/skills/autonomy/SKILL.md` §12b rule 2 — the re-bind block now asks for a 10-minute tool timeout, which is the Bash tool's maximum (600000 ms). The longest path is 561 s (`orca-rebind.sh` header; probe: the REBIND case "the stated worst case is the longest path's sum" in `scripts/check-orca-nudge.sh`), so only 39 s of headroom is left. One more bounded read on that path (34 s) still fits; two do not, and no tool timeout can then cover the worst case. Fix when that happens: lower the per-call bound, or cap the host reads lower than 5 + 5.
