---
date: 2026-11-28T07:56:34
scope: pr:157
branch: test/matrix/block-select-check
agents:
  - learnings-researcher
  - adversarial-reviewer
  - python-reviewer
  - previous-comments-reviewer
  - pr-test-analyzer
  - silent-failure-hunter
  - comment-analyzer
summary:
  total: 12
  p1: 0
  p2: 3
  p3: 9
  pending: 0
  ready: 0
  skipped: 1
  applied: 9
  deferred: 2
  completed: 0
learnings_research: "ok — briefing from docs/solutions/ (2 docs), CLAUDE.md, memory/tasks.d/"
detection_signals:
  corpus: consulted
  signals: 5
  source_docs: 2
  backfill_candidates: 0
  suspect_bullets: 0
config: "no cepa.local.md in this repo; stack inferred (bash scripts with embedded python test harnesses)"
agents_skipped:
  - security-sentinel: "domain absent: test harness only, no auth, secrets or user input"
  - performance-oracle: "domain absent: no app code or queries"
  - data-integrity-guardian: "domain absent: no migrations or data"
  - schema-drift-detector: "domain absent: no models, migrations or serializers"
  - frontend-reviewer: "domain absent: no templates, JS or CSS"
  - deployment-verifier: "domain absent: no config, dependency, Docker or env change; nothing deploys"
  - architecture-reviewer: "domain absent: no module boundaries; a test harness and its controls"
conditional_dispatch:
  adversarial-reviewer: {dispatched: true, signal: "353 changed diff lines (300+)"}
  reliability-reviewer: {dispatched: false, reason: "signal absent: no task-queue, webhook, transaction or network code"}
  previous-comments-reviewer: {dispatched: true, signal: "todos/review-*.md exist; the PR closes punch-list L56 and #150 finding 12"}
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier skipped by domain rule; nothing deploys from this repo"
agent_worktrees: "none — no dispatch ran isolated (git worktree list unchanged against the snapshot)"
---

# Review Findings — 2026-11-28 07:56

## Findings

### 1
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: Test validity
- confidence: 90
- action_class: judgment
- file: scripts/check-orca-nudge.sh
- lines: fill2 (RULE2BLOCK)
- title: RULE2BLOCK's all-or-nothing fill is a second selector the select mode cannot see

**Problem:**
`fill2` filled placeholders only when `len(h2) == 3`. Mutant
`rule2-no-confirm-line` drops one line, so `<cli>` stayed unfilled and all
five behaviour cases failed on "the cli is not a plain command name". That
is the L56 class (killed by a lost fill, not by behaviour), and select mode
reported the mutant as unchanged.

**Fix:**
Applied: `fill2` fills each field line by its key. The mutant's kill set is
re-derived from a run: `RULE2BLOCK heredoc holds the cli, run and confirm
field lines` and `RULE2BLOCK with run and confirm lines re-binds` (was six
cases). The header states that fills are per field and that select mode does
not model them; that gap is filed (finding 10). Applied as a judgment
finding because it is the invariant the PR claims to enforce.

### 2
- status: applied
- severity: P2
- agent: pr-test-analyzer, python-reviewer
- category: Test coverage
- confidence: 90
- action_class: corroborated
- file: scripts/check-orca-nudge.sh
- lines: HEREDOC_RE; BLOCK leg
- title: A lost `|| true` on rule 1's block was no longer pinned

**Problem:**
The old BLOCK regex required `|| true` (a selector pin, by accident). The
tolerant HEREDOC_RE dropped it, and no BLOCK case or mutant replaced it: a
probe that removes `|| true` gave 0 MISS.

**Fix:**
Applied: the field case runs under `bash -e`, as an agent runs the block, and
a new case `BLOCK a refused send still exits 0 under bash -e` checks rc 0.
New SKILL_MUTANT `block-no-or-true` is killed by exactly that case.

### 3
- status: applied
- severity: P2
- agent: previous-comments-reviewer
- category: Continuity
- confidence: 90
- action_class: mechanical
- file: todos/review-2026-11-27-213311-docs-matrix-shard-flip-and-block-select-rules.md
- lines: "### 12"
- title: #150 finding 12 stayed deferred although this PR applies it

**Problem:**
The PR moves the rule text into the checker header, which is finding 12's
fix, but the finding and its summary counters were unchanged.

**Fix:**
Applied: finding 12 is `applied` with a note, and the counters are 10 applied,
2 deferred.

### 4
- status: applied
- severity: P3
- agent: adversarial-reviewer, pr-test-analyzer, python-reviewer, silent-failure-hunter
- category: Test validity
- confidence: 70
- action_class: corroborated
- file: scripts/check-orca-nudge.sh
- lines: BLOCK field case
- title: The field case shared the hostile case's mark and could pass vacuously

**Problem:**
It reused `block-ran`, so a future kill of the first case also reddened it.
Nothing asserted that the hostile value reached the block, so a lost
`<session>` placeholder made it pass for the wrong reason.

**Fix:**
Applied: own mark file `block-field-ran`, and the case asserts the hostile
value is in the filled block.

### 5
- status: applied
- severity: P3
- agent: silent-failure-hunter, python-reviewer
- category: Error handling
- confidence: 85
- action_class: corroborated
- file: scripts/check-orca-nudge-controls.sh
- lines: selects()
- title: A select-mode timeout aborted the controls with a traceback

**Problem:**
`selects()` had no except, unlike `run_mutant`, so a TimeoutExpired ended the
run with no MISS line and no summary.

**Fix:**
Applied: it catches `(SubprocessError, OSError)` and returns a non-zero rc,
which every caller reports as a MISS.

### 6
- status: applied
- severity: P3
- agent: adversarial-reviewer, pr-test-analyzer, comment-analyzer
- category: Test coverage
- confidence: 75
- action_class: corroborated
- file: scripts/check-orca-nudge-controls.sh
- lines: SEL_PLANTS
- title: No plant edited RULE2BLOCK's heredoc gate

**Problem:**
Only BLOCK's gate had a plant, so a RULE2BLOCK gate that stopped reporting
would stay green.

**Fix:**
Applied: plant `the RULE2BLOCK heredoc gate edited`, which must change only
RULE2BLOCK. The header now says "needle, gate and second-block edits".

### 7
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Comment accuracy
- confidence: 70
- action_class: mechanical
- file: scripts/check-orca-nudge.sh
- lines: SELECTORS comment; BLOCK leg comment
- title: Two comments pointed at the wrong place

**Problem:**
"SELECTORS below, and the header rule" (the rule is in the controls' header)
and "top of the script" (it is defined after the LEGS check).

**Fix:**
Applied: both comments name the real places.

### 8
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Citation
- confidence: 55
- action_class: judgment
- file: scripts/check-orca-nudge-controls.sh
- lines: SELECTORS header
- title: Instance list restated counts that drift

**Problem:**
The header said "three in PR #116" and the shard said "five planted edits".

**Fix:**
Applied: both counts dropped. The header owns the instances and names the
shard for the probe.

### 9
- status: applied
- severity: P3
- agent: python-reviewer
- category: Diagnostics
- confidence: 60
- action_class: mechanical
- file: scripts/check-orca-nudge.sh
- lines: BLOCK heredoc case
- title: The BLOCK heredoc MISS did not say the quote was lost

**Problem:**
The quote check failed with a normal-looking field list.

**Fix:**
Applied: the MISS line prints the delimiter quote.

### 10
- status: deferred
- severity: P3
- agent: silent-failure-hunter, adversarial-reviewer
- category: Test validity
- confidence: 60
- action_class: judgment
- file: scripts/check-orca-nudge.sh
- lines: fill2, fill8
- title: Select mode does not model a leg's fills

**Problem:**
`fill8`'s Run-line regex and every placeholder replace are text a leg needs
before its cases mean anything, and the selector control cannot see them.
They are per field now, so a dropped field changes only its own cases, but
this holds by reading alone.

**Fix:**
Deferred: memory/tasks.d/2026-11-28-test-matrix-block-select-check.md.

### 11
- status: deferred
- severity: P3
- agent: silent-failure-hunter
- category: Silent failure
- confidence: 55
- action_class: judgment
- file: scripts/check-orca-nudge.sh
- lines: LEGS == "select"
- title: A leaked CEPA_NUDGE_CHECK_LEGS=select turns the check green with no case run

**Problem:**
Before this PR an unknown value was a MISS; `select` now exits 0.

**Fix:**
Deferred: memory/tasks.d/2026-11-28-test-matrix-block-select-check.md.

### 12
- status: skipped
- severity: P3
- agent: silent-failure-hunter
- category: Cost
- confidence: 40
- action_class: judgment
- file: scripts/check-orca-nudge-controls.sh
- lines: SKILL_ALL loop
- title: The selector loop runs in every shard

**Problem:**
Redundant cost across 32 shards.

**Fix:**
Skipped: deliberate and stated in the comment. It is about 20 short runs per
shard, and a selector failure is then never one shard's alone.

---

**Summary:** 12 findings (0 P1, 3 P2, 9 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
