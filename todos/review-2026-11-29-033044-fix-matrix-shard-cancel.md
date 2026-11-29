---
date: 2026-11-29T09:35:00
scope: fix/matrix/shard-cancel
branch: main
agents:
  - architecture-reviewer
  - reliability-reviewer
  - previous-comments-reviewer
  - silent-failure-hunter
  - comment-analyzer
summary:
  total: 8
  p1: 0
  p2: 0
  p3: 8
  pending: 0
  ready: 0
  skipped: 2
  applied: 5
  deferred: 1
  completed: 0
agents_skipped:
  - agent: security-sentinel
    rule: "headless, no cepa.local.md: CI if-conditions and control docstrings only, no auth/secret/PHI surface"
  - agent: performance-oracle
    rule: "headless, no cepa.local.md: no runtime code"
  - agent: python-reviewer
    rule: "headless, no cepa.local.md: Python edits are one string literal and docstrings"
  - agent: data-integrity-guardian
    rule: "no migrations or data"
  - agent: schema-drift-detector
    rule: "no models, migrations, serializers, forms, or admin"
  - agent: frontend-reviewer
    rule: "no templates/JS/CSS in diff"
  - agent: deployment-verifier
    rule: "no config/deps/Docker/env/migration files in the deploy path; CI-only change"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: false
    reason: "diff under 300 changed lines; no payment/auth/PHI/migration paths"
  - agent: reliability-reviewer
    dispatched: true
    signal: "CI cancellation and step-timeout semantics"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md exist; memory/tasks.d shards touch the diff"
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier skipped: CI workflows and repo tooling only, no plugin content"
  conditions: []
detection_signals:
  matched_docs: 0
  docs_with_detection: 0
  signals_passed: 0
  sources: []
  backfill_candidates: []
  suspect_bullets: 0
  corpus: present
learnings_research: "skipped — no cepa.local.md; orchestrator grep of docs/solutions for cancelled()/always() matched no doc (cepa:task Phase 2.1 same probe)"
---

# Review Findings — 2026-11-29 09:35 (PR #167, b530783)

Missing config: this repo has no `cepa.local.md`; the roster was inferred
(headless rule). Live proof of the fix is in the PR body and the residual
shard (runs 46247304325 cancelled, 46247351746 started).

## Findings

### 1
- status: applied
- severity: P3
- agent: architecture-reviewer, previous-comments-reviewer, silent-failure-hunter
- category: Comment accuracy
- confidence: 85
- action_class: corroborated
- file: scripts/check-orca-nudge-controls.sh
- lines: 1019-1101
- title: "refuse always()" reads as a separate leg; the always() plant shares the existing leg

**Problem:**
`wf_problems()` only requires the exact `if: ${{ !cancelled() }}` line; it has
no `always()`-specific test. The header, docstrings and shard note said the
controls "refuse `always()`", which reads as a distinct leg. The new "with if:
always()" plant is killed by the same leg as the "without" plant. Same in
scripts/check-orca-lane-controls.sh.

**Fix:**
Applied: wording now says the controls require exactly that line, so
`always()` or any other form fails; the plant comment says it shares the leg
and pins the one form that used to pass. No leg added, so the per-leg rule in
CLAUDE.md is unaffected.

### 2
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Comment accuracy
- confidence: 85
- action_class: mechanical
- file: .github/workflows/residual-integrity.yml
- lines: 80-82
- title: garbled header sentence ("and not no `if:` ... and fails")

**Problem:**
"`!cancelled()` and not no `if:`: it still runs the shard if a step is ever
added before it and fails." is ungrammatical and ambiguous.

**Fix:**
Applied: "Not a bare step with no `if:` either: `!cancelled()` still runs the
shard when a step added before it has failed."

### 3
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Count drift
- confidence: 70
- action_class: mechanical
- file: memory/tasks.d/2026-11-29-fix-matrix-shard-cancel.md
- lines: 3-4
- title: shard ranges and step counts in the residual prose drift

**Problem:**
"orca-lane-1..3, orca-nudge-1..6" and "model-pins.yml (3 steps)" restate
counts that change by design.

**Fix:**
Applied: "every orca-lane-* and orca-nudge-* shard job" and "model-pins.yml
(every later step)".

### 4
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Evidence
- confidence: 55
- action_class: mechanical
- file: memory/tasks.d/2026-11-29-fix-matrix-shard-cancel.md
- lines: 16-22
- title: cancel mechanism stated as fact without its evidence

**Problem:**
The note stated GitHub's re-evaluation behaviour as fact; the PR's evidence is
the observed runs.

**Fix:**
Applied: the note now cites the observed runs with times and the probe
(`gh run view <id> --json status,conclusion,jobs`).

### 5
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Comment accuracy
- confidence: 40
- action_class: mechanical
- file: .github/workflows/model-pins.yml
- lines: 98-101
- title: "CLAUDE.md" pointer names no section

**Problem:**
The new comments in anchor-counts.yml, model-pins.yml and writeback-gap.yml
point at CLAUDE.md with no section.

**Fix:**
Applied: "CLAUDE.md Conventions".

### 6
- status: deferred
- severity: P3
- agent: silent-failure-hunter
- category: Control coverage
- confidence: 70
- action_class: judgment
- file: .github/workflows/model-pins.yml
- lines: 109-134
- title: no control pins `!cancelled()` on the non-shard workflows' later steps

**Problem:**
anchor-counts.yml, model-pins.yml and writeback-gap.yml carry the form only
in comments. A revert to `always()` or a dropped `if:` passes CI. A dropped
`if:` makes a red policy step skip its controls; nothing reads green.

**Fix:**
Deferred to memory/tasks.d/2026-11-29-fix-matrix-shard-cancel.md: add a
workflow-form leg to each existing `check-*-controls.sh` if wanted. Out of
L117's scope; check-model-pins*.sh is also held by open PR #166.

### 7
- status: skipped
- severity: P3
- agent: silent-failure-hunter
- category: Consistency
- confidence: 85
- action_class: judgment
- file: .github/workflows/mutation-sweep.yml
- lines: 191-194
- title: mutation-sweep.yml keeps always()

**Problem:**
Two `always()` remain in mutation-sweep.yml.

**Fix:**
None: schedule/dispatch only with `cancel-in-progress: false`, and lines 191
and 257 already carry the comments the finding asked for. Verdict: no change.

### 8
- status: skipped
- severity: P3
- agent: previous-comments-reviewer, architecture-reviewer
- category: Tracking
- confidence: 60
- action_class: judgment
- file: memory/tasks.d/2026-10-02-punch-list.md
- lines: 3484-3487
- title: L117 still `status: pending` in the punch list

**Problem:**
The punch-list entry is not flipped in this PR.

**Fix:**
None here: coord@main is the punch list's only writer and flips L117 at
merge. Verdict: owned elsewhere.

---

**Summary:** 8 findings (0 P1, 0 P2, 8 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
