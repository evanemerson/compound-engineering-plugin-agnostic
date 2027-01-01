---
date: 2026-12-31T21:08:24
scope: refactor/formulation/remove-coord-path
branch: refactor/formulation/remove-coord-path
commit: 9891e5edcb1ba1b01c2e841efb9741d7d5a7cf31
agents:
  - learnings-researcher
  - adversarial-reviewer
  - silent-failure-hunter
  - previous-comments-reviewer
  - architecture-reviewer
  - reliability-reviewer
summary:
  total: 13
  p1: 0
  p2: 5
  p3: 8
  pending: 0
  ready: 0
  skipped: 2
  applied: 9
  deferred: 2
  completed: 0
agents_skipped:
  - agent: security-sentinel
    reason: "not rostered; no cepa.local.md in this repo; no auth, secret or PHI surface"
  - agent: pr-test-analyzer
    reason: "coverage was asked of previous-comments-reviewer and reliability-reviewer; the mutation controls run in CI"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: true
    signal: "over 300 changed lines (Sonnet: no Opus signal, no Opus request)"
  - agent: reliability-reviewer
    dispatched: true
    signal: "message delivery through external Orca calls"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md files exist"
opus_pass: "none — no risk signal and no request (§9d)"
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier is not rostered; nothing deploys from this repo"
  conditions: []
detection_signals:
  matched_docs: 0
  docs_with_detection: 0
  signals_passed: 0
  sources: []
  backfill_candidates: []
  suspect_bullets: 0
  corpus: present
learnings_research: "ok"
---

# Review Findings — PR #179

No P1. Nine findings are applied in the follow-up commit, two are residuals and
two are not addressed.

## Findings

### 1
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: Reliability
- confidence: 90
- action_class: corroborated
- file: plugins/cepa/scripts/orca-health.sh
- title: A message a 1.67.x session leaves in the retired outbox is shown to no one

**Problem:**
Health skipped every `outbox_*` alert and nothing read the outbox, so a 1.67.x sender's message was lost with no notice. The header also said each such file names a message that is already gone, which is true only of `outbox_pruned`. Found by three reviewers.

**Fix:**
Applied: while a message file is in the outbox, a main checkout's or bot's summary notes the count per repo (never a name or body), and the header is corrected. Three cases, two mutants.

### 2
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: Error handling
- confidence: 95
- action_class: corroborated
- file: plugins/cepa/scripts/orca-send.sh
- title: A refused coord: send recorded target=invalid in its alert

**Problem:**
`coord:` was cut from the alert's target check, so the alert no longer said which repo the message was for. Found by four reviewers.

**Fix:**
Applied: the alert keeps a well-formed `coord:<name>`. Case ALERT refused coord send names the repo it was for, and one mutant.

### 3
- status: applied
- severity: P2
- agent: architecture-reviewer
- category: Contract
- confidence: 85
- action_class: corroborated
- file: plugins/cepa/skills/autonomy/SKILL.md
- title: Rule 2 told a bot to write no Report to: line, against rule 9

**Problem:**
A bot has no ORCA_TERMINAL_HANDLE, so rule 2 as written left a worker it starts without a preamble with no way back. handoff.md said the same.

**Fix:**
Applied: rule 2 and handoff.md name the bot form; one new pin and one mutant in the turn-endings check.

### 4
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: Reliability
- confidence: 90
- action_class: corroborated
- file: plugins/cepa/skills/autonomy/SKILL.md
- title: A bot not named after its repo never sees its own failed sends

**Problem:**
A send from tools-bot's home is filed under repo `tools`, and rule 9 had it run the health block only with `repo:<repo>`. Older than this branch.

**Fix:**
Applied in the rule: such a bot also runs the block once with no `repo:` line. The target-matching half is in the shard (P3).

### 5
- status: applied
- severity: P3
- agent: adversarial-reviewer
- category: Contract
- confidence: 60
- action_class: judgment
- file: plugins/cepa/skills/autonomy/SKILL.md
- title: A dispatched worker's /cepa:handoff prompt had no named route to a bot coordinator

**Problem:**
Rule 1 told it not to use `bot:` for its own coordinator, and rule 3 says a handoff never sends `worker_done`.

**Fix:**
Applied: rule 1 sends that prompt to `bot:<name>`.

### 6
- status: applied
- severity: P3
- agent: architecture-reviewer
- category: Contract
- confidence: 60
- action_class: mechanical
- file: plugins/cepa/skills/autonomy/SKILL.md
- title: Rule 1 and handoff.md gave two lists of where a bot's name comes from

**Problem:**
They disagreed on `bot list`, and "the session's own prompt" was wider than rule 1's target rule.

**Fix:**
Applied: rule 1 owns one list and excludes relayed bodies; handoff.md cites it.

### 7
- status: applied
- severity: P3
- agent: architecture-reviewer
- category: Contract
- confidence: 45
- action_class: mechanical
- file: plugins/cepa/skills/autonomy/SKILL.md
- title: Rule 6's reason did not cover a worktree coordinator

**Problem:**
It said only that a repo's coordinator is a bot.

**Fix:**
Applied: the rule names a worktree coordinator too.

### 8
- status: applied
- severity: P3
- agent: previous-comments-reviewer
- category: Maintenance
- confidence: 85
- action_class: mechanical
- file: plugins/cepa/scripts/orca-health.sh
- title: Retired outbox: ack markers were never removed

**Problem:**
DEAD ACKS says a marker that can never match again is removed; no `outbox:` key exists now. 88 such markers are on this machine.

**Fix:**
Applied: every `outbox:` marker is dead. The DEAD ACKS case covers it, with one mutant.

### 9
- status: applied
- severity: P3
- agent: previous-comments-reviewer
- category: Maintenance
- confidence: 88
- action_class: mechanical
- file: todos/review-2026-11-02-094119-feat-gain-coord-outbox.md
- title: Open findings and one shard line about the removed surface were left open

**Problem:**
13 findings in four files and the rename line in 2026-10-31-fix-integrity-session-names.md.

**Fix:**
Applied: closed as surface deleted, not as fixed.

### 10
- status: deferred
- severity: P2
- agent: reliability-reviewer
- category: Reliability
- confidence: 55
- action_class: judgment
- file: plugins/cepa/scripts/orca-send.sh
- title: A send to a paused bot prints Orca send stored

**Problem:**
The `coord:` route skipped a paused bot; a direct `bot:` send never checked. What Orca does with such mail is not measured.

**Fix:**
Measure it, then read `bot list` and say so. In the residual shard.

### 11
- status: deferred
- severity: P3
- agent: reliability-reviewer
- category: Reliability
- confidence: 65
- action_class: judgment
- file: plugins/cepa/scripts/orca-send.sh
- title: A failed bot: send always ends on paste into bot:<name>

**Problem:**
For an unknown name it could name `bot list --json`; for a send the inbox shows as stored, a paste gives the work twice. Older than this branch.

**Fix:**
Two endings for these cases. In the residual shard.

### 12
- status: skipped
- severity: P3
- agent: silent-failure-hunter
- category: Error handling
- confidence: 70
- action_class: judgment
- file: plugins/cepa/scripts/orca-health.sh
- title: A 1.67.x sender's outbox refusal reasons print as an unrecognised reason

**Problem:**
The alert still shows; only its reason text does not.

**Fix:**
Not addressing: it lasts only until old sessions restart, and the alert itself is not lost.

### 13
- status: skipped
- severity: P3
- agent: adversarial-reviewer
- category: Error handling
- confidence: 95
- action_class: judgment
- file: plugins/cepa/scripts/orca-health.sh
- title: One retired outbox: key refuses a whole ack

**Problem:**
An ack that mixes `outbox:` and `send-failed:` keys across the update acks nothing and exits 4.

**Fix:**
Not addressing: it can happen once per session, it is loud, and the next check prints only valid keys.

---

**Summary:** 13 findings (0 P1, 5 P2, 8 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
