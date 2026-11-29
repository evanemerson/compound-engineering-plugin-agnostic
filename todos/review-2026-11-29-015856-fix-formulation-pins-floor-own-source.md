---
date: 2026-11-29T01:58:56
scope: fix/formulation/pins-floor-own-source
branch: fix/formulation/pins-floor-own-source
pr: 166
head: dd4b8918c73ce1963b3bfcd7b1965fbf66ccb03b
agents:
  - adversarial-reviewer
  - previous-comments-reviewer
  - silent-failure-hunter
  - comment-analyzer
summary:
  total: 12
  p1: 0
  p2: 3
  p3: 9
  pending: 0
  ready: 0
  skipped: 2
  applied: 8
  deferred: 2
  completed: 0
agents_skipped:
  - agent: security-sentinel
    rule: "no auth, payment or PHI surface; repo-local checker shell only"
  - agent: performance-oracle
    rule: "no ORM, queries or frontend; checker runtime measured by adversarial-reviewer"
  - agent: python-reviewer
    rule: "no Python in the diff"
  - agent: architecture-reviewer
    rule: "one leg inside one script; no module boundary changes"
  - agent: data-integrity-guardian
    rule: "no migrations or data"
  - agent: schema-drift-detector
    rule: "no models, migrations, serializers, forms or admin"
  - agent: frontend-reviewer
    rule: "no templates/JS/CSS in diff"
  - agent: deployment-verifier
    rule: "no config, dependencies, Docker, env or migration files"
  - agent: pr-test-analyzer
    rule: "the controls and mutants are the tests; adversarial-reviewer traced each control-to-mutant claim"
  - agent: type-design-analyzer
    rule: "no new types"
  - agent: code-simplifier
    rule: "not dispatched to keep the run small"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: true
    signal: "diff over 300 changed lines"
  - agent: reliability-reviewer
    dispatched: false
    reason: "signal absent: no queue, webhook, transaction or network code"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md exist; shards touch check-model-pins.sh"
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier skipped: no config, dependency, env or migration files"
  conditions: []
detection_signals:
  matched_docs: 0
  docs_with_detection: 0
  signals_passed: 0
  sources: []
  backfill_candidates: []
  suspect_bullets: 0
  corpus: not-consulted
learnings_research: "skipped — not dispatched on this run (no cepa.local.md; headless inferred roster); prior decisions checked by previous-comments-reviewer instead"
---

# Review — PR #166 (L111, leg 4's floor and the checker's own source)

No cepa.local.md in this repo: the roster was inferred from the diff (headless).

### 1
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: Correctness
- confidence: 90
- action_class: judgment
- file: scripts/check-model-pins.sh
- lines: 484-497
- title: The floor was still met by the checker's sibling tooling in scripts/

**Problem:**
The first cut excluded only scripts/check-model-pins.sh. With every section
sign stripped from plugins, .github, CLAUDE.md and README.md, the checker
still printed 57 pairs (37 outside the checker) and 0 MISS: the controls,
the registry and the sibling checkers met the floor.

**Fix:**
Applied: `CITE_FLOOR_SKIP='scripts'` keeps the whole tooling root out of the
floor rows; its citations are still resolved. Control 29b now keeps all of
scripts/ and strips the rest (1 MISS). Mutant `l4-floor-skip`.

### 2
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: Silent failure
- confidence: 70
- action_class: mechanical
- file: scripts/check-model-pins.sh
- lines: 494
- title: A CITE_SELF path that stopped matching made the exclusion inert with no MISS

**Problem:**
`-ef` against a moved or missing path is false, so the floor would again be
met by the checker's own header with no message.

**Fix:**
Applied by finding 1: the exclusion is a root name. A renamed root is
already the "does not exist" MISS, and a root dropped from CITE_ROOTS is no
longer scanned at all.

### 3
- status: deferred
- severity: P2
- agent: previous-comments-reviewer
- category: Tracking
- confidence: 85
- action_class: mechanical
- file: memory/tasks.d/2026-10-02-punch-list.md
- lines: 3345-3352
- title: Punch-list L111 is still status pending

**Problem:**
The source shard line is flipped; the punch-list item is not.

**Fix:**
Deferred: coord@main is the only writer of the punch list. Recorded in
memory/tasks.d/2026-11-29-fix-formulation-pins-floor-own-source.md and in
the Handoff block.

### 4
- status: applied
- severity: P3
- agent: adversarial-reviewer
- category: Performance
- confidence: 85
- action_class: mechanical
- file: scripts/check-model-pins.sh
- lines: 752-761
- title: Every match was parsed twice, about 55% more checker runtime

**Problem:**
cite_pairs_of ran on floor_raw and again on cite_raw (2.23 s to 3.44 s),
multiplied across 110 controls and every sweep mutant.

**Fix:**
Applied: parse floor_raw, then only `comm -23` of cite_raw against it, and
take the union. Same 213 pairs; 2.3 s.

### 5
- status: applied
- severity: P3
- agent: silent-failure-hunter, adversarial-reviewer
- category: Test integrity
- confidence: 85
- action_class: corroborated
- file: scripts/check-model-pins-controls.sh
- lines: 772-783
- title: 29b's post-assertion could pass on a failed walk

**Problem:**
`xargs -r` skipped CLAUDE.md and README.md on an empty list, and the find and
grep exit codes were dropped.

**Fix:**
Applied: walk status captured, `scannable_gone` with a grep predicate, and
the two root docs checked for grep exit 1 on their own.

### 6
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Documentation
- confidence: 90
- action_class: mechanical
- file: scripts/check-model-pins-controls.sh
- lines: 293
- title: Control 29's why-string said its pattern ends in the dash

**Problem:**
The pattern runs past the dash into "a scan".

**Fix:**
Applied: reworded in the why-string and the shard.

### 7
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Documentation
- confidence: 70
- action_class: mechanical
- file: memory/tasks.d/2026-11-29-fix-formulation-pins-floor-own-source.md
- lines: 3-12
- title: The before-probe named a tree that has no control 29b

**Problem:**
29b does not exist on e45d32b, so the probe could not be re-run as written.

**Fix:**
Applied: the shard says the probe ran on this branch's first commit with the
e45d32b checker, and gives the review's command for the second measurement.

### 8
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Documentation
- confidence: 85
- action_class: mechanical
- file: memory/tasks.d/2026-11-29-fix-formulation-pins-floor-own-source.md
- lines: 30-32
- title: The 213/203 count had no command beside it

**Problem:**
A count that justifies a change must show its probe (repo CLAUDE.md).

**Fix:**
Applied: the shard gives the command and the new 213/189 split.

### 9
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Tracking
- confidence: 70
- action_class: mechanical
- file: memory/tasks.d/2026-08-03-fix-hang-path-executable-guard.md
- lines: 139
- title: The source line said CLOSED while the PR was open

**Problem:**
"CLOSED" read as landed before merge.

**Fix:**
Applied: "CLOSED by PR #166 once merged", and the floor description updated
to the tooling root.

### 10
- status: skipped
- severity: P3
- agent: silent-failure-hunter
- category: Maintainability
- confidence: 50
- action_class: judgment
- file: scripts/check-model-pins.sh
- lines: 705-761
- title: cite_pairs_of communicates through globals, so call order is load-bearing

**Problem:**
The function sets the global cite_pairs and leaks loop variables.

**Fix:**
Skipped: the floor call's result is copied to floor_pairs on the next line,
and the final cite_pairs is rebuilt as the union, so a reorder breaks loudly
(the 0-MISS baseline and controls 1-5 depend on it). The loop's globals were
globals before this PR.

### 11
- status: skipped
- severity: P3
- agent: silent-failure-hunter
- category: Silent failure
- confidence: 60
- action_class: judgment
- file: scripts/check-model-pins.sh
- lines: 799-806
- title: Both floor arms are skipped when no skill file is found

**Problem:**
The new arm inherits the `skill_files -gt 0` gate.

**Fix:**
Skipped: pre-existing and deliberate; zero skill files is its own MISS,
pinned by mutant l4-skillfiles-zero and control 38.

### 12
- status: deferred
- severity: P3
- agent: previous-comments-reviewer
- category: Tracking
- confidence: 40
- action_class: judgment
- file: memory/tasks.d/2026-08-03-fix-hang-path-executable-guard.md
- lines: 148-170
- title: Open P3 items cite check-model-pins-controls.sh by line number

**Problem:**
This PR moved those lines; the refs may already have drifted.

**Fix:**
Deferred to memory/tasks.d/2026-11-29-fix-formulation-pins-floor-own-source.md.

---

**Summary:** 12 findings (0 P1, 3 P2, 9 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
