---
date: 2026-11-29T01:03:47
scope: fix/matrix/memory-only-main-push
branch: main
agents:
  - learnings-researcher
  - adversarial-reviewer
  - security-sentinel
  - silent-failure-hunter
  - previous-comments-reviewer
  - comment-analyzer
summary:
  total: 11
  p1: 0
  p2: 3
  p3: 8
  pending: 0
  ready: 0
  skipped: 3
  applied: 7
  deferred: 1
  completed: 0
agents_skipped:
  - agent: python-reviewer
    rule: "no cepa.local.md; diff has no Python (workflow YAML + bash + markdown)"
  - agent: performance-oracle
    rule: "no cepa.local.md; no ORM, query or frontend code in the diff"
  - agent: data-integrity-guardian
    rule: "no cepa.local.md; no migrations or data writes"
  - agent: schema-drift-detector
    rule: "roster skip rule: no models, migrations, serializers, forms or admin"
  - agent: frontend-reviewer
    rule: "roster skip rule: no templates, JS/CSS or frontend components"
  - agent: architecture-reviewer
    rule: "no cepa.local.md; one workflow file, no module boundaries; adversarial and silent-failure cover the CI logic"
  - agent: deployment-verifier
    rule: "nothing deploys from this repo; CI-only change"
  - agent: pr-test-analyzer
    rule: "tests are run: block extractions recorded in the PR body; silent-failure-hunter covered the bash"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: true
    signal: "CI gate that decides which required checks run (skip-as-pass risk)"
  - agent: reliability-reviewer
    dispatched: false
    reason: "no queue, webhook, transaction or lock code; the gate's API calls were covered by adversarial-reviewer"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md files exist; PR #162's review touched this file"
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier skipped: nothing deploys from this repo"
  conditions: []
detection_signals:
  matched_docs: 1
  docs_with_detection: 1
  signals_passed: 2
  sources:
    - docs/solutions/logic-errors/a-shard-line-is-flipped-in-the-commit-that-closes-its-item.md
  backfill_candidates: []
  suspect_bullets: 0
  corpus: present
learnings_research: "ok"
---

# Review Findings — 2026-11-29 01:03 (PR #165, head 599cea1)

No `cepa.local.md` in this repo: the headless run inferred the roster from the diff.

## Findings

### 1
- status: applied
- severity: P2
- agent: adversarial-reviewer, previous-comments-reviewer, comment-analyzer
- category: Skipped check reads as pass
- confidence: 70
- action_class: corroborated
- file: .github/workflows/residual-integrity-main.yml
- lines: 76-80
- title: A light run trusts the parent commit's result without checking it exists or is green

**Problem:**
A code merge M starts the full matrix; a memory-only push B lands a minute later and runs `light`, green in minutes. If M's run then goes red, is cancelled, or never ran (`[skip ci]`), HEAD (B) shows a green run and no run on HEAD covered M's code. Before this PR, B's full run covered it.

**Fix:**
Applied: a new `parent` job (API only, `actions: read`, no checkout) waits for the parent commit's push run of residual-integrity-main.yml and sets `ok=yes` only when it concluded `success`. `light` needs `ok == 'yes'`; `full` runs when it is anything else. Transitive: a green light run means its parent's run was green. Tested with stubbed `gh`/`sleep`: success, wait-then-success, failure, cancelled, none, API error, late-appearing run, bad `before`.

### 2
- status: applied
- severity: P2
- agent: comment-analyzer
- category: Stale comment
- confidence: 85
- action_class: mechanical
- file: .github/workflows/residual-integrity-main.yml
- lines: 9-12
- title: Header still says the full matrix runs unless the tree was tested, and that a crashed gate always runs full

**Problem:**
Both sentences were false once a memory-only push could take the light path.

**Fix:**
Applied: both header sentences now name the memory-only exception and the `scope`/`parent` conditions.

### 3
- status: applied
- severity: P2
- agent: comment-analyzer
- category: Stale comment
- confidence: 80
- action_class: mechanical
- file: .github/workflows/residual-integrity-main.yml
- lines: 30-33
- title: "This is not a path filter" no longer holds for the whole workflow

**Problem:**
`scope` classifies by changed paths, so the memory-only path is a path filter in effect.

**Fix:**
Applied: the paragraph says the tested-tree skip is not a path filter, and names the memory-only push as the one path-based exception with its safeguards.

### 4
- status: applied
- severity: P3
- agent: silent-failure-hunter, adversarial-reviewer
- category: Drift guard
- confidence: 85
- action_class: corroborated
- file: .github/workflows/residual-integrity-main.yml
- lines: 229-231
- title: The report's grep matched commented-out run lines

**Problem:**
`grep -oE 'run: bash scripts/…'` matched `# run: bash scripts/x.sh`, so a commented-out light step still printed `RUN`, and a quoted check in a comment kept it in the full set.

**Fix:**
Applied: the pattern is anchored to a whole step line (`^[[:space:]]*(- )?run: bash scripts/….sh[ --shard I/N][[:space:]]*$`). Tested: a commented-out light step drops from 2 RUN lines to 1.

### 5
- status: deferred
- severity: P3
- agent: silent-failure-hunter, previous-comments-reviewer
- category: Drift guard
- confidence: 70
- action_class: corroborated
- file: .github/workflows/residual-integrity-main.yml
- lines: 221-245
- title: The light set is kept by hand and the report sees only single-line bash steps

**Problem:**
A new check that reads memory/, or one written as a multi-line or `python3` step, is neither RUN nor SKIPPED and is not caught by the drift guard.

**Fix:**
Deferred to memory/tasks.d/2026-11-29-fix-matrix-memory-only-main-push.md (P3). The comment now states the scope of the report. A real gate needs the three-tree probe in CI.

### 6
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Count claim
- confidence: 90
- action_class: mechanical
- file: memory/tasks.d/2026-11-29-fix-matrix-memory-only-main-push.md
- lines: 7-17
- title: "35 of 53 on e45d32b" does not hold on e45d32b

**Problem:**
The probe used `--since='7 days ago'` against `origin/main` after one more commit landed. On e45d32b the count is 34 of 52.

**Fix:**
Applied: shard and workflow header now pin `e45d32b`, `--since=2026-11-22T00:00:00Z` and `--no-renames`, and say 34 of 52 (re-run).

### 7
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Stale comment
- confidence: 65
- action_class: mechanical
- file: .github/workflows/residual-integrity-main.yml
- lines: 221-224
- title: "The report cannot drift" overstated

**Problem:**
Only the RUN list is derived from the steps; the report cannot prove every memory-reading check is in the light set.

**Fix:**
Applied: the comment says the RUN list cannot drift, and the header says it cannot see a new memory-reading check.

### 8
- status: applied
- severity: P3
- agent: previous-comments-reviewer
- category: Shard prose
- confidence: 85
- action_class: mechanical
- file: memory/tasks.d/2026-11-28-fix-matrix-ci-queue-waste.md
- lines: 41-49
- title: The flipped L116 line kept its old "Not built … Decision for coord@main" tail

**Problem:**
The closed line still said the light mode was not built and named the findings-file and fenced-block checks as memory readers, which the new probe disproved.

**Fix:**
Applied: the line now says DONE in PR #165 and points at the new shard's evidence.

### 9
- status: skipped
- severity: P3
- agent: previous-comments-reviewer
- category: Punch list
- confidence: 70
- action_class: judgment
- file: memory/tasks.d/2026-10-02-punch-list.md
- lines: 3456-3458
- title: L116 still reads status pending

**Problem:**
The punch-list item is not closed by this PR.

**Fix:**
Skipped: coord@main is the only writer of the punch list and closes L116 after merge. The shard line that tracks L116 is flipped here, as CLAUDE.md requires.

### 10
- status: skipped
- severity: P3
- agent: security-sentinel
- category: Workflow command injection
- confidence: 50
- action_class: judgment
- file: .github/workflows/residual-integrity-main.yml
- lines: 196-198
- title: A path with a newline could forge a workflow command line

**Problem:**
`full_because` prints a path from `git diff`.

**Fix:**
Skipped: git C-quotes any path holding a newline, quote or tab, so the printed line stays one line beginning with `scope:` (adversarial-reviewer traced it). Only a writer can commit such a path, and no secret is in the job.

### 11
- status: skipped
- severity: P3
- agent: security-sentinel
- category: Trust model
- confidence: 60
- action_class: judgment
- file: .github/workflows/residual-integrity-main.yml
- lines: 196-198
- title: A symlink under memory/ pointing outside takes the light path

**Problem:**
`case memory/*` classifies by path, not by target.

**Fix:**
Skipped: only a writer can commit it, a writer can already push to main and edit the checks (the header's TRUST paragraph), and the light job reads it only as data.

---

**Summary:** 11 findings (0 P1, 3 P2, 8 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
