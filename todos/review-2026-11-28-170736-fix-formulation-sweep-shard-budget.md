---
date: 2026-11-28T17:07:36
scope: fix/formulation/sweep-shard-budget
branch: main
agents:
  - learnings-researcher
  - reliability-reviewer
  - deployment-verifier
  - previous-comments-reviewer
  - comment-analyzer
summary:
  total: 6
  p1: 0
  p2: 0
  p3: 6
  pending: 0
  ready: 0
  skipped: 0
  applied: 3
  deferred: 3
  completed: 0
agents_skipped:
  - agent: security-sentinel
    rule: "no cepa.local.md roster; no new step, secret, action or event interpolation; the header's security rules were checked by deployment-verifier"
  - agent: performance-oracle
    rule: "no cepa.local.md roster; no ORM, query or frontend code (CI runtime covered by reliability-reviewer)"
  - agent: python-reviewer
    rule: "no Python in diff"
  - agent: data-integrity-guardian
    rule: "no migrations, transactions or data stores in diff"
  - agent: architecture-reviewer
    rule: "no cepa.local.md roster; one number and comments, no module-boundary change"
  - agent: schema-drift-detector
    rule: "no models, migrations, serializers, forms or admin in diff"
  - agent: frontend-reviewer
    rule: "no templates/JS/CSS in diff"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: false
    reason: "diff is about 40 lines and touches no risky path"
  - agent: reliability-reviewer
    dispatched: true
    signal: "diff changes a scheduled job (weekly workflow)"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md exist; todos/review-2026-10-21-*.md reviewed this workflow"
deploy_verdict:
  verdict: GO
  basis: "deployment-verifier: SHARD_COUNT and matrix agree, timeouts and security rules unchanged; proof run 46189189358 green on the branch"
  conditions: []
detection_signals:
  matched_docs: 0
  docs_with_detection: 0
  signals_passed: 0
  sources: []
  backfill_candidates: []
  suspect_bullets: 0
  corpus: "docs/solutions/ absent in this checkout"
---

# Review Findings — 2026-11-28 (PR #159)

No `cepa.local.md` in this repo: roster inferred from the diff (one workflow
file and one shell comment). Proof run 46189189358 (head c76b44f): 98 of 98
classified across 16 shards, worst shard 2541s against the 4320s budget.
Findings 1-3 were applied as comment-only edits after that run; no value
changed.

## Findings

### 1
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Unsupported claim
- confidence: 70
- action_class: mechanical
- file: .github/workflows/mutation-sweep.yml
- lines: 79-95
- title: "The spread is the RUNNER" was stated with no evidence

**Problem:**
The new measurement paragraph said the spread came from the runner, not the
mutant mix, but gave no evidence. Its probe also left out two rules the min and
max depend on.

**Fix:**
Applied: the paragraph cites the same shard, same mutants, across two runs
(shard 6: 8.3 then 6.0 min per mutant; shard 8: 4.3 then 7.4), and the probe
names the `sweep-*` exclusion and the first-mutant rule.

### 2
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Wrong limit
- confidence: 60
- action_class: mechanical
- file: .github/workflows/mutation-sweep.yml
- lines: 90-95
- title: "112 mutants before a shard takes an eighth" put the limit in the wrong place

**Problem:**
At 8.4 min, 8 mutants take ~67 min, 93% of the 72-min BUDGET threshold, so an
eighth mutant does not trip BUDGET. "82% of the budget" did not say which
budget.

**Fix:**
Applied: the text names the 72-min BUDGET threshold and gives both the 7- and
8-mutant times.

### 3
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Count drift
- confidence: 65
- action_class: mechanical
- file: .github/workflows/mutation-sweep.yml
- lines: 79-95
- title: The new paragraph restated the registry size the header says not to restate

**Problem:**
The header says the registry's size is deliberately not restated. "98 mutants"
was a dated fact, but "112 mutants" was a forward capacity that goes stale as
the registry grows.

**Fix:**
Applied: "112" is gone, and "98" is labelled as the registry's size at those
runs.

### 4
- status: deferred
- severity: P3
- agent: reliability-reviewer, deployment-verifier
- category: Bound
- confidence: 60
- action_class: judgment
- file: .github/workflows/mutation-sweep.yml
- lines: 220-256
- title: The log-fetch loop's worst case exceeds its 6-min step bound

**Problem:**
16 shards x (2 tries x 30s + 5s) = 1040s against a 6-min step bound. Only on a
hanging logs API; the step then fails and merge reports the unfetched shards as
INCOMPLETE, so nothing is silent. The same was true at 8 shards (520s). The
proof run's fetch took about 10s.

**Fix:**
Raise the step bound or cut the per-call timeout if an INCOMPLETE from a fetch
ever shows up. Not applied: no measured failure.

### 5
- status: deferred
- severity: P3
- agent: reliability-reviewer
- category: Observer
- confidence: 60
- action_class: judgment
- file: .github/workflows/mutation-sweep.yml
- lines: 306-311
- title: A worst-case issue body can pass GitHub's 65,536-character limit

**Problem:**
200 reason lines x 300 characters plus a 40,000-byte tail can exceed the issue
body limit on a run where every shard is red. `gh issue create`/`comment` would
then fail with its FATAL line, which is loud, not silent. Pre-existing; more
shards make it slightly likelier.

**Fix:**
Cap the whole body (for example `head -c 60000`) before posting.

### 6
- status: deferred
- severity: P3
- agent: comment-analyzer
- category: Stale example
- confidence: 30
- action_class: mechanical
- file: scripts/run-mutation-sweep.sh
- lines: 623
- title: The surplus-shard example says `--shard 9/8`

**Problem:**
The example still illustrates the point but no longer matches the deployed
count.

**Fix:**
Optional: `--shard 17/16`, or word it without a count.

---

**Summary:** 6 findings (0 P1, 0 P2, 6 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
