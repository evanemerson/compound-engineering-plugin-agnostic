---
date: 2026-11-28T21:03:53
scope: fix/matrix/ci-queue-waste
branch: main
agents:
  - learnings-researcher
  - security-sentinel
  - architecture-reviewer
  - silent-failure-hunter
  - adversarial-reviewer
  - reliability-reviewer
  - previous-comments-reviewer
summary:
  total: 11
  p1: 0
  p2: 3
  p3: 8
  pending: 0
  ready: 0
  skipped: 0
  applied: 7
  deferred: 2
  completed: 2
agents_skipped:
  - agent: python-reviewer
    rule: "not rostered in cepa.local.md (no Python app)"
  - agent: deployment-verifier
    rule: "not rostered in cepa.local.md (nothing deploys from here)"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: true
    signal: "diff is about 1,060 lines"
  - agent: reliability-reviewer
    dispatched: true
    signal: "CI gate makes external API calls; concurrency and timeouts"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md files exist"
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier not rostered in cepa.local.md"
  conditions: []
detection_signals:
  matched_docs: 2
  docs_with_detection: 2
  signals_passed: 5
  sources:
    - docs/solutions/logic-errors/a-leg-that-runs-a-fenced-block-selects-it-by-a-line-no-mutant-edits.md
    - docs/solutions/logic-errors/a-shard-line-is-flipped-in-the-commit-that-closes-its-item.md
  backfill_candidates: []
  suspect_bullets: 0
  corpus: present
learnings_research: "ok"
brain:
  provider: ob1
  status: unavailable — pre-flight not run by this worker run
  role: consumer
  queries: 0
  written: 0
  suppressed_writebacks: 0
  scrubbed: 0
  args_skipped: 0
  suspect_stripped: 0
  pre_step: none
---

# Review Findings — 2026-11-28 21:03 (PR #162, head f801e8b)

## Findings

### 1
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: CI concurrency
- confidence: 75
- action_class: judgment
- file: .github/workflows/residual-integrity.yml
- lines: 55-57
- title: A cancelled PR run keeps running every remaining always() step

**Problem:**
`cancel-in-progress` stops only the running step. `always()` stays true after a cancel, so the folded `check` job (about 40 minutes) and `orca-outbox` keep a hosted slot for the rest of their steps, for a result nobody reads.

**Fix:**
Applied in b4e8d87: every step of `check` and `orca-outbox` after the first runs on `if: ${{ !cancelled() }}`. The shard jobs keep `always()` (one check step each, and their controls require that form). The header says why.

### 2
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: Shared checkout
- confidence: 80
- action_class: mechanical
- file: .github/workflows/residual-integrity.yml
- lines: 337-359
- title: orca-outbox has two steps on one checkout and no unchanged-checkout guard

**Problem:**
The header claims each folded job ends with the checkout guard; only `check` had it.

**Fix:**
Applied in b4e8d87: the same guard step ends `orca-outbox`.

### 3
- status: completed
- resolved: 2026-11-28 fix/matrix/ci-queue-waste (PR #162) — hosted 2-shard run 46218089661 took 1,549 s and 2,366 s; went to 3 shards
- severity: P2
- agent: reliability-reviewer
- category: Timeouts
- confidence: 70
- action_class: corroborated
- file: .github/workflows/residual-integrity.yml
- lines: 395-420
- title: Lane shard bound headroom: 32 min mean, about 43 min at the slowest rate

**Problem:**
95 + 77 x 24 = 1,943 s is 65% of the 50-minute step bound; the slowest old shard implies about 32 s a mutant, about 43 minutes. Architecture-reviewer raised the same (P3, confidence 40).

**Fix:**
Decide from this PR's hosted lane times: 3 shards (about 22 min) or a wider bound. Tracked in memory/tasks.d/2026-11-28-fix-matrix-ci-queue-waste.md until then.

### 4
- status: applied
- severity: P3
- agent: previous-comments-reviewer
- category: Comment accuracy
- confidence: 55
- action_class: mechanical
- file: .github/workflows/residual-integrity-main.yml
- lines: 30-33
- title: Header claimed a cancelled gate still runs the full matrix

**Problem:**
`!cancelled()` skips `full` when the run is cancelled; the header said otherwise.

**Fix:**
Applied in b4e8d87: the header says crashed or timed out, and that a cancelled run runs nothing.

### 5
- status: applied
- severity: P3
- agent: architecture-reviewer
- category: Absence measurement
- confidence: 70
- action_class: mechanical
- file: .github/workflows/residual-integrity-main.yml
- lines: 19-23
- title: The 5-of-16 tested-tree count had no probe beside it

**Problem:**
CLAUDE.md requires the probe beside any count that justifies a change.

**Fix:**
Applied in b4e8d87: the header states the probe and points to the PR body for the command.

### 6
- status: applied
- severity: P3
- agent: reliability-reviewer
- category: Timeouts
- confidence: 55
- action_class: mechanical
- file: .github/workflows/residual-integrity.yml
- lines: 88-92
- title: check job bound 75 and stack-gate controls step bound 30 are tight

**Problem:**
About 40 minutes of steps under 75; stack-gate controls at 19 of 30 minutes, with real sleeps that scale badly on a slow runner.

**Fix:**
Applied in b4e8d87: job bound 90, stack-gate controls step bound 40.

### 7
- status: applied
- severity: P3
- agent: security-sentinel
- category: Trust model
- confidence: 85
- action_class: corroborated
- file: .github/workflows/residual-integrity-main.yml
- lines: 78-103
- title: The tested-tree skip trusts what a writer's green run recorded

**Problem:**
A same-repo writer can make a PR run upload any tree name and go green. Not a new bypass (a writer can already push to main); silent-failure-hunter raised the same.

**Fix:**
Applied in b4e8d87: a TRUST paragraph in the header.

### 8
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: Shared checkout
- confidence: 45
- action_class: mechanical
- file: .github/workflows/residual-integrity.yml
- lines: 304-314
- title: The checkout guard cannot see writes under gitignored paths

**Problem:**
`git status --porcelain` omits ignored paths, so a write under docs/ or __pycache__/ passes.

**Fix:**
Applied in b4e8d87: the limit is stated in the header bullet.

### 9
- status: completed
- resolved: 2026-11-28 fix/matrix/ci-queue-waste (PR #162) — moot: the proof rerun (run 46218078591 attempt 2) matched the exact path and skipped
- severity: P3
- agent: security-sentinel
- category: API contract
- confidence: 30
- action_class: judgment
- file: .github/workflows/residual-integrity-main.yml
- lines: 82-85
- title: Gate matches the run's path exactly; a suffix would disable the skip

**Problem:**
If the API ever returned `.path` with an `@ref` suffix, the gate would never skip (savings lost, fails safe).

**Fix:**
Verified by this PR's proof run (gate rerun after the green PR run). Loosen the pattern only if it does not skip.

### 10
- status: deferred
- severity: P3
- agent: reliability-reviewer
- category: Timeouts
- confidence: 40
- action_class: judgment
- file: .github/workflows/residual-integrity-main.yml
- lines: 60-110
- title: Gate gh calls have no per-call timeout

**Problem:**
A hanging API call is bounded only by the 5-minute job bound; it then fails open to the full matrix, up to 5 minutes late.

**Fix:**
None needed now; bounded and fail-open. Recorded in the residual shard.

### 11
- status: deferred
- severity: P3
- agent: reliability-reviewer
- category: Wall time
- confidence: 60
- action_class: judgment
- file: .github/workflows/residual-integrity.yml
- lines: 80-92
- title: Critical-path wall time rises from about 19 to about 40 minutes

**Problem:**
The folded `check` job is now the long pole; a run that starts at once still takes about 40 minutes.

**Fix:**
A stated trade-off (fewer, longer jobs; no queue). The PR body says so. A split of stack-gate into its own job is the lever if it matters.

---

**Summary:** 11 findings (0 P1, 3 P2, 8 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
