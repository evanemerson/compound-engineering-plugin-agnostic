---
date: 2026-12-02T05:49:54
scope: pr:#169
branch: fix/optimization/repoless-alert-routing
agents:
  - learnings-researcher
  - security-sentinel
  - architecture-reviewer
  - silent-failure-hunter
  - adversarial-reviewer
  - reliability-reviewer
  - previous-comments-reviewer
config: "cepa.local.md in the main checkout (none in this worktree): Active roster security-sentinel, architecture-reviewer, silent-failure-hunter; scope PR #169 head edea0e0"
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
    signal: "diff is about 1334 lines; cross-session alert routing"
  - agent: reliability-reviewer
    dispatched: true
    signal: "concurrent writers to the alert, ack and outbox directories; bounded Orca CLI calls"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md exist; residual shards track L100 items"
agents_failed: []
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier not rostered — nothing deploys from this repo"
  conditions: []
detection_signals:
  passed: 6
  source_docs: 4
  backfill_candidates: 0
  suspect_bullets: 0
  corpus: "main checkout docs/solutions/ (25 docs); none on alert routing, method docs matched"
brain:
  status: not-run
  pre_step: "skipped — not run by the orchestrator (worker run)"
  suspect_stripped: 0
summary:
  total: 13
  p1: 0
  p2: 2
  p3: 11
  pending: 0
  ready: 0
  skipped: 2
  applied: 4
  deferred: 6
  completed: 1
---

# Review Findings — 2026-12-02 05:49 — PR #169 `repoless-alert-routing`

### 1
- status: applied
- severity: P2
- agent: adversarial-reviewer, reliability-reviewer
- category: correctness
- confidence: 90
- action_class: corroborated
- file: plugins/cepa/scripts/orca-health.sh
- lines: 1100
- title: A prune alert for an _invalid outbox file reached no session

**Problem:**
`cepa_send_obox_prune` writes `outbox_pruned` with target `coord:_invalid` for a file under `_invalid/`, then deletes the file. The reader sent every `outbox_*` alert with a `coord:` target only to that repo's main checkout or bot. No repo has the slug `_invalid`, so every session counted it as "other". The adversarial reviewer reproduced it in a temp HOME: the PR head printed `ok`, and the 1.63.7 reader printed the alert.

**Fix:**
The L119 target routing now skips `coord:_invalid`, so that alert keeps the sender rules (sender's repo, or the sender session when repo-less), as the `_invalid` count does. Header THE OUTBOX ALERT says so. Two new cases and the mutant `health-outbox-alert-invalid-lost`; the case for the sender's repo is killed by no other new leg. Controls: nudge 634/634, outbox 130/130; checks 1025/1025.

### 2
- status: completed
- severity: P2
- agent: adversarial-reviewer, silent-failure-hunter
- category: design
- confidence: 80
- action_class: judgment
- file: plugins/cepa/scripts/orca-health.sh
- lines: 1100-1108
- title: An outbox alert for repo X reaches no one when X has no live coordinator in its main checkout or bot
- resolved: 2026-12-31, refactor/formulation/remove-coord-path (PR #179) — surface deleted: cepa 1.68.0 removed the coord: address, its outbox and its drain; not fixed

**Problem:**
`outbox_mismatch` means the live claimant sits in a lane, not in the main checkout, so the only place that shows it has no live session. A pending message to a repo with no coordinator (or a typo'd one) is pruned after 7 days, and its `outbox_pruned` alert goes to the same empty place. Up to 1.63.7 the sender's repo saw these.

**Fix:**
Not applied: L119 ask 3 says "shown only to X's coordinator, whatever its sender's repo". Recorded as a residual in memory/tasks.d/2026-12-02-fix-optimization-repoless-alert-routing.md with two options for coord@main: also show `outbox_mismatch`, `outbox_unreadable` and `outbox_pruned` to the sender, or accept the loss.

### 3
- status: applied
- severity: P3
- agent: architecture-reviewer
- category: docs
- confidence: 90
- action_class: mechanical
- file: plugins/cepa/scripts/orca-health.sh
- lines: 961
- title: A comment still stated the removed L100 rule

**Problem:**
"L100: one ack of a repo-less alert file counts in every coordinator." The reader now honours `_shared/` only for a file that names the session.

**Fix:**
Reworded to cite THE SHARED ACK: the ack counts in the other sessions the file names.

### 4
- status: applied
- severity: P3
- agent: architecture-reviewer
- category: docs
- confidence: 70
- action_class: mechanical
- file: plugins/cepa/scripts/orca-health.sh
- lines: 567-571
- title: The bash ack slug did not cite autonomy §5, and the raw bot name was not explained

**Problem:**
The ack path's `tr` slug is a third copy of §5's slug(x), beside `cepa_send_slug` and the reader's `oslug`, with no citation. The `bot:` address uses the raw repo name while `coord:` uses the slug, with no note.

**Fix:**
A comment now cites §5 and both other copies, and says the bot name is never slugged, so `bot:` uses the raw name on both sides. The control cases already compare reader and ack on `coord:hrepo` and `bot:hrepo-bot`.

### 5
- status: applied
- severity: P3
- agent: previous-comments-reviewer
- category: process
- confidence: 90
- action_class: mechanical
- file: memory/tasks.d/2026-11-27-feat-optimization-bot-coordinator-mode.md
- lines: 83-92, 107-110
- title: Shard items 8, 9 and 13 track work L119 closes

**Problem:**
Items 8 (a repo-less outbox file counts in every coordinator), 9 (the one-hour wait) and 13 (the wait hides a send_failed file) were still open. This breaks the repo rule "Flip the shard line in the commit that closes its item".

**Fix:**
Each item now says Closed or Superseded by L119 (PR #169, 1.63.8) and points at the new shard for what is left.

### 6
- status: deferred
- severity: P3
- agent: previous-comments-reviewer
- category: process
- confidence: 80
- action_class: judgment
- file: memory/tasks.d/2026-10-02-punch-list.md
- lines: 3043-3045
- title: The L100 DONE note says the one-hour wait is kept

**Problem:**
After L119 the sentence is false.

**Fix:**
Not applied: the brief forbids a worker to edit the punch list. Recorded in the residual shard for coord@main to append "Wait removed by L119 (1.63.8)" when it closes L119.

### 7
- status: skipped
- severity: P3
- agent: architecture-reviewer
- category: docs
- confidence: 75
- action_class: judgment
- file: plugins/cepa/scripts/orca-health.sh
- lines: 288-291
- title: The header keeps a history sentence about the old one-hour rule

**Problem:**
A grep for "first hour" finds the old rule in the header.

**Fix:**
Kept on purpose: the sentence is labeled "from 1.63.0 to 1.63.7" and explains why L119 changed the rule, beside its incident. Nothing reads it as live.

### 8
- status: deferred
- severity: P3
- agent: reliability-reviewer, security-sentinel
- category: reliability
- confidence: 60
- action_class: corroborated
- file: plugins/cepa/scripts/orca-send.sh
- lines: 697-710
- title: cepa_send_origin's git -C has no timeout and can walk up to a parent repo

**Problem:**
A slow filesystem stalls the failure alert. A `$ws` that is no longer a checkout resolves to a parent repo and records the wrong repo.

**Fix:**
Deferred to the residual shard: wrap with `timeout`, and require `--show-toplevel` to equal `$ws`.

### 9
- status: deferred
- severity: P3
- agent: reliability-reviewer
- category: reliability
- confidence: 60
- action_class: judgment
- file: plugins/cepa/scripts/orca-health.sh
- lines: 588-592
- title: The ack writes _shared before the worktree marker

**Problem:**
If the worktree write fails after the shared one, the output says "ack failed" but the other named session no longer sees the alert.

**Fix:**
Deferred to the residual shard: write the worktree marker first.

### 10
- status: deferred
- severity: P3
- agent: silent-failure-hunter
- category: observability
- confidence: 60
- action_class: judgment
- file: plugins/cepa/scripts/orca-health.sh
- lines: 1109-1122
- title: The "not shown" note cannot tell another session's alert from nobody's

**Problem:**
A repo-less alert that names no live session counts in the same `other` note as another worktree's alert, in every coordinator, every turn.

**Fix:**
Deferred to the residual shard, with the fleet residual it depends on.

### 11
- status: deferred
- severity: P3
- agent: silent-failure-hunter, security-sentinel
- category: observability
- confidence: 40
- action_class: corroborated
- file: plugins/cepa/scripts/orca-send.sh
- lines: 690-722
- title: A failed git read in the sender reads as a repo-less send

**Problem:**
A `safe.directory` refusal or a missing git gives `repo=unknown` with no note. The alert then reaches only the sessions it names.

**Fix:**
Deferred to the residual shard: note the failed read in the reason.

### 12
- status: deferred
- severity: P3
- agent: reliability-reviewer
- category: performance
- confidence: 40
- action_class: judgment
- file: plugins/cepa/scripts/orca-send.sh
- lines: 741, 827
- title: The prune runs cepa_send_origin once per pruned file

**Problem:**
Two to four git processes per alert; a large backlog runs many.

**Fix:**
Deferred: compute the origin once per process. The prune alert speaks for the file's own sender, so the origin it overrides is rarely used.

### 13
- status: skipped
- severity: P3
- agent: security-sentinel
- category: security
- confidence: 30
- action_class: judgment
- file: plugins/cepa/scripts/orca-send.sh
- lines: 760-790
- title: Ack directories are named by worktree, not qualified by repo

**Problem:**
A lane in another repo named like repo X's slug shares `acked/X/`.

**Fix:**
Skipped: pre-existing layout. Such a session is never shown X's refused alerts, and every session runs as one user.

---

**Summary:** 13 findings (0 P1, 2 P2, 11 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
