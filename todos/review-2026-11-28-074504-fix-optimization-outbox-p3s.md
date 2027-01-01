---
date: 2026-11-28T07:45:04
scope: fix/optimization/outbox-p3s
branch: fix/optimization/outbox-p3s
pr: 156
agents:
  - adversarial-reviewer
  - reliability-reviewer
  - security-sentinel
  - previous-comments-reviewer
  - silent-failure-hunter
  - pr-test-analyzer
agents_skipped:
  - agent: learnings-researcher
    reason: "worker review of its own P3 follow-up PR; the findings file under fix (todos/review-2026-11-02-094119-feat-gain-coord-outbox.md) and CLAUDE.md were read directly as the briefing"
  - agent: python-reviewer
    reason: "no Python module in the diff; embedded Python is in shell heredocs, covered by the readers"
  - agent: frontend-reviewer
    reason: "no templates, JS or CSS in the diff"
  - agent: schema-drift-detector
    reason: "no models, migrations, serializers, forms or admin in the diff"
  - agent: data-integrity-guardian
    reason: "no migrations or database code in the diff"
  - agent: performance-oracle
    reason: "no ORM, query or frontend code in the diff"
  - agent: architecture-reviewer
    reason: "follow-up fixes inside the existing outbox design; no new module boundary"
  - agent: deployment-verifier
    reason: "no config, dependency, Docker, env or migration files"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: true
    signal: "large diff (1034 lines): outbox drain cap, resolver deadline, file prune"
  - agent: reliability-reviewer
    dispatched: true
    signal: "external Orca calls under a new deadline, a file prune that can race senders"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md exists; the PR closes findings #16-#26 of one"
deploy_verdict: not-evaluated
deploy_verdict_basis: "deployment-verifier skipped: no config, dependency, Docker or migration files"
learnings_research: "skipped — worker review of its own PR (see agents_skipped)"
detection_signals:
  count: 0
  source_docs: 0
  backfill_candidates: 0
  suspect_bullets: 0
  corpus: not-consulted
config: "no cepa.local.md in this repo; stack inferred (bash + embedded Python, Markdown skills)"
summary:
  total: 14
  p1: 0
  p2: 3
  p3: 11
  pending: 0
  ready: 0
  skipped: 1
  applied: 6
  deferred: 0
  completed: 7
---

# Review Findings — 2026-11-28 07:45

PR #156, `fix/optimization/outbox-p3s` (punch-list L69). Reviewed at 9cbb782;
fixes applied in the commit that adds this file. Deferred items are in
`memory/tasks.d/2026-11-28-fix-optimization-outbox-p3s.md` ("Undone items
from the PR #156 review").

## Findings
### 1
- status: applied
- severity: P2
- agent: pr-test-analyzer, reliability-reviewer
- category: Test coverage
- confidence: 85
- action_class: corroborated
- file: scripts/check-orca-outbox.sh
- lines: RESOLVE deadline cases
- title: The deadline checks before the terminal list and worktree ps had no case

**Problem:**
Only the comparison inside `cepa_send_dl_check` had a mutant. The case reached the deadline at a Run-list page, so deleting the call before `terminal list` or `worktree ps` left the check green.

**Fix:**
Applied: a `tlist_slow` stub mode, a stub `sleep` value, and two cases (a 2 s deadline with a 3 s sleep, so the reads before the slow one stay under 2 s under load), each asserting which read never ran. Mutants deadline-before-tlist-off and deadline-before-ps-off. The check before `bot list` stays without a case: it can fire only when a second boundary falls between t0 and the call.

### 2
- status: applied
- severity: P2
- agent: pr-test-analyzer
- category: Test coverage
- confidence: 90
- action_class: mechanical
- file: scripts/check-orca-outbox.sh
- lines: WRITE leg
- title: The text-lost line was asserted at one of the outbox write's refusals

**Problem:**
Only the relative-root refusal checked the `Orca outbox: not written; … text is lost` line; reverting any other call site to plain `refuse` stayed green.

**Fix:**
Applied: the symlinked-root case asserts the line too; mutant symlink-root-text-kept. The mkdir, mktemp and write failures still have no case (deferred, shard item 11).

### 3
- status: skipped
- severity: P2
- agent: previous-comments-reviewer
- category: Test coverage
- confidence: 70
- action_class: judgment
- file: scripts/check-orca-outbox-controls.sh
- lines: REASON_MUTANTS
- title: Controls reported 113/116 at the head

**Problem:**
The reviewer's run reported three REASONS mutants also killing the #25 case.

**Fix:**
Not reproduced. The reviewer's run overlapped this worker's mid-run edit of orca-send.sh (the controls re-read each source per mutant), which made the old #25 case fail for every mutant after it. A REASONS mutant changes only orca-health.sh, which no RESOLVE case reads. Probe: `bash scripts/check-orca-outbox-controls.sh` gave 116/116 at 9cbb782 before the edit and 123/123 after the fixes in this commit.

### 4
- status: applied
- severity: P3
- agent: adversarial-reviewer, previous-comments-reviewer
- category: Reliability
- confidence: 80
- action_class: corroborated
- file: plugins/cepa/scripts/orca-outbox.sh
- lines: THE CAP
- title: The cap queued a never-delivered pending file behind old delivered re-shows

**Problem:**
The cap kept the 10 oldest names. After a coordinator restart, up to 7 days of `.to-<old handle>` re-shows sort ahead of a fresh pending file, so the one message nobody received showed last.

**Fix:**
Applied: the cap picks pending files first, then delivered re-shows, each group oldest first; the picked files still print oldest first. Case: DRAIN the cap picks a pending file before delivered re-shows; mutant cap-time-order.

### 5
- status: applied
- severity: P3
- agent: adversarial-reviewer, reliability-reviewer, silent-failure-hunter
- category: Reliability
- confidence: 60
- action_class: corroborated
- file: plugins/cepa/scripts/orca-send.sh
- lines: resolver hasLivePty guard
- title: The hasLivePty guard gave a false unreadable alert for a sender with no pane

**Problem:**
The guard fired when no agent row on the machine carried the key. A bot, chat or shell sender has no row of its own, so with every tab closed it read Orca's normal output as an unknown shape.

**Fix:**
Applied: the guard reads only the sender's own pane row (its term_ handle in `terminal list`, one agent row on that pane): this script runs in a live pty, so that row must carry the key. A sender with no pane skips the guard, stated in the header. Cases: a sender's own pane row with no hasLivePty key is unreadable; a sender with no pane skips the guard. Mutants pty-key-guard-off, pty-guard-any-sender.

### 6
- status: applied
- severity: P3
- agent: adversarial-reviewer, security-sentinel
- category: Correctness
- confidence: 60
- action_class: corroborated
- file: plugins/cepa/scripts/orca-send.sh
- lines: reserved coord names; orca-outbox.sh reserved key
- title: The reserved-name check was case-sensitive

**Problem:**
On a case-insensitive file system (macOS, a drvfs path) `coord:_INVALID` or `repo:Refused` reaches the directory the check protects.

**Fix:**
Applied: both scripts compare the name lowercased with `tr 'A-Z' 'a-z'` (bash 3.2 has no `${x,,}`). Cases for `_INVALID` and `Refused`; mutants reserved-repo-case, reserved-key-case.

### 7
- status: applied
- severity: P3
- agent: reliability-reviewer, silent-failure-hunter, previous-comments-reviewer
- category: Documentation
- confidence: 85
- action_class: corroborated
- file: plugins/cepa/scripts/orca-send.sh
- lines: TIME BUDGET, THE RESOLVER DEADLINE
- title: The header left out the resolver's cost and overstated "90 s in all"

**Problem:**
No new read starts after 90 s, but the last one runs to its own bound (about 124 s), and TIME BUDGET did not count the resolver.

**Fix:**
Applied: THE RESOLVER DEADLINE says the resolver ends by about 124 s, and TIME BUDGET says a `coord:` send to a terminal coord@main takes at most about 415 s.

### 8
- status: completed
- severity: P3
- agent: silent-failure-hunter, adversarial-reviewer
- category: Reliability
- confidence: 80
- action_class: judgment
- file: plugins/cepa/scripts/orca-outbox.sh
- lines: THE CAP, skipped lines
- title: The cap counts body bytes, not printed bytes, and skipped lines are unbounded
- resolved: 2026-12-31, refactor/formulation/remove-coord-path (PR #179) — surface deleted: cepa 1.68.0 removed the coord: address, its outbox and its drain; not fixed

**Problem:**
Short lines and `[line removed …]` replacements print more than the counted bytes; invalid UTF-8 prints as U+FFFD (3 bytes per bad byte); one `skipped` line per unknown-shape file has no limit.

**Fix:**
Deferred (shard item 6): count printed lines against the budget and cap the skipped lines; the budget unit is a design choice.

### 9
- status: completed
- severity: P3
- agent: silent-failure-hunter
- category: Silent failure
- confidence: 85
- action_class: judgment
- file: plugins/cepa/scripts/orca-send.sh
- lines: .new prune
- title: The .new prune hides find's error text
- resolved: 2026-12-31, refactor/formulation/remove-coord-path (PR #179) — surface deleted: cepa 1.68.0 removed the coord: address, its outbox and its drain; not fixed

**Problem:**
A failed `find` prints `could not prune old .new files` on every coord send with no reason; files of another user are skipped with no word.

**Fix:**
Deferred (shard item 7): print the first stderr line through the alert's printable filter, or accept the plain line.

### 10
- status: completed
- severity: P3
- agent: silent-failure-hunter
- category: Silent failure
- confidence: 85
- action_class: judgment
- file: plugins/cepa/scripts/orca-send.sh
- lines: cepa_send_obox_note refused branch
- title: A refused message whose move fails says to paste while its copy stays pending
- resolved: 2026-12-31, refactor/formulation/remove-coord-path (PR #179) — surface deleted: cepa 1.68.0 removed the coord: address, its outbox and its drain; not fixed

**Problem:**
The same file as finding #25's second half of the 2026-11-02 review: the copy stays in <repo>/, the drain shows it as pending, and the ending says paste.

**Fix:**
Deferred: already shard item 4 (the fix needs a choice: delete the copy or mark it).

### 11
- status: completed
- severity: P3
- agent: silent-failure-hunter
- category: Silent failure
- confidence: 75
- action_class: judgment
- file: plugins/cepa/scripts/orca-outbox.sh
- lines: live_handles
- title: The drain has no hasLivePty guard
- resolved: 2026-12-31, refactor/formulation/remove-coord-path (PR #179) — surface deleted: cepa 1.68.0 removed the coord: address, its outbox and its drain; not fixed

**Problem:**
If Orca drops the key, the drain labels a live handle "not live now" instead of "liveness unknown". It shows more, never less.

**Fix:**
Deferred (shard item 8): mirror the sender's own-row guard, which needs the drain's own handle in the terminal list.

### 12
- status: completed
- severity: P3
- agent: silent-failure-hunter, pr-test-analyzer
- category: Silent failure
- confidence: 70
- action_class: judgment
- file: plugins/cepa/scripts/orca-send.sh
- lines: CEPA_ORCA_RESOLVE_DEADLINE
- title: A bad deadline value falls back to 90 with no word, and has no case
- resolved: 2026-12-31, refactor/formulation/remove-coord-path (PR #179) — surface deleted: cepa 1.68.0 removed the coord: address, its outbox and its drain; not fixed

**Problem:**
`0`, `abc` or `91` are ignored silently (by design: the variable only shortens), and no case pins the validation or the 90 default.

**Fix:**
Deferred (shard item 9): a case per bad value and a mutant on the regex; the ceiling and the default need a 90 s wait or a test hook.

### 13
- status: completed
- severity: P3
- agent: pr-test-analyzer
- category: Test coverage
- confidence: 75
- action_class: judgment
- file: scripts/check-orca-outbox.sh
- lines: PRUNE, RESOLVE, HEALTH, DRAIN legs
- title: Smaller coverage gaps remain in the new legs
- resolved: 2026-12-31, refactor/formulation/remove-coord-path (PR #179) — surface deleted: cepa 1.68.0 removed the coord: address, its outbox and its drain; not fixed

**Problem:**
No case pins the prune's `-type f`, depth and age bound, the guard's `claimed` leg, a chained send-then-health for the new reasons, a multibyte or exact-boundary cap, or ack-then-show of the rest.

**Fix:**
Deferred (shard item 10), with the case and mutant the reviewer named for each.

### 14
- status: completed
- severity: P3
- agent: security-sentinel
- category: Security
- confidence: 35
- action_class: judgment
- file: plugins/cepa/scripts/orca-outbox.sh
- lines: THE CAP
- title: A same-user flood with early stamps can delay real messages
- resolved: 2026-12-31, refactor/formulation/remove-coord-path (PR #179) — surface deleted: cepa 1.68.0 removed the coord: address, its outbox and its drain; not fixed

**Problem:**
The order is the name's stamp, which the sender chooses; files of about 60 KB each take a turn apiece. Not silent (the `more` line), and it needs same-uid write access.

**Fix:**
Deferred (shard item 12): order by mtime or list the queued files' names; an operator choice.

---

**Summary:** 14 findings (0 P1, 3 P2, 11 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
