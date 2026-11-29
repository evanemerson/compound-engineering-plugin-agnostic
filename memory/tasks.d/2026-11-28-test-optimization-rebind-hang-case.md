# Residuals — test/optimization/rebind-hang-case (L110, PR #161)

## 2026-11-28 — tab63@optimization, build and /cepa:review (todos/review-2026-11-28-161144-test-optimization-rebind-hang-case.md)

- [ ] P3 — `plugins/cepa/skills/autonomy/SKILL.md` §12b rule 2 — the re-bind block asks for a 10-minute tool timeout, which is the Bash tool's maximum (600000 ms). The worst case is in the `orca-rebind.sh` header; probe: the REBIND case "the stated worst case is the longest path's sum" in `scripts/check-orca-nudge.sh`, which fails when the minutes stop covering it. The headroom is under one minute, so a longer path soon needs a smaller per-call bound or lower host caps, not a longer tool timeout. The case checks coverage only, not a margin (review finding 9).
- `orca-rebind.sh` reports a killed `run-use` as `exit 1` and blames a concurrent re-bind (review finding 2): already #113 finding 16 in `2026-11-01-fix-roles-run-rebind-on-restart.md`; not re-filed.
