---
date: 2026-11-29T01:08:25
scope: test/optimization/isolation-ancestor-tip (PR #164)
branch: test/optimization/isolation-ancestor-tip
agents:
  - python-reviewer
  - previous-comments-reviewer
  - pr-test-analyzer
  - comment-analyzer
summary:
  total: 5
  p1: 0
  p2: 1
  p3: 4
  pending: 0
  ready: 0
  skipped: 0
  applied: 4
  deferred: 1
  completed: 0
agents_skipped:
  - agent: security-sentinel
    rule: "no auth, PHI or payment surface: test fixtures in a repo checker"
  - agent: performance-oracle
    rule: "no queries or request paths"
  - agent: data-integrity-guardian
    rule: "no migrations or models"
  - agent: schema-drift-detector
    rule: "no models, migrations, serializers, forms or admin"
  - agent: frontend-reviewer
    rule: "no templates, JS/CSS or components"
  - agent: deployment-verifier
    rule: "nothing deploys from this repo; the change is repo-root tooling"
  - agent: architecture-reviewer
    rule: "no module boundary change: fixtures and mutants added inside one existing leg"
  - agent: silent-failure-hunter
    rule: "no error handling added; the new guard fails closed and pr-test-analyzer covered it"
  - agent: type-design-analyzer
    rule: "no new types"
  - agent: code-simplifier
    rule: "small diff in an established block shape; mutant anchors depend on exact text"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: false
    reason: "signal absent: 162-line diff, no risky path (test tooling only)"
  - agent: reliability-reviewer
    dispatched: false
    reason: "signal absent: no queue, webhook, lock, transaction or network code"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md exist; the PR closes finding #15 of the 2026-11-27 review"
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier skipped: nothing deploys from this repo"
  conditions: []
detection_signals:
  matched_docs: 0
  docs_with_detection: 0
  signals_passed: 0
  corpus: absent
  note: "docs/solutions/ does not exist in this worktree; learnings-researcher briefed from CLAUDE.md, memory/tasks.d and todos"
  sources: []
  backfill_candidates: []
  suspect_bullets: 0
cepa_local_md: "missing — the stack was inferred (bash + embedded Python test tooling)"
---

# Review Findings — 2026-11-29 01:08

Reviewed head `117f694`. Fixes are on the branch's next commit.

## Findings

### 1
- status: applied
- severity: P2
- agent: pr-test-analyzer
- category: Test coverage
- confidence: 80
- action_class: mechanical
- file: scripts/check-dispatch-isolation.sh
- lines: 678-690
- title: the exact-killer-set guard has no committed control

**Problem:** The `only` guard was proven only by an uncommitted scratch run. Dropping the branch, or comparing with `<=`, would leave the run green, because the three mutants really are killed by one fixture each.

**Fix:** Applied. The comparison is now `killer_problem(kset, only)`, and the checker asserts it on fixed sets: an equal set is accepted, a superset and an empty set are refused.

### 2
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Comment accuracy
- confidence: 60
- action_class: mechanical
- file: scripts/check-dispatch-isolation.sh
- lines: 35-38
- title: the header restates a count of mutants

**Problem:** "the three `--points-at` tip mutants" goes stale when a mutant is added.

**Fix:** Applied. The header no longer states a count.

### 3
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Comment accuracy
- confidence: 55
- action_class: mechanical
- file: memory/tasks.d/2026-11-29-test-optimization-isolation-ancestor-tip.md
- lines: 30-34
- title: the #16 note calls an equivalent mutant a survivor

**Problem:** After mode normalization, a gone-path mutant that tests `report` is equivalent to the shipped code, so no fixture can kill it.

**Fix:** Applied. The note says the mutant is equivalent.

### 4
- status: applied
- severity: P3
- agent: previous-comments-reviewer
- category: Residual tracking
- confidence: 60
- action_class: mechanical
- file: todos/review-2026-11-27-194433-fix-formulation-agent-worktree-leftovers.md
- lines: 284-285
- title: finding #15 stays deferred in its findings file

**Problem:** The PR closes #15, and the shard line flips, but the findings file still read `status: deferred`.

**Fix:** Applied. #15 is `applied`, and the summary counters moved (applied 14, deferred 4).

### 5
- status: deferred
- severity: P3
- agent: pr-test-analyzer
- category: Test coverage
- confidence: 50
- action_class: judgment
- file: plugins/cepa/skills/autonomy/SKILL.md
- lines: 1433, 1451
- title: the reflog guards have no ancestor-only reflog fixture

**Problem:** `git rev-list <reflog> --not --remotes=origin` is a reachability test. No fixture holds a reflog entry that an origin ref contains but does not point at. The reviewer found no plausible equality mutant for `--not --remotes`, so the gap may have no killer.

**Fix:** Decide whether a mutant exists (for example one that lists `--remotes` tips only). If one does, add a fixture that kills it. Filed in the run's shard.

---

**Summary:** 5 findings (0 P1, 1 P2, 4 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
