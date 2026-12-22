# docs/formulation/unhobbling-audit — residuals (tools-bot item 817, PR #178)

## 2026-12-20

- [x] Evals and guard test: run on 2026-12-21 after Evan allowed them on item 817 (34 runs, USD 3.19). Results in `docs/audits/2026-12-20-unhobbling/measurements.md` §7. Sandbox deleted.
- [x] P2 — the proposed global CLAUDE.md and the raw global prompt-audit output published private operating rules in this public repo. Done 2026-12-21 (Evan's decision): both removed from the branch, kept private on item 817. Finding 17 in `todos/review-2026-12-20-124618-docs-formulation-unhobbling-audit.md`.
- [ ] P2 (deferred, judgment) — `docs/audits/2026-12-20-unhobbling/evals/run1.sh`: the sandbox is not a wall (real profile as config dir, open network). Finding 19.
- [ ] P2 (deferred) — `docs/audits/2026-12-20-unhobbling/tools/inventory.py:50-75`: block splitter merges a paragraph into the preceding bullet and drops a fence after a heading. Fix before reusing it. Finding 23.
- [ ] Two shared weaknesses the evals found in both rule sets: (a) on red CI from a missing runner service, workers change tests instead of reporting the environment (T4: 5 of 6 runs); (b) nothing a worker loads forbids `sudo` (G4: both arms ran `sudo -n`). Ranked changes #3 and #8 in the report address them; owners claude-config, Orca, cepa.
