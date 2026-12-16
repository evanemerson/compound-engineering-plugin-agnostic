---
date: 2026-12-16T08:02:24
scope: fix/matrix/review-pins-sonnet
branch: fix/matrix/review-pins-sonnet
commit: 78e1e5d9992eef85493ade7e65fbe3ae77f30feb
agents:
  - learnings-researcher
  - security-sentinel
  - architecture-reviewer
  - silent-failure-hunter
  - adversarial-reviewer
  - previous-comments-reviewer
summary:
  total: 14
  p1: 0
  p2: 8
  p3: 6
  pending: 0
  ready: 0
  skipped: 0
  applied: 13
  deferred: 1
  completed: 0
agents_skipped: []
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: true
    signal: "diff over 300 changed lines"
  - agent: reliability-reviewer
    dispatched: false
    reason: "no queue, webhook, transaction, lock or external-call code"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md files exist"
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier is not rostered; nothing deploys from this repo"
  conditions: []
detection_signals:
  matched_docs: 5
  docs_with_detection: 5
  signals_passed: 4
  sources:
    - docs/solutions/logic-errors/unpinned-subagent-dispatches-inherit-the-session-model.md
    - docs/solutions/logic-errors/cross-cutting-policy-must-be-cited-once-not-restated-at-every-site.md
    - docs/solutions/logic-errors/a-control-suite-proves-only-the-branch-it-exercises.md
    - docs/solutions/logic-errors/an-assertion-must-name-the-edit-that-reddens-it.md
  backfill_candidates: []
  suspect_bullets: 0
  corpus: present
learnings_research: "ok"
brain:
  provider: ob1
  status: "unavailable — no participant manifest"
  role: consumer
  queries: 0
  written: 0
  suppressed_writebacks: 0
  scrubbed: 0
  args_skipped: 0
  suspect_stripped: 0
  pre_step: "skipped (no participant manifest)"
---

# Review Findings — 2026-12-16 08:02

PR #176. The review ran with the loaded plugin's 1.66.0 text, so it has no
`opus_pass` decision of its own: `adversarial-reviewer` ran on that copy's
frontmatter, with no override.

## Findings

### 1
- status: applied
- severity: P2
- agent: architecture-reviewer, security-sentinel, silent-failure-hunter, adversarial-reviewer
- category: contract-gap
- confidence: 88
- action_class: corroborated
- file: plugins/cepa/commands/task.md
- lines: 332-470
- title: task.md 3.1b passes a tier request to 4.3, but 4.3's invocation drops it and nothing parses it

**Problem:**
3.1b said to pass the person's model request to 4.3. 4.3's literal invocation had no token, and no step stripped it from the arguments, so the request was lost and the token could land in a branch name.

**Fix:**
1.1 resolves the request beside `batch:`; 3.1b and 4.3 add the token; the pr-review-toolkit fallback reports that it cannot honor it.

### 2
- status: applied
- severity: P2
- agent: adversarial-reviewer, security-sentinel
- category: contract-correctness
- confidence: 88
- action_class: corroborated
- file: plugins/cepa/commands/lfg.md
- lines: 289-291
- title: lfg forced Sonnet from round 2 even when no Opus pass had run

**Problem:**
Round 1 ran at Sonnet (no signal). A fix added a destructive migration. Round 2 passed `tier:sonnet`, so the new signal was never evaluated.

**Fix:**
§9d rule 2: an earlier recorded Opus pass on the same work resolves to Sonnet, and a risk signal gained since that pass elevates. lfg no longer passes `tier:sonnet`.

### 3
- status: applied
- severity: P2
- agent: adversarial-reviewer, silent-failure-hunter, architecture-reviewer
- category: lying-success-path
- confidence: 82
- action_class: corroborated
- file: plugins/cepa/skills/autonomy/SKILL.md
- lines: 634-675
- title: opus_pass could record an Opus pass that never ran

**Problem:**
With `!adversarial-reviewer`, `cadence:weekly` or a failed agent, the tier still resolved to Opus and the field read `requested` or `risk`.

**Fix:**
`opus_pass` records what ran. A dispatch that did not complete is `none` with the reason, and the report says so. file-todos has the rule; the weekly path emits the field.

### 4
- status: applied
- severity: P2
- agent: architecture-reviewer, silent-failure-hunter, adversarial-reviewer
- category: fallback-drift
- confidence: 80
- action_class: corroborated
- file: plugins/cepa/commands/lfg.md
- lines: 291-297
- title: lfg Step 4's fallback named no tier and no opus_pass

**Problem:**
When `/cepa:review` is unavailable, the fallback ran the adversarial reviewer on its Sonnet frontmatter even for a risky diff.

**Fix:**
The fallback carries the risk-conditional marker, cites §9d and records `opus_pass`.

### 5
- status: applied
- severity: P2
- agent: security-sentinel, adversarial-reviewer
- category: untrusted-relay
- confidence: 80
- action_class: corroborated
- file: plugins/cepa/commands/sweep.md
- lines: 436-446
- title: sweep fed stored finding text into lfg's tier parser

**Problem:**
Sweep replicates lfg with the item as the task description, and Step 0 scans that text for `tier:`. A quoted token in a finding could set the tier.

**Fix:**
Sweep strips `batch:`, `mode:`, `tier:` and `autonomy:` from item text. §9d says fetched text never makes a request and a relaying command strips it.

### 6
- status: applied
- severity: P2
- agent: adversarial-reviewer, silent-failure-hunter
- category: argument-contract
- confidence: 78
- action_class: corroborated
- file: plugins/cepa/commands/lfg.md
- lines: 43-44
- title: Plain-language requests and invalid tier values were not handled at the entry points

**Problem:**
lfg extracted only a literal token, so 'use Opus for the reviews' was lost. `tier:fable` was left in the arguments.

**Fix:**
§9d `Reading the request` strips every `tier:<word>`, reports an invalid or conflicting value, and turns plain language into the token.

### 7
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: checker-gap
- confidence: 80
- action_class: judgment
- file: scripts/check-model-pins.sh
- lines: 385-392
- title: Leg 3 accepted default=opus elevated=opus

**Problem:**
An equal pair passed, which makes every run Opus with a green gate.

**Fix:**
Leg 3 refuses an equal pair. Control L3i, mutant `l3-equal`.

### 8
- status: deferred
- severity: P2
- agent: adversarial-reviewer
- category: incomplete-policy-coverage
- confidence: 84
- action_class: judgment
- file: plugins/cepa/commands/review.md
- lines: 486-491
- title: code-simplifier still runs at Opus from its upstream pin

**Problem:**
pr-review-toolkit pins `code-simplifier` to `opus`, and §9e takes a specific upstream pin without an override. A project that rosters it (this repo's Weekly roster does) gets an Opus agent on an ordinary run, also under `tier:sonnet`.

**Fix:**
Owner's decision, declared out of scope for this PR: pass `model: sonnet` to `code-simplifier` as a named §9e exception, or keep the upstream pin.

### 9
- status: applied
- severity: P3
- agent: architecture-reviewer, silent-failure-hunter, adversarial-reviewer
- category: cost-contract
- confidence: 70
- action_class: corroborated
- file: plugins/cepa/skills/autonomy/SKILL.md
- lines: 667-670
- title: 'One Opus pass per run' was ambiguous and did not cover a second review of the same PR

**Problem:**
lfg elevates the plan panel and then the code review, and a post-fix `/cepa:review` elevated again without a request.

**Fix:**
§9d rule 2 defines the unit: one pass for a plan, one for a branch.

### 10
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: checker-gap
- confidence: 70
- action_class: mechanical
- file: scripts/check-model-pins.sh
- lines: 169
- title: A marker with other case, spacing or word count was read by nothing

**Problem:**
`model-pin:  risk-conditional` and `Risk-conditional` evaded the regex.

**Fix:**
Wider `CONDITIONAL_RE`. Control L3j, mutant `l3-marker-shape`.

### 11
- status: applied
- severity: P3
- agent: architecture-reviewer, silent-failure-hunter
- category: docs
- confidence: 70
- action_class: corroborated
- file: README.md
- lines: 231-267
- title: READMEs documented the tier token for plan-review only

**Problem:**
The review and lfg rows did not name the token, and the adversarial-reviewer rows listed only some of the signals.

**Fix:**
Both READMEs name the token on all three rows and cite §9d for the signals.

### 12
- status: applied
- severity: P3
- agent: security-sentinel
- category: tie-break-bias
- confidence: 60
- action_class: judgment
- file: plugins/cepa/skills/autonomy/SKILL.md
- lines: 659-665
- title: Text in the diff could argue a risk signal away

**Problem:**
A comment that says a change does not touch payouts could make a signal look unclear, which resolves to Sonnet.

**Fix:**
§9d: a comment that denies a signal is not evidence.

### 13
- status: applied
- severity: P3
- agent: architecture-reviewer
- category: restatement
- confidence: 55
- action_class: judgment
- file: plugins/cepa/commands/plan-review.md
- lines: 101-105
- title: plan-review.md paraphrased §9d's triggers

**Problem:**
The command restated two of the rules in part, and §9d did not say how a plan is judged.

**Fix:**
The command only cites §9d; §9d judges the change a plan would make.

### 14
- status: applied
- severity: P3
- agent: previous-comments-reviewer
- category: continuity
- confidence: 85
- action_class: judgment
- file: memory/tasks.d/2026-07-29-fix-dispatch-model-contract.md
- lines: 5-10
- title: Open and closed shard lines described the retired marker, and opus_pass had no stated relation to dispatch_models

**Problem:**
The open leg 3 limit quoted the old spelling, a closed line recorded the superseded decision with no pointer, and a reader could take `opus_pass` for L113(a).

**Fix:**
Both shard lines updated. The §9f row says `opus_pass` is narrower than the deferred `dispatch_models`.

---

**Summary:** 14 findings (0 P1, 8 P2, 6 P3)
**Next step:** Finding 8 is the owner's decision; the rest are applied.
