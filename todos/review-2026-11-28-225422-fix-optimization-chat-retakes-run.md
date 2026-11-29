---
date: 2026-11-28T22:54:22
scope: fix/optimization/chat-retakes-run
branch: fix/optimization/chat-retakes-run
pr: 163
head: 7e41c96a0a977b760350f159ed506469444ac03f
agents:
  - adversarial-reviewer
  - previous-comments-reviewer
  - pr-test-analyzer
  - comment-analyzer
summary:
  total: 12
  p1: 1
  p2: 4
  p3: 7
  pending: 0
  ready: 0
  skipped: 1
  applied: 9
  deferred: 2
  completed: 0
agents_skipped:
  - agent: security-sentinel
    rule: "no auth, payment or PHI surface; Orca values reach messages only after the reader's regex (adversarial-reviewer traced this)"
  - agent: performance-oracle
    rule: "no ORM, queries or frontend; the time bound is pinned by the REBIND leg"
  - agent: python-reviewer
    rule: "inline Python unchanged; the diff is shell and test cases"
  - agent: architecture-reviewer
    rule: "one branch inside one script; no module boundary changes"
  - agent: data-integrity-guardian
    rule: "no migrations or data"
  - agent: schema-drift-detector
    rule: "no models, migrations, serializers, forms or admin"
  - agent: frontend-reviewer
    rule: "no templates/JS/CSS in diff"
  - agent: deployment-verifier
    rule: "no config, dependencies, Docker, env or migration files"
  - agent: silent-failure-hunter
    rule: "error paths covered by adversarial-reviewer on this diff"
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
    reason: "external-call failure paths given to adversarial-reviewer instead; no queue, webhook or transaction code"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md exist; shards touch orca-rebind.sh"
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

# Review — PR #163 (L114, a restarted chat takes its Run back)

No cepa.local.md in this repo: the roster was inferred from the diff (headless).

### 1
- status: applied
- severity: P1
- agent: adversarial-reviewer
- category: Test integrity
- confidence: 95
- action_class: mechanical
- file: scripts/check-orca-nudge-controls.sh
- lines: 820-915
- title: 13 REBIND kill sets were written as strings, so every one reads as a MISS

**Problem:**
The kill-set rewrite wrapped 13 sets in `repr()`, so each `want` was a str and
never equal to the MISS set: the controls run would go red on them, and no
new proof leg was shown killed.

**Fix:**
Applied: the sets are set literals again (all 87 REBIND entries parse as
sets), and a new control "every kill set is a set" fails on a str.

### 2
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: Correctness
- confidence: 90
- action_class: mechanical
- file: plugins/cepa/scripts/orca-rebind.sh
- lines: 480-500
- title: A take-back counted even when the re-read showed a terminal holding the Run

**Problem:**
The success test compared the id only. A terminal that re-bound the Run
between run-show and run-use showed in the re-read, and the chat still
printed `took <run> back`.

**Fix:**
Applied: it counts only with a null or `structworker_` holder in the
re-read; a `term_` holder fails, naming the terminal. Case "re-read held by a
terminal fails", check "never counts a re-read that a terminal holds",
mutant `rebind-chat-takeback-term-reread`.

### 3
- status: applied
- severity: P2
- agent: comment-analyzer
- category: Documentation
- confidence: 90
- action_class: mechanical
- file: plugins/cepa/scripts/orca-rebind.sh
- lines: 461
- title: The chat ask still said run-use from a chat is not measured

**Problem:**
The terminal-held ask said "(run-use from a chat is not measured)", while the
header now cites the measurement and the script calls run-use from a chat.

**Fix:**
Applied: the parenthesis is gone, with `TERMASK` in check-orca-nudge.sh.

### 4
- status: applied
- severity: P2
- agent: pr-test-analyzer
- category: Test coverage
- confidence: 85
- action_class: mechanical
- file: scripts/check-orca-nudge-controls.sh
- lines: 843
- title: rebind-chat-reread-short had no case of its own and missed one case

**Problem:**
Every case in its set was also killed by the no-run-use and no-reread
mutants, and its set left out "takes back a Run a restart left with no
holder".

**Fix:**
Applied: check "take-back re-reads run-current with --full", killed only by
this mutant; the set now holds both names.

### 5
- status: applied
- severity: P2
- agent: comment-analyzer
- category: Residual tracking
- confidence: 85
- action_class: mechanical
- file: memory/tasks.d/2026-11-27-feat-optimization-bot-coordinator-mode.md
- lines: 44-60
- title: Shard item 5 still said whether rebind should call run-use is open

**Problem:**
Item 5 ended "Open: whether rebind should call run-use from a chat after a
restart (needs item 4)"; this PR answers it.

**Fix:**
Applied: item 5 says answered, DONE in code (L114, 1.63.6), see item 4.

### 6
- status: applied
- severity: P3
- agent: adversarial-reviewer
- category: Correctness
- confidence: 80
- action_class: mechanical
- file: plugins/cepa/scripts/orca-rebind.sh
- lines: 500-512
- title: A chat run-show that answered for another Run printed the wrong ask

**Problem:**
The ask named the requested Run "held by -". No case pinned the id half of
the take-back test.

**Fix:**
Applied: the ask says "run-show for <run> returned <id>"; case "chat
run-show of another Run asks", check "runs no run-use for a run-show of
another Run", mutant `rebind-chat-takeback-any-id`.

### 7
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Documentation
- confidence: 80
- action_class: mechanical
- file: plugins/cepa/scripts/orca-rebind.sh
- lines: 41-90
- title: Header steps, exit table and rule 2 text did not name the chat exception

**Problem:**
Steps 2 and 3, the exit 1 line, THE CHAT's "always asks" (run_not_found is
still retired), the generation sentence (an inference, not measured), and
SKILL.md rule 2 described the terminal path only.

**Fix:**
Applied: each names the chat exception (THE RESTARTED CHAT, rule 9).

### 8
- status: applied
- severity: P3
- agent: previous-comments-reviewer
- category: Residual tracking
- confidence: 85
- action_class: mechanical
- file: memory/tasks.d/2026-11-27-feat-optimization-bot-coordinator-mode.md
- lines: 100-102
- title: Item 14 and PR #153 finding 7 stayed open after probe 7 was measured

**Problem:**
Item 14 (finding 7) waited for probe 7, which item 7 records as measured;
this PR's header cites it.

**Fix:**
Applied: item 14 is DONE; finding 7 in
todos/review-2026-11-28-005445-feat-optimization-bot-coordinator-mode.md is
completed with a resolved line and its counters moved. Item 4 points at this
branch's shard for the open live re-measure.

### 9
- status: applied
- severity: P3
- agent: pr-test-analyzer
- category: Test coverage
- confidence: 75
- action_class: mechanical
- file: scripts/check-orca-nudge.sh
- lines: 3930
- title: No case pinned that the chat's run-use is not retried on vsock

**Problem:**
Turning the chat run-use's retry flag to 1 left every case green.

**Fix:**
Applied: case "take-back run-use is not retried on vsock" (one run-use, then
the re-read).

### 10
- status: skipped
- severity: P3
- agent: adversarial-reviewer
- category: Test integrity
- confidence: 50
- action_class: judgment
- file: scripts/check-orca-nudge-controls.sh
- lines: 834
- title: rebind-chat-confirm-takes has no kill of its own

**Problem:**
Its cases are also in `rebind-chat-any-named-ok`'s set.

**Fix:**
Skipped: with `confirm:` equal to `run:` the mutant is the same program as
`rebind-chat-any-named-ok`, so no case can tell them apart; before this PR
its one case was in that set too.

### 11
- status: deferred
- severity: P3
- agent: adversarial-reviewer
- category: Error reporting
- confidence: 70
- action_class: judgment
- file: plugins/cepa/scripts/orca-rebind.sh
- lines: 487
- title: The run-use exit in messages is only 0 or 1, so a timeout reads as exit 1

**Problem:**
`cepa_rb_orca` returns 1 for every failure, so `(exit 1)` hides a timeout.

**Fix:**
Deferred: the same shape on the terminal path is #113 finding 16 in
`memory/tasks.d/2026-11-01-fix-roles-run-rebind-on-restart.md`; one fix
should cover both. Filed to this branch's shard.

### 12
- status: deferred
- severity: P3
- agent: previous-comments-reviewer
- category: Policy
- confidence: 60
- action_class: judgment
- file: plugins/cepa/scripts/orca-rebind.sh
- lines: 470-500
- title: The chat path takes a null-holder Run with no confirm and no recheck

**Problem:**
From a terminal a null holder needs `confirm:` (L99); from a chat it is
taken on the `run:` line alone, and another live chat's Run reads null too.

**Fix:**
Deferred: the task brief sets this rule; the header states the limit and
this branch's shard keeps it open until orca-lab's live re-measure.

---

**Summary:** 12 findings (1 P1, 4 P2, 7 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
