---
date: 2026-12-13T09:33:10
scope: pr:#175
branch: fix/formulation/agent-worktree-leak-2
agents:
  - learnings-researcher
  - security-sentinel
  - architecture-reviewer
  - silent-failure-hunter
  - adversarial-reviewer
  - reliability-reviewer
  - previous-comments-reviewer
config: "cepa.local.md (main checkout, untracked): roster security-sentinel, architecture-reviewer, silent-failure-hunter; scope PR #175 head 753fe38"
agents_skipped:
  - agent: performance-oracle
    reason: "not in the cepa.local.md roster"
  - agent: python-reviewer
    reason: "not in the cepa.local.md roster; the only Python is checker harness code"
  - agent: data-integrity-guardian
    reason: "not in the cepa.local.md roster; no migrations or data model"
  - agent: schema-drift-detector
    reason: "not in the cepa.local.md roster; no models, migrations or serializers"
  - agent: frontend-reviewer
    reason: "not in the cepa.local.md roster; no templates, JS or CSS"
  - agent: deployment-verifier
    reason: "not in the cepa.local.md roster; nothing deploys from this repo"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: true
    signal: "diff is about 1,000 lines and adds git worktree and branch deletion"
  - agent: reliability-reviewer
    dispatched: true
    signal: "diff adds lock-based liveness and concurrent cleanup across sessions"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md exist; L96 residual shards touch §11b"
agents_failed: []
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier not in roster — nothing deploys from this repo"
  conditions: []
detection_signals:
  passed: 30
  source_docs: 9
  backfill_candidates: 0
  suspect_bullets: 0
  corpus: "main checkout docs/solutions/ (gitignored, read only)"
brain:
  provider: ob1
  status: unavailable — pre-flight not run by this worker review
  role: consumer
  queries: 0
  written: 0
  suppressed_writebacks: 0
  scrubbed: 0
  args_skipped: 0
  suspect_stripped: 0
  pre_step: "skipped — brain not available for this run"
agent_worktrees: "§11b cleanup printed no lines: no agent worktree; the run's reader ids had no worktree or branch"
summary:
  total: 22
  p1: 0
  p2: 9
  p3: 13
  pending: 0
  ready: 0
  skipped: 2
  applied: 14
  deferred: 6
  completed: 0
---

# Review Findings — 2026-12-13 09:33 — PR #175 `agent-worktree-leak-2`

Applied fixes are pinned by fixtures and pinned-killer mutants in `scripts/check-dispatch-isolation.sh` and `scripts/check-agent-worktrees.sh`. Deferred items are filed in `memory/tasks.d/2026-12-13-fix-formulation-agent-worktree-leak-2.md`.

### 1
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: correctness
- confidence: 85
- action_class: corroborated
- file: plugins/cepa/skills/autonomy/SKILL.md
- lines: §11b cleanup block, own-id loop
- title: The session's meta files name agents that still run

**Problem:**
Claude Code writes `agent-<id>.meta.json` when the agent starts and adds `"finished":true` when it returns; a subagent's Bash carries its parent's session id (both measured by the reviewer). An id counted as `mine` skips the snapshot guards, so the lock was the only liveness guard, with a gap while the branch exists before the worktree is locked. security-sentinel and reliability-reviewer reported the same gap (no age guard on the `mine` path).

**Fix:**
An id counts as the session's own only when its meta file holds `"finished":true`. Fixture `own-unfinished`; mutant `own-ignores-finished`.

### 2
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: silent-failure
- confidence: 90
- action_class: mechanical
- file: plugins/cepa/scripts/agent-worktrees.sh
- lines: branch pass enumeration
- title: A failed branch enumeration reported zero branches, exit 0

**Problem:**
`done < <(git for-each-ref … 2>/dev/null)` never read the substitution's status; a stub that failed it printed a clean summary.

**Fix:**
The list is captured first; a failure prints the summary and `FAILED: git for-each-ref failed; branches not checked`, exit 1. Fixture `branch-enum-fails` (stub git); mutant `enum-fail-open`.

### 3
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: silent-failure
- confidence: 75
- action_class: corroborated
- file: plugins/cepa/skills/autonomy/SKILL.md
- lines: §11b cleanup block, sid lookup
- title: The own-id lookup failed silently

**Problem:**
A wrong config dir or a changed meta layout made the lookup find nothing, and the output matched a clean pass.

**Fix:**
When the session id is set but no `projects/*/<sid>/subagents` directory exists, the block prints a `NOTE:` line. An unset id stays silent: that is a harness without the variable, where `<ids>` is the documented path. Fixture `other-session`; mutant `no-lookup-note`.

### 4
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: silent-failure
- confidence: 85
- action_class: mechanical
- file: plugins/cepa/commands/sweep.md
- lines: Source 6 block
- title: Source 6 did not check that the script exists or ran

**Problem:**
A loaded cepa older than 1.66.0 has no `agent-worktrees.sh`; `bash` exits 127 on stderr and the section reads empty.

**Fix:**
The block tests the file and reads the exit code, printing `unverifiable` or `FAILED rc=N`; the prose says output with no `summary:` line is a coverage gap. Extracted and run under `bash -e`.

### 5
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: correctness
- confidence: 80
- action_class: corroborated
- file: plugins/cepa/scripts/agent-worktrees.sh
- lines: shaped(), both passes
- title: Odd ids were dropped silently, and a person's `worktree-agent-x` branch was deleted

**Problem:**
`[a-z0-9]+` let a hand-made `worktree-agent-human` be deleted (adversarial-reviewer reproduced it), and any other id shape was skipped and counted as zero.

**Fix:**
The script accepts only the measured shape, `a` plus 16 hex digits, and reports every other agent-* name as KEPT. Fixtures `odd-worktree`, `odd-branch`; mutants `no-shape-check`, `no-branch-shape-check`. The §11b block keeps `[a-z0-9]+`: its ids are the session's own or the orchestrator's.

### 6
- status: deferred
- severity: P2
- agent: architecture-reviewer
- category: architecture
- confidence: 70
- action_class: judgment
- file: plugins/cepa/scripts/agent-worktrees.sh
- lines: guard set vs §11b cleanup block
- title: Two implementations of the shared guards, no parity test

**Problem:**
The script and the §11b block implement the same status, origin and reflog guards; each checker tests one side, so a change to one can drift.

**Fix:**
Ownership wording fixed now (the header owns only its own guards; §11b's list owns the shared ones). Open: a parity leg running shared fixtures through both, or making the script the one implementation. Filed as R1 in the shard.

### 7
- status: applied
- severity: P2
- agent: architecture-reviewer
- category: architecture
- confidence: 80
- action_class: corroborated
- file: plugins/cepa/commands/sweep.md
- lines: Step 3, Step 5, headless report, frontmatter
- title: Source 6 was wired into one section only

**Problem:**
The cap rule, the Step 5 exemption, the headless written report and the description named source 5 only.

**Fix:**
Each now names sources 5 and 6; the description mentions agent worktrees.

### 8
- status: applied
- severity: P2
- agent: reliability-reviewer
- category: reliability
- confidence: 65
- action_class: judgment
- file: .github/workflows/residual-integrity.yml
- lines: Check dispatch isolation step
- title: The 10-minute step bound may be too tight after 1.5x more fixture builds

**Problem:**
Every mutant reruns every fixture; the PR raises the builds by about 1.5x.

**Fix:**
Measured on this PR's hosted run before deciding; the outcome is in the PR body.

### 9
- status: applied
- severity: P2
- agent: reliability-reviewer
- category: reliability
- confidence: 70
- action_class: corroborated
- file: plugins/cepa/scripts/agent-worktrees.sh
- lines: worktree age
- title: The age came from `logs/HEAD` only, which a reading agent never touches

**Problem:**
A reviewer that detaches once and reads for an hour looked old; only the lock protected it.

**Fix:**
The age is the newest of `logs/HEAD`, `HEAD` and `index` (an agent's git calls refresh the index), and the header says the lock is the only liveness signal past that. Fixture `young-index`; mutant `age-oldest-not-newest`.

### 10
- status: applied
- severity: P3
- agent: reliability-reviewer
- category: reliability
- confidence: 80
- action_class: mechanical
- file: plugins/cepa/scripts/agent-worktrees.sh
- lines: git status guard
- title: Report mode could rewrite a worktree's index

**Problem:**
`git status` refreshes the index and can contend on `index.lock` with a live agent.

**Fix:**
`GIT_OPTIONAL_LOCKS=0`. Fixture `report-no-write` checks the index mtime; mutant `status-takes-locks`. The `timeout` around status is R2 in the shard.

### 11
- status: deferred
- severity: P3
- agent: reliability-reviewer
- category: reliability
- confidence: 60
- action_class: judgment
- file: plugins/cepa/scripts/agent-worktrees.sh
- lines: lock guard
- title: A dead session's lock is reported like a live one

**Problem:**
Stale locks are kept forever with the same message, and prunable entries read "not its own git toplevel".

**Fix:**
Report a dead `(pid N)` as a candidate for the operator. Filed as R3.

### 12
- status: applied
- severity: P3
- agent: reliability-reviewer
- category: silent-failure
- confidence: 75
- action_class: mechanical
- file: plugins/cepa/scripts/agent-worktrees.sh
- lines: age_of
- title: A missing reflog read as "younger than N minutes"

**Problem:**
With no reflog file (or a stat failure) the reason was false.

**Fix:**
`age_of` fails apart from the comparison; the line says `age unreadable`. silent-failure-hunter's P3-1 is the same.

### 13
- status: deferred
- severity: P3
- agent: silent-failure-hunter
- category: portability
- confidence: 55
- action_class: judgment
- file: plugins/cepa/scripts/agent-worktrees.sh
- lines: age_of, common
- title: GNU `stat -c` and git 2.31+ `--path-format` are assumed

**Problem:**
On BSD/macOS or old git every item is kept as "age unreadable".

**Fix:**
Fails closed and now says why. Portability filed as R4.

### 14
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: silent-failure
- confidence: 70
- action_class: mechanical
- file: plugins/cepa/scripts/agent-worktrees.sh
- lines: git worktree remove
- title: git's refusal reason was discarded

**Problem:**
`2>/dev/null` dropped the reason.

**Fix:**
The first stderr line goes in the KEPT line (fixture `remove-refused`). The §11b block's equivalent is unchanged (R5).

### 15
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: silent-failure
- confidence: 70
- action_class: mechanical
- file: plugins/cepa/scripts/agent-worktrees.sh
- lines: second worktree list failure
- title: A mid-run failure exited with no summary

**Problem:**
Removals already done were not reported.

**Fix:**
Both FAILED exits print the summary first.

### 16
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: test-coverage
- confidence: 75
- action_class: mechanical
- file: scripts/check-dispatch-isolation.sh
- lines: mutant table
- title: Some mutants had no pinned killer set

**Problem:**
A crash-killed mutant counted as killed.

**Fix:**
`no-lock-guard`, `no-session-ids` (dispatch isolation) and `origin-any-ref` (agent worktrees) are pinned. `no-dir-check` stays unpinned on purpose: removing it lets a kept worktree's branch be deleted, which nine fixtures see.

### 17
- status: applied
- severity: P3
- agent: architecture-reviewer
- category: architecture
- confidence: 70
- action_class: mechanical
- file: plugins/cepa/skills/autonomy/SKILL.md
- lines: §11b "The repo-wide net"
- title: Who may pass `--remove` was stated three times

**Problem:**
Script header, sweep.md and §11b each listed the roles.

**Fix:**
§11b owns the list (now naming worker and worktree coordinator as never); the header and sweep.md cite it.

### 18
- status: skipped
- severity: P3
- agent: architecture-reviewer
- category: architecture
- confidence: 50
- action_class: judgment
- file: plugins/cepa/commands/sweep.md
- lines: Source 6 resolver loop
- title: The plugin-root resolver loop is pasted again

**Problem:**
One more copy of an established pattern.

**Fix:**
No change: every site carries the loop by design (a fenced block never inherits state).

### 19
- status: skipped
- severity: P3
- agent: architecture-reviewer
- category: documentation
- confidence: 45
- action_class: judgment
- file: plugins/cepa/skills/autonomy/SKILL.md
- lines: §11 "Measured 2026-12-13"
- title: A relayed count sits in a contract skill

**Problem:**
"27 worktrees and 80 branches" is relayed.

**Fix:**
No change: it is labeled relayed, not measured, as §11's earlier "48 worktrees" line is.

### 20
- status: deferred
- severity: P3
- agent: adversarial-reviewer
- category: correctness
- confidence: 55
- action_class: judgment
- file: plugins/cepa/skills/autonomy/SKILL.md
- lines: §11b own-id loop
- title: A cleanup inside a subagent can remove a finished sibling's worktree

**Problem:**
Siblings share the session id; a finished sibling's clean, pushed worktree is removed while the parent may still want it. No data is lost.

**Fix:**
Filter by `spawnDepth`/`toolUseId`, or count only agents this process dispatched. Filed as R6.

### 21
- status: deferred
- severity: P3
- agent: adversarial-reviewer
- category: robustness
- confidence: 40
- action_class: judgment
- file: plugins/cepa/scripts/agent-worktrees.sh
- lines: porcelain parsing
- title: A newline in a worktree path can forge a porcelain stanza

**Problem:**
Unquoted porcelain output; reproduced a fake `detached` stanza. `git worktree remove` without `--force` still refuses a locked worktree.

**Fix:**
Parse `--porcelain -z`. Filed as R7.

### 22
- status: deferred
- severity: P3
- agent: previous-comments-reviewer
- category: continuity
- confidence: 70
- action_class: judgment
- file: memory/tasks.d/2026-11-27-fix-formulation-agent-worktree-leftovers.md
- lines: #14, #17, #18, U3; 2026-10-21 item 2
- title: Prior items advanced by this PR were not annotated; #14 and #17 still open

**Problem:**
#18, U3 and the 2026-10-21 item 2 were advanced but not annotated; #14 (§11 intro pointer) and #17 (a1/a10 fixture) remain.

**Fix:**
Annotations applied in this commit. #14 and #17 stay open on their original shard lines.

---

**Summary:** 22 findings (0 P1, 9 P2, 13 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
