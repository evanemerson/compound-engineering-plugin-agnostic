# docs/formulation/unhobbling-audit — residuals (tools-bot item 817, PR #178)

## 2026-12-20

- [ ] Evals and guard test not run: Claude Code auto mode blocked the sandboxed `claude -p` runs twice ("Unauthorized Access"). Evan decides on item 817 (allow or skip). Rubric, prompts and fixtures: `docs/audits/2026-12-20-unhobbling/evals/`. Rebuild the arms from the committed `proposed-global-CLAUDE.md` before any run.
- [ ] P2 (deferred, judgment) — `docs/audits/2026-12-20-unhobbling/proposed-global-CLAUDE.md` and `anthropic-audits/prompt-audit-global.md` publish private operating rules in this public repo. Evan decides: keep, or move to item 817 and delete from the branch. Finding 17 in `todos/review-2026-12-20-124618-docs-formulation-unhobbling-audit.md`.
- [ ] P2 (deferred, judgment) — `docs/audits/2026-12-20-unhobbling/evals/run1.sh`: the sandbox is not a wall (real profile as config dir, open network). Finding 19.
- [ ] P2 (deferred) — `docs/audits/2026-12-20-unhobbling/tools/inventory.py:50-75`: block splitter merges a paragraph into the preceding bullet and drops a fence after a heading. Fix before reusing it. Finding 23.
