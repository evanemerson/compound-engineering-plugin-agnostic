---
date: 2026-11-29T15:28:35
scope: pr:#168
branch: fix/optimization/health-p3-batch
agents:
  - learnings-researcher
  - security-sentinel
  - architecture-reviewer
  - silent-failure-hunter
  - adversarial-reviewer
  - reliability-reviewer
  - previous-comments-reviewer
config: "cepa.local.md in the main checkout (none in this worktree): Active roster security-sentinel, architecture-reviewer, silent-failure-hunter; scope PR #168 head b285f99"
agents_skipped:
  - agent: python-reviewer
    reason: "not rostered in cepa.local.md (no Python app)"
  - agent: performance-oracle
    reason: "not rostered in cepa.local.md"
  - agent: data-integrity-guardian
    reason: "not rostered in cepa.local.md"
  - agent: schema-drift-detector
    reason: "not rostered in cepa.local.md"
  - agent: frontend-reviewer
    reason: "not rostered in cepa.local.md"
  - agent: deployment-verifier
    reason: "not rostered in cepa.local.md — nothing deploys from this repo"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: true
    signal: "diff is about 870 lines"
  - agent: reliability-reviewer
    dispatched: true
    signal: "bounded Orca CLI calls with timeouts; concurrent writers to the alert and ack directories"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md exist; residual shards track the closed findings"
agents_failed: []
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier not rostered — nothing deploys from this repo"
  conditions: []
detection_signals:
  passed: 0
  source_docs: 0
  backfill_candidates: 0
  suspect_bullets: 0
  corpus: "no docs/solutions/ in this checkout; the researcher relayed CLAUDE.md rules instead"
brain:
  status: available
  pre_step: "ok — 1 recall, 0 args skipped, 0 suspect stripped, 0 non-participant dropped (participant manifest not found; hits provenance-labeled, none relevant)"
  suspect_stripped: 0
summary:
  total: 11
  p1: 0
  p2: 0
  p3: 11
  pending: 0
  ready: 0
  skipped: 0
  applied: 8
  deferred: 3
  completed: 0
---

# Review Findings — 2026-11-29 15:28 — PR #168 `health-p3-batch`

### 1
- status: applied
- severity: P3
- agent: previous-comments-reviewer, architecture-reviewer
- category: process
- confidence: 92
- action_class: corroborated
- file: memory/tasks.d/2026-10-31-feat-roles-orca-failure-alerts.md
- lines: 12, 14, 15, 20, 22, 23
- title: Older shard lines that track the closed findings were not flipped

**Problem:**
Six lines of the feat-roles shard (214500 #21 #23 #24 #29 #31 #32) and line 14 of `2026-10-31-refactor-roles-send-block-stdin.md` (230000 #7) were still open. This breaks the repo rule "Flip the shard line in the commit that closes its item".

**Fix:**
Each line is marked **Closed** 2026-11-29 (L53, PR #168). Line 14 is ticked.

### 2
- status: applied
- severity: P3
- agent: architecture-reviewer, adversarial-reviewer
- category: correctness
- confidence: 85
- action_class: corroborated
- file: plugins/cepa/scripts/orca-health.sh
- lines: worker-list reader, settled.append
- title: An outcome outside OUTCOMES was read as settled for DEAD ACKS

**Problem:**
The header says an unknown outcome is "never read as settled". The list step still put it in `settled.ids`, so its `stale:` markers were pruned.

**Fix:**
An outcome outside KNOWN skips `settled`. Case: `HEALTH DEAD ACKS a stale key of an unknown outcome is kept`. Mutant: `health-unknown-outcome-settled`.

### 3
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: silent-failure
- confidence: 45
- action_class: mechanical
- file: plugins/cepa/scripts/orca-health.sh
- lines: rank
- title: An `unexpected` copy ranked with a settled one across two pages

**Problem:**
A dispatch read `succeeded` on page 1 and `unexpected` on page 2 kept the first copy, so the alert was lost.

**Fix:**
`unexpected` ranks 2, like `failed`. Case: `HEALTH a row succeeded on page 1 and unexpected on page 2 alerts`. Mutant: `health-unexpected-rank-low`.

### 4
- status: applied
- severity: P3
- agent: reliability-reviewer
- category: reliability
- confidence: 70
- action_class: mechanical
- file: plugins/cepa/scripts/orca-health.sh
- lines: dead(), STALE branch
- title: DEAD ACKS pruned stale keys against a heartbeat ahead of the clock

**Problem:**
While THE CLOCK alerts, a heartbeat ahead of `now` was used as a floor. This pruned acks that match again once the clock is fixed.

**Fix:**
The floor half of the rule is off while `lead > CLOCK_AHEAD`. Case: `HEALTH DEAD ACKS no stale key is pruned while the clock alerts`. Mutant: `health-dead-stale-clock-ungated`.

### 5
- status: applied
- severity: P3
- agent: reliability-reviewer, silent-failure-hunter
- category: reliability
- confidence: 60
- action_class: corroborated
- file: plugins/cepa/scripts/orca-health.sh
- lines: dead(), FILED branch
- title: A FILED marker was judged against the start-of-run alert listing

**Problem:**
The reviewer rated this P2: a concurrent ack could be pruned. The trace shows the race is not reachable. A marker in this run's ack snapshot was written after its alert file existed, and the alert listing comes later. The check still relied on an older snapshot than it needed.

**Fix:**
The rule now checks `os.path.lexists` on the alert file at prune time. The listing test is gone. Mutants `health-dead-file-off` and `health-dead-file-unguarded` were re-anchored, and their kill sets are unchanged.

### 6
- status: applied
- severity: P3
- agent: security-sentinel
- category: security
- confidence: 70
- action_class: mechanical
- file: plugins/cepa/scripts/orca-health.sh
- lines: own_dir callers
- title: The reader checked only the last component of the ack directory

**Problem:**
A symlinked `acked/` passed the shape check whenever its target held a `<wt>` directory this user owned. DEAD ACKS could then unlink markers there. The ack path already checks `acked/` itself.

**Fix:**
`acked_ok` checks the `acked/` parent too, and `shared_ok` requires it. Cases: `HEALTH a symlinked acked parent is unreadable` and `HEALTH a symlinked acked parent is not pruned`. Mutant: `health-acked-parent-unchecked`.

### 7
- status: applied
- severity: P3
- agent: architecture-reviewer
- category: architecture
- confidence: 60
- action_class: judgment
- file: plugins/cepa/scripts/orca-health.sh
- lines: list step argv
- title: The list step derived two output paths by slicing another argument

**Problem:**
`sys.argv[2][:-len("capped")] + "outcomes"` tied the two file names to the name `capped`. A rename would write to a wrong path with no error, and `worker-outcome` would never fire.

**Fix:**
`outcomes` and `settled.ids` are passed as their own arguments, as `failed.ids` already was.

### 8
- status: deferred
- severity: P3
- agent: security-sentinel, architecture-reviewer
- category: security
- confidence: 60
- action_class: judgment
- file: plugins/cepa/scripts/orca-health.sh
- lines: alert file read
- title: TOCTOU between the lstat check and the open of an alert file

**Problem:**
In an alert directory other users can write, a swap to a FIFO between `lstat` and `open` blocks the read. This is outside the default threat model.

**Fix:**
Use `os.open(O_NOFOLLOW | O_NONBLOCK)` with `fstat`. This needs a FIFO-with-writer fixture first, or the S_ISREG mutant has no case that can kill it. Recorded in `memory/tasks.d/2026-11-29-fix-optimization-health-p3-batch.md`.

### 9
- status: deferred
- severity: P3
- agent: security-sentinel
- category: security
- confidence: 40
- action_class: judgment
- file: plugins/cepa/scripts/orca-health.sh
- lines: REASONS, is not on PATH
- title: The PATH reason still admits a 200-char spaceless prefix

**Problem:**
A planted alert file can show one `[A-Za-z0-9._/-]` token that ends in an Orca CLI name. This is cosmetic.

**Fix:**
Show only the basename, or tighten the bound. Recorded in the residual shard.

### 10
- status: applied
- severity: P3
- agent: reliability-reviewer
- category: reliability
- confidence: 60
- action_class: judgment
- file: plugins/cepa/scripts/orca-health.sh
- lines: DEAD ACKS header
- title: The hour rule's clock-step case was not stated

**Problem:**
If the clock steps forward an hour and then back, the acks of the hour it returns to are dropped. Each one asks once more.

**Fix:**
Stated in the DEAD ACKS header and in the residual shard.

### 11
- status: deferred
- severity: P3
- agent: previous-comments-reviewer
- category: process
- confidence: 70
- action_class: judgment
- file: plugins/cepa/scripts/orca-health.sh
- lines: REASONS, pre-1.51.0 group
- title: The pre-1.51.0 REASONS group (`only a term_ handle is nudged`) is still present

**Problem:**
`memory/tasks.d/2026-11-01-fix-roles-send-refusals.md` item 1 suggested dropping it in L53's batch. It is not in L53's scope.

**Fix:**
It stays open in that shard, where it is already tracked.

---

**Summary:** 11 findings (0 P1, 0 P2, 11 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
