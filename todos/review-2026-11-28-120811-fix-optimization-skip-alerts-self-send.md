---
date: 2026-11-28T12:08:11
scope: fix/optimization/skip-alerts-self-send
branch: main
agents:
  - adversarial-reviewer
  - silent-failure-hunter
  - pr-test-analyzer
summary:
  total: 10
  p1: 0
  p2: 2
  p3: 8
  pending: 0
  ready: 0
  skipped: 0
  applied: 6
  deferred: 4
  completed: 0
agents_skipped:
  - agent: security-sentinel
    rule: "no cepa.local.md roster; diff is two shell scripts and their checks, no auth/PHI/payment surface"
  - agent: performance-oracle
    rule: "no cepa.local.md roster; no ORM, query or frontend code"
  - agent: python-reviewer
    rule: "no cepa.local.md roster; embedded python is covered by the adversarial and silent-failure passes"
  - agent: data-integrity-guardian
    rule: "no migrations, transactions or data stores in diff"
  - agent: architecture-reviewer
    rule: "no cepa.local.md roster; no module-boundary change"
  - agent: schema-drift-detector
    rule: "no models, migrations, serializers, forms or admin in diff"
  - agent: frontend-reviewer
    rule: "no templates/JS/CSS in diff"
  - agent: deployment-verifier
    rule: "no config, dependency, Docker, env or migration files; no task, schedule or API-contract change"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: true
    signal: "diff is about 430 lines"
  - agent: reliability-reviewer
    dispatched: false
    reason: "no queue, webhook, transaction or external-API client code beyond the Orca CLI calls the adversarial pass traced"
  - agent: previous-comments-reviewer
    dispatched: false
    reason: "skipped to bound cost; the two source residuals (L106, L107) were read in full by the author and are the scope of this PR"
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier skipped: plugin script change, no deploy surface"
  conditions: []
detection_signals:
  matched_docs: 0
  docs_with_detection: 0
  signals_passed: 0
  sources: []
  backfill_candidates: []
  suspect_bullets: 0
  corpus: not-consulted
learnings_research: "skipped — worker run bounded to the brief; no cepa.local.md in this repo"
---

# Review Findings — 2026-11-28 (PR #158)

No `cepa.local.md` in this repo: roster inferred from the diff (two bash
scripts with embedded python, plus their check scripts).

## Findings

### 1
- status: applied
- severity: P2
- agent: adversarial-reviewer, silent-failure-hunter
- category: Lost mail
- confidence: 90
- action_class: corroborated
- file: plugins/cepa/scripts/orca-send.sh
- lines: 1362-1379
- title: THE SELF SEND refused any open chat of the bot, not only its Home chat

**Problem:**
The check matched this chat's row with `closed: false` alone. A side chat of
the bot (M7, `home: false`) sending to `bot:<name>` was refused with exit 4 and
`Needed from you: nothing`, though Orca stores that mail for the Home chat or
its Run. Only the Home chat's refusal was measured.

**Fix:**
Applied: the row must also have `home: true`. "SELFSEND another chat of the bot
sends" now uses the default list (M7 listed, home false); mutant
`selfsend-home-ignored` kills it.

### 2
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: False alert
- confidence: 85
- action_class: judgment
- file: plugins/cepa/scripts/orca-send.sh
- lines: 1376
- title: A coord: self send left its outbox file in refused/

**Problem:**
A bot's Home chat sending to `coord:<repo>` resolves to its own bot, takes the
self-send exit, and moved the outbox file to `refused/`. orca-health.sh then
reports it as undelivered mail, and the 7-day prune writes an `outbox_pruned`
alert: two false operator questions about a message correctly not sent.

**Fix:**
Applied: the file moves to `delivered/<stem>.drained.md`, the bot-delivered
shape health ignores. New case in check-orca-outbox.sh ("RESOLVE a bot's own
Home chat sending to its coord address drains the file") and mutant
`self-send-file-kept` in check-orca-outbox-controls.sh; `bot-first-skipped`'s
kill set gained the case.

### 3
- status: applied
- severity: P3
- agent: adversarial-reviewer
- category: Doc drift
- confidence: 90
- action_class: mechanical
- file: plugins/cepa/scripts/orca-send.sh
- lines: 326-336
- title: The time budget did not count the self-send read for a coord: send

**Problem:**
The header added the new `bot chats` read only to the direct `bot:` figure; a
chat's `coord:` send that resolves to a bot makes 6 reads, about 204 s.

**Fix:**
Applied: the header states about 204 s for that case and about 170 s for a
direct `bot:` send from a chat.

### 4
- status: applied
- severity: P3
- agent: pr-test-analyzer
- category: Test coverage
- confidence: 80
- action_class: mechanical
- file: scripts/check-orca-nudge.sh
- lines: 1430-1450
- title: A not-ok chat list holding this chat was untested

**Problem:**
No case sent `{"ok": false}` with this chat open, so dropping the ok check
stayed green.

**Fix:**
Applied: "SELFSEND a list not ok sends" and mutant `selfsend-ok-ignored`.

### 5
- status: applied
- severity: P3
- agent: pr-test-analyzer
- category: Test coverage
- confidence: 80
- action_class: corroborated
- file: scripts/check-orca-outbox.sh
- lines: 469-485
- title: The coord: self-send path and its outbox move were untested

**Problem:**
All SELFSEND cases used a direct `bot:` target; nothing ran the resolved
`coord:` path or pinned what happens to its outbox file.

**Fix:**
Applied with finding 2: the outbox case pins rc 4, one `.drained` file, no
send, no alert, and the ending line.

### 6
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: Doc accuracy
- confidence: 70
- action_class: mechanical
- file: plugins/cepa/scripts/orca-send.sh
- lines: 540-550
- title: The header claimed a list read whole; truncation is not checked

**Problem:**
THE SELF SEND said "a list read whole" but the code never checks for a cap or
cursor.

**Fix:**
Applied: the header now says a truncated list is not detected, and that this
chat missing from it only sends, as before.

### 7
- status: deferred
- severity: P3
- agent: silent-failure-hunter
- category: Diagnosability
- confidence: 65
- action_class: judgment
- file: plugins/cepa/scripts/orca-send.sh
- lines: 1355-1360
- title: A failed self-send read leaves no trace in a later exit 5

**Problem:**
A failed or odd `bot chats` read falls through silently. If the send then
fails with Orca's self-chat refusal, the exit 5 text does not say the guard
could not run.

**Fix:**
Set a flag on a failed read and add it to a later `fail` reason. Deferred: a
new reason string needs its own REASONS entry and controls.

### 8
- status: deferred
- severity: P3
- agent: pr-test-analyzer
- category: Test coverage
- confidence: 60
- action_class: judgment
- file: scripts/check-orca-nudge-controls.sh
- lines: 545
- title: The chat-sender condition of THE SELF SEND has no dedicated mutant

**Problem:**
Dropping `&& $cepa_send_me == orca_session_id:*` is caught only indirectly (a
term_ sender's extra read breaks BOT's argv pin); no listed mutant proves it.

**Fix:**
Add a mutant that drops only that condition, with a case of a term_ sender
whose handle is irrelevant to the chat list.

### 9
- status: deferred
- severity: P3
- agent: pr-test-analyzer
- category: Test coverage
- confidence: 55
- action_class: judgment
- file: scripts/check-orca-nudge.sh
- lines: 1440-1450
- title: The chat sender's call order (chats, send, inbox, chats) is not pinned

**Problem:**
"SELFSEND another chat of the bot sends" counts one send but does not pin the
argv list and order, so the header's one-more-read claim is unpinned.

**Fix:**
Pin the four calls with `strip_req`, as "BOT argv and order" does.

### 10
- status: deferred
- severity: P3
- agent: silent-failure-hunter
- category: Lost mail
- confidence: 55
- action_class: judgment
- file: plugins/cepa/scripts/orca-send.sh
- lines: 1817-1820, 1941
- title: Two older skips may strand mail with no alert

**Problem:**
Not added by this PR. The misaddressed-reply exit 1 writes no alert, and a
downgraded send stored for a non-term_ handle that is not the target exits 0
"not needed".

**Fix:**
Measure whether each can strand mail; alert where it can, with a REASONS entry.

---

**Summary:** 10 findings (0 P1, 2 P2, 8 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
