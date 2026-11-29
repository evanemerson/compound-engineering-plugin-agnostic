---
date: 2026-11-28T16:11:44
scope: pr:161
branch: test/optimization/rebind-hang-case
agents:
  - learnings-researcher
  - pr-test-analyzer
  - silent-failure-hunter
  - comment-analyzer
  - previous-comments-reviewer
config: "no cepa.local.md in this worktree — inferred roster (bash + markdown plugin); scope PR #161 head 6d2b9e6"
summary:
  total: 14
  p1: 0
  p2: 3
  p3: 11
  pending: 0
  ready: 0
  skipped: 3
  applied: 10
  deferred: 1
  completed: 0
learnings_research: "ok — no docs/solutions/ in this worktree (docs/ is gitignored); briefing from CLAUDE.md, controls header and memory/tasks.d; ran in parallel with the reviewers, not before them"
detection_signals:
  corpus: consulted
  signals: 0
  source_docs: 0
  backfill_candidates: 0
  suspect_bullets: 0
agents_skipped:
  - agent: security-sentinel
    reason: "test-only change plus a header comment; no auth, secrets or input handling"
  - agent: performance-oracle
    reason: "no query, ORM or frontend code"
  - agent: python-reviewer
    reason: "Python only in the check harness; pr-test-analyzer and silent-failure-hunter read it"
  - agent: architecture-reviewer
    reason: "no module boundaries changed"
  - agent: data-integrity-guardian
    reason: "no migrations or data stores"
  - agent: schema-drift-detector
    reason: "no models, migrations, serializers, forms or admin"
  - agent: frontend-reviewer
    reason: "no templates, JS or CSS"
  - agent: deployment-verifier
    reason: "nothing deploys from this repo; manifests change version only"
  - agent: type-design-analyzer
    reason: "no new types"
  - agent: code-simplifier
    reason: "test additions in an established leg pattern"
conditional_dispatch:
  adversarial-reviewer: {dispatched: false, reason: "signal absent: 255-line diff, no risky paths"}
  reliability-reviewer: {dispatched: false, reason: "timeout handling is test-side only; pr-test-analyzer and silent-failure-hunter covered the bound"}
  previous-comments-reviewer: {dispatched: true, signal: "todos/review-*.md exist; the PR closes #116 finding 21 (punch-list L110)"}
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier is not rostered; nothing deploys from this repo"
agent_worktrees: "none — no dispatch ran isolated"
---

# Review Findings — 2026-11-28 16:11

## Findings

### 1
- status: applied
- severity: P2
- agent: pr-test-analyzer, silent-failure-hunter
- category: test-coverage
- confidence: 85
- action_class: corroborated
- file: scripts/check-orca-nudge.sh
- lines: REBIND L110 block
- title: The two-try limit was not pinned, so a third try survived

**Problem:**
The worst-case sum hard-codes two tries a read. A mutant with `for try in 1 2 3`
and `[ "$try" -lt 3 ]` gave 0 MISS (pr-test-analyzer ran it), and the real worst
case would be about 833 s.

**Fix:**
Applied: case "REBIND run-current vsock twice fails after two tries" and mutant
`rebind-third-try`, killed by that case only.

### 2
- status: deferred
- severity: P2
- agent: silent-failure-hunter
- category: Silent failure
- confidence: 75
- action_class: judgment
- file: plugins/cepa/scripts/orca-rebind.sh
- lines: cepa_rb_orca, run-use
- title: A killed run-use reads as exit 1 and blames a concurrent re-bind

**Problem:**
`cepa_rb_orca` returns 1 for any failure, so a timed-out run-use prints the race
message. The new hang case pins today's text.

**Fix:**
Pre-existing: #113 finding 16 (`memory/tasks.d/2026-11-01-fix-roles-run-rebind-on-restart.md`).
Not re-filed; noted in this PR's shard.

### 3
- status: applied
- severity: P2
- agent: silent-failure-hunter, pr-test-analyzer
- category: comment-accuracy
- confidence: 70
- action_class: corroborated
- file: plugins/cepa/scripts/orca-rebind.sh
- lines: header, worst case
- title: Header said the leg "pins this number" when only part was pinned

**Problem:**
The kill grace and retry factor came from the checker, not the script.

**Fix:**
Applied: the header names what is pinned (the bound, the two-try limit, the
path's calls) and what is checked against their sum.

### 4
- status: applied
- severity: P3
- agent: comment-analyzer
- category: comment-accuracy
- confidence: 75
- action_class: mechanical
- file: plugins/cepa/scripts/orca-rebind.sh
- lines: header, worst case
- title: History note misstated the old total

**Problem:**
The old line totalled about 394 s, not 190 s; it left out the omitted-host reads.

**Fix:**
Applied: the version history moved out of the header; the shard line states 394 s.

### 5
- status: applied
- severity: P3
- agent: comment-analyzer
- category: comment-accuracy
- confidence: 60
- action_class: mechanical
- file: plugins/cepa/scripts/orca-rebind.sh
- lines: header, worst case
- title: "with the holder absent" was ambiguous

**Problem:**
A null holder skips every liveness read, which is the shortest path.

**Fix:**
Applied: "a recorded holder that is open on no host".

### 6
- status: applied
- severity: P3
- agent: comment-analyzer, silent-failure-hunter
- category: comment-accuracy
- confidence: 55
- action_class: corroborated
- file: plugins/cepa/scripts/orca-rebind.sh
- lines: header, worst case
- title: 34 s a read is a ceiling, and the line wrap made the minutes regex brittle

**Problem:**
The second try follows only a vsock error. The minutes regex matched only because
of where the wrap fell.

**Fix:**
Applied: the header says ceiling; the checker joins comment lines before matching.

### 7
- status: applied
- severity: P3
- agent: comment-analyzer, previous-comments-reviewer
- category: documentation
- confidence: 85
- action_class: corroborated
- file: memory/tasks.d/2026-11-01-fix-roles-rename-rebind-hardening.md
- lines: L110 line
- title: CLOSED line named a branch and over-stated rule 2

**Problem:**
It said "CLOSED on <branch>" and that rule 2 states 561 s.

**Fix:**
Applied: "CLOSED in PR #161"; rule 2 says 10 minutes only.

### 8
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: test-coverage
- confidence: 65
- action_class: mechanical
- file: scripts/check-orca-nudge-controls.sh
- lines: SKILLH_MUTANTS
- title: No mutant for rule 2's tool-timeout minutes

**Problem:**
Rule 2 back to 8 minutes was unswept.

**Fix:**
Applied: `rule2-tool-timeout-short`, killed by the worst-case case only.

### 9
- status: skipped
- severity: P3
- agent: silent-failure-hunter
- category: test-coverage
- confidence: 70
- action_class: judgment
- file: scripts/check-orca-nudge.sh
- lines: REBIND worst case
- title: Coverage is checked, a margin is not

**Problem:**
`minutes x 60 < worst` passes at 600 vs 561.

**Fix:**
Skipped: a margin is a policy choice; the residual in this PR's shard names it.

### 10
- status: applied
- severity: P3
- agent: silent-failure-hunter, pr-test-analyzer
- category: flakiness
- confidence: 60
- action_class: corroborated
- file: scripts/check-orca-nudge.sh
- lines: REBIND hang cases
- title: A 0.3 s shrunk bound and a 3 s limit could flake under load

**Problem:**
Every call in the copy, not only the hung one, ran under 0.3 s.

**Fix:**
Applied: `timeout -k 0.3 1` and a 5 s limit.

### 11
- status: applied
- severity: P3
- agent: comment-analyzer
- category: comment-accuracy
- confidence: 40
- action_class: mechanical
- file: scripts/check-orca-nudge.sh
- lines: STUB_HANG_VERB
- title: Stub sleep equalled run()'s 30 s bound

**Problem:**
The comment said a missing kill runs into the 30 s bound; the sleep was 30 s too.

**Fix:**
Applied: the stub sleeps 60 s, and the comment names the timing case.

### 12
- status: applied
- severity: P3
- agent: pr-test-analyzer
- category: test-coverage
- confidence: 70
- action_class: mechanical
- file: scripts/check-orca-nudge.sh
- lines: REBIND literal case
- title: A bare cli call on a shorter path was not seen

**Problem:**
Only the longest path compared calls with the timeout log.

**Fix:**
Applied: the literal case also fails on the cli in command position with an
argument; mutant `rebind-bare-call` is killed by it only. Limit: a call through
another wrapper (env, exec) is not seen.

### 13
- status: skipped
- severity: P3
- agent: pr-test-analyzer
- category: documentation
- confidence: 80
- action_class: judgment
- file: plugins/cepa/scripts/orca-rebind.sh
- lines: header, worst case
- title: Header arithmetic text (16 reads, 17 s, 34 s) is not checked

**Problem:**
Only the total and the minutes are checked.

**Fix:**
Skipped: the total is pinned to the measured sum, so a drifted part shows when
someone re-derives it; parsing prose would add a checker for doc text.

### 14
- status: skipped
- severity: P3
- agent: silent-failure-hunter
- category: test-coverage
- confidence: 55
- action_class: judgment
- file: scripts/check-orca-nudge.sh
- lines: REBIND hang cases
- title: No lower bound on hang time

**Problem:**
A stub that ends at once would pass the timing case.

**Fix:**
Skipped: the expected outputs differ for a hang that does not hang, so the case
cannot pass vacuously today.

Also applied (not a finding of this run): #116 finding 21 in
`todos/review-2026-11-01-210000.md` is set `applied` (previous-comments-reviewer).

---

**Summary:** 14 findings (0 P1, 3 P2, 11 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
