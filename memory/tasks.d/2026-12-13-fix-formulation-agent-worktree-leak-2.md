# Residuals — fix/formulation/agent-worktree-leak-2 (punch-list L123)

## 2026-12-13 — what was measured, what was fixed, what stays unproven

Report (dpc-pro-bot via orca-lab-bot and tools-bot, 2026-12-13; relayed, not
measured here): the dpc-pro main checkout held 27 `.claude/worktrees/agent-*`
worktrees (detached, clean; 26 made 2026-12-07, 1 on 2026-12-08) and 80
`worktree-agent-*` branches (all in origin/dev), after L96's fix (PR #147,
1.60.5). Sample agent `agent-a0484be1ec3a76cb3`: agentType
`cepa:review:adversarial-reviewer`, `spawnedWithWorktree: true`, background,
non-interactive, finished, detached at the PR head. Claude Code 2.1.339 there.
Branch commit dates: 10-25 (15), 10-26 (21), 11-04 (1), 11-11 (16),
12-06 (6), 12-07 (20), 12-08 (1).

**Measured here** (Claude Code 2.1.346, haiku agents, throwaway repos with a
bare origin under the session scratchpad, driven by `claude -p` with hooks
off and Orca env removed; probe scripts were scratch, not committed):

| Probe | Result |
|---|---|
| foreground agent, `git checkout --detach HEAD~1` | worktree removed, branch kept (L96 row 2 holds) |
| background agent, same | same |
| foreground agent, `git checkout --detach origin/feature` (one commit ahead of base) | **worktree kept**, detached, clean, unlocked; branch kept at base |
| background agent, same | same |
| background agent, detach + `sleep 45`, read at 30 s | `locked claude agent agent-<id> (pid … start …)` while running; no lock after |
| `printenv CLAUDE_CODE_SESSION_ID` in a `claude -p` Bash call with the variable unset in the parent | set by Claude Code |

The kept agent's `<config>/projects/<slug>/<session>/subagents/agent-<id>.meta.json`
holds `spawnedWithWorktree`, `worktreePath`, `worktreeBranch`; a removed one
holds `worktreeCleanlyRemoved: true` instead.

**Cause — proven half:** Claude Code keeps an isolated agent's worktree when
the agent moves HEAD to a commit its base does not contain. A reviewer that
detaches to the PR head is exactly that. L96 measured only an ancestor
(`HEAD~1`), so §11's table said a detach-only agent's worktree is removed.

**Cause — unproven half:** why §11b did not remove the dpc-pro worktrees. Its
guards pass for this shape (clean, HEAD and reflog on origin), so the block
either did not run, ran without the ids (they read UNCLAIMED), or ran while
the background agents still ran. Only that run's report lines can tell
(`agent_worktrees:`, `SNAPSHOT`, `KEPT`, `UNCLAIMED`, `WOULD-REMOVE`).
Also unproven: why the reviewers ran isolated at all, when review.md says no
isolation (a dpc-pro project rule, the orchestrator, or a retry after the
user-level `require_worktree_isolation.py` hook denied a dispatch whose
prompt lacked `READ-ONLY:`).

**Fixed on this branch (1.66.0):**
- `cepa:autonomy` §11: the new measured row and the meta-file facts.
- §11b cleanup: a lock guard; the session's own agent ids read from its meta
  files when `CLAUDE_CODE_SESSION_ID` is set, counted only when the meta file
  says `"finished":true` (it is written at the agent's start), so the block no
  longer depends on the model copying ids (those ids skip the snapshot guards;
  the lock guard applies). `scripts/check-dispatch-isolation.sh` gains
  fixtures and pinned-killer mutants for each new branch, with a hermetic env.
- `plugins/cepa/scripts/agent-worktrees.sh`: the repo-wide net (report by
  default, `--remove` for coord@main, a repo bot or solo), with
  `scripts/check-agent-worktrees.sh` (fixtures + mutants) gated in
  `residual-integrity.yml`. `/cepa:sweep` runs it as source 6, report-only.

- [ ] **U1 — dpc-pro run evidence.** Questions for dpc-pro-bot: (a) in
  session fb1c9e3e and the other lanes' sessions for 2026-12-06..08, do the
  /cepa:review reports carry `agent_worktrees:` / `SNAPSHOT` / `UNCLAIMED` /
  `KEPT` lines, and what do they say? (b) which cepa version was loaded on
  Dec 7 (`git -C ~/.claude/plugins/marketplaces/cepa log -1 --before=2026-12-08`
  or the session's plugin path)? (c) does dpc-pro's CLAUDE.md or
  cepa.local.md require isolation for review agents? (d) do the review
  dispatch prompts in fb1c9e3e start with `READ-ONLY:`? (e) were the
  /cepa:review runs started inside /cepa:task or /cepa:lfg, or directly?
- [ ] **U2 — the reader that moves HEAD.** A READ-ONLY reader must not detach;
  adversarial-reviewer did. Defense in depth (a line in each cepa agent body)
  is not done here; the cleanup now catches it either way.
- [ ] **U3 — sessions that end without another cepa run.** The §11b block
  runs only at a run's end. A session that never runs it leaves its agents'
  worktrees for `agent-worktrees.sh`; nothing runs that script on a schedule
  except `/cepa:sweep` (report-only). A coord@main habit or a hook is open.
- [ ] **U4 — dpc-pro cleanup** belongs to dpc-pro-bot (its L268). Once 1.66.0
  is loaded there: `bash <cepa root>/scripts/agent-worktrees.sh` (report), then
  `--remove`.

## 2026-12-13 — /cepa:review PR #175 findings deferred

Source: `todos/review-2026-12-13-093310-fix-formulation-agent-worktree-leak-2.md`.
Numbers in brackets are that file's.

- [ ] **R1 [#6] P2** — `agent-worktrees.sh` and the §11b cleanup block
  implement the shared guards twice; each checker tests one side. Add a parity
  leg (shared fixtures through both), or make the script the one
  implementation.
- [ ] **R2 [#10] P3** — `agent-worktrees.sh`: wrap `git status --ignored` in
  `timeout` (a worktree with a large ignored tree slows the sweep).
- [ ] **R3 [#11] P3** — `agent-worktrees.sh`: report a lock whose `(pid N)` is
  dead as an operator candidate; prunable entries read "not its own git
  toplevel" and are never pruned.
- [ ] **R4 [#13] P3** — `agent-worktrees.sh` assumes GNU `stat -c` and git
  2.31+ (`--path-format`); elsewhere every item is kept as "age unreadable".
- [ ] **R5 [#14] P3** — §11b cleanup block: `git worktree remove … 2>/dev/null`
  drops git's reason (the script now keeps it).
- [ ] **R6 [#20] P3** — §11b own-id loop: a cleanup inside a subagent counts
  finished siblings as the session's own (shared session id) and can remove a
  clean, pushed sibling worktree the parent still wants. No data loss.
  Filter by `spawnDepth`/`toolUseId`.
- [ ] **R7 [#21] P3** — `agent-worktrees.sh`: parse `git worktree list
  --porcelain -z`; a newline in a worktree path can forge a stanza.
