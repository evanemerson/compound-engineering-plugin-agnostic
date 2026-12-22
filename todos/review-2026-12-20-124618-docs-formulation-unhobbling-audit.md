---
date: 2026-12-20T12:46:18
scope: docs/formulation/unhobbling-audit
branch: docs/formulation/unhobbling-audit
commit: 2d4e5acdef7fcc37615ff77eb4787b3e3509b219
agents:
  - learnings-researcher
  - security-sentinel
  - architecture-reviewer
  - silent-failure-hunter
  - adversarial-reviewer
  - previous-comments-reviewer
summary:
  total: 29
  p1: 2
  p2: 18
  p3: 9
  pending: 0
  ready: 0
  skipped: 0
  applied: 27
  deferred: 2
  completed: 0
agents_skipped: []
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: true
    signal: "diff over 300 changed lines (6,425 added)"
  - agent: reliability-reviewer
    dispatched: false
    reason: "no queue, webhook, transaction, lock or external-call code"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md files exist"
opus_pass: "none — ordinary docs change; every agent ran on Sonnet"
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier is not rostered; nothing deploys from this repo"
  conditions: []
detection_signals:
  matched_docs: 1
  docs_with_detection: 1
  signals_passed: 0
  sources:
    - docs/solutions/logic-errors/cross-cutting-policy-must-be-cited-once-not-restated-at-every-site.md
  backfill_candidates: []
  suspect_bullets: 0
  corpus: present
learnings_research: "ok"
---

# Review Findings — 2026-12-20 12:46

PR #178 (docs only: the unhobbling-harness audit). cepa.local.md is not in this lane (gitignored); the roster was
read from the main checkout's copy. The researcher matched one solution doc and judged its Detection section
tangential, so no signal was passed. The two P1s were measurement defects that changed the report's headline
numbers; both are fixed and the numbers re-measured.

### 1
- status: applied
- severity: P1
- agent: silent-failure-hunter, adversarial-reviewer
- category: measurement
- confidence: 80
- action_class: corroborated
- file: docs/audits/2026-12-20-unhobbling/tools/roles.py
- lines: 1-40
- title: Role counts were about 3x too high and read only a 120-char prefix

**Problem:**
The classifier counted the same session once per Orca profile copy (12,312 of 18,453 files were copies), matched names only in the first 120 chars, and swallowed errors. The report's '3 coord sessions, 5,667 bot and worker sessions' came from it.

**Fix:**
Rewritten: one copy per session id, system-reminder blocks stripped, bots classified by folder first, files with no user message and parse errors printed. December now: 0 coordinator sessions, 1 terminal tabN, 1,890 bot and worker sessions; and 516 of 699 worker prompts still use tabN names, so the proposed file keeps the naming rule.

### 2
- status: applied
- severity: P1
- agent: silent-failure-hunter, adversarial-reviewer
- category: measurement
- confidence: 75
- action_class: corroborated
- file: docs/audits/2026-12-20-unhobbling/tools/spend.py
- lines: 1-45
- title: Spend shares and the 4.7% saving rested on an unchecked dedupe and an unstated denominator

**Problem:**
None ids collapsed, the first streaming line was kept, files were filtered by mtime not message time, errors were swallowed, and the 4.7% figure mixed a session count from another probe and never showed its denominator.

**Fix:**
Dedupe on (message id, request id), keep the last usage, filter on message timestamp, print files/bad lines/missing ids. measurements.md §4 now shows 4,811M weighted input, every group row, and the saving sum (about 3.0%) with its assumptions.

### 3
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: boundary
- confidence: 80
- action_class: judgment
- file: docs/audits/2026-12-20-unhobbling/proposed-global-CLAUDE.md
- lines: 13-20,58-62
- title: Proposed file dropped the solo-session merge limit

**Problem:**
Today's rule stops a solo session from merging or deploying a PR it did not create; the proposed text made merging a solo duty.

**Fix:**
Solo line restored; the merge section is now for repo bots and owners of the PR.

### 4
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: boundary
- confidence: 85
- action_class: judgment
- file: docs/audits/2026-12-20-unhobbling/proposed-global-CLAUDE.md
- lines: various
- title: Proposed file told workers to ask with AskUserQuestion

**Problem:**
Working style said 'Under Orca, ask with one AskUserQuestion', against the worker rule (Orca ask).

**Fix:**
Working style now says a worker asks its coordinator with Orca ask.

### 5
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: boundary
- confidence: 75
- action_class: judgment
- file: docs/audits/2026-12-20-unhobbling/proposed-global-CLAUDE.md
- lines: Workers section
- title: 'The Handoff block is sent, never only printed' was dropped

**Problem:**
Without it a worker can print the block and stall its coordinator.

**Fix:**
Restored, with the Report-to and no-preamble cases.

### 6
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: completeness
- confidence: 90
- action_class: corroborated
- file: docs/audits/2026-12-20-unhobbling-harness-audit.md
- lines: §11
- title: Change #1 depended on two docs that do not exist

**Problem:**
terminal-roles.md and email-drafts.md were named but not created; swapping first would lose the email rules.

**Fix:**
Change #1 is now an ordered checklist: back up, create both docs from named sections, then swap. The docs stay out of this public repo (private text).

### 7
- status: applied
- severity: P3
- agent: adversarial-reviewer
- category: completeness
- confidence: 70
- action_class: corroborated
- file: docs/audits/2026-12-20-unhobbling/proposed-global-CLAUDE.md
- lines: various
- title: Some can't-see facts were cut without a pointer

**Problem:**
lanes.md had no pointer; the 'a worktree of the other repo is not an exemption' sentence and the base-moves-during-CI merge exception were gone.

**Fix:**
All three restored as one line each.

### 8
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: accuracy
- confidence: 85
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling-harness-audit.md
- lines: §1, §4, §11
- title: Review-roster share was overstated

**Problem:**
20%/27% included pr-review-toolkit; '10-15% saving' had no basis.

**Fix:**
Roster 17.0%/22.1%, all review agents 21.0%/27.4%; the unsupported range is removed.

### 9
- status: applied
- severity: P2
- agent: architecture-reviewer
- category: accuracy
- confidence: 90
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling/verdicts.md
- lines: C1, O2
- title: Roster counted twice and in two different ways

**Problem:**
previous-comments-reviewer is one of the conditional three; C1 and O2 disagreed.

**Fix:**
Numbers dropped; the rows name the parts instead.

### 10
- status: applied
- severity: P2
- agent: architecture-reviewer
- category: contract-gap
- confidence: 75
- action_class: corroborated
- file: docs/audits/2026-12-20-unhobbling/verdicts.md
- lines: C9
- title: Moving autonomy sections ignored the checkers that read the file

**Problem:**
check-model-pins.sh and the Orca control suites read autonomy/SKILL.md; many files cite §9f and §12b.

**Fix:**
C9 is now 'defer', with the re-point, pointer and controls preconditions.

### 11
- status: applied
- severity: P2
- agent: architecture-reviewer
- category: contract-gap
- confidence: 80
- action_class: corroborated
- file: docs/audits/2026-12-20-unhobbling/verdicts.md
- lines: cepa section
- title: Proposed cepa changes omitted release mechanics

**Problem:**
Manifest bump, checker runs, controls and shard flips were not stated.

**Fix:**
A Mechanics note covers every cepa row; report §11 points to it.

### 12
- status: applied
- severity: P2
- agent: architecture-reviewer
- category: accuracy
- confidence: 70
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling/verdicts.md
- lines: C2
- title: C2 ignored the existing Sonnet pin and gated-mode scope

**Problem:**
Build subagents are already pinned to Sonnet; the default applies in gated mode.

**Fix:**
C2 now names gated mode, the pin, and keeps the spec reviewer.

### 13
- status: applied
- severity: P2
- agent: architecture-reviewer
- category: traceability
- confidence: 70
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling-harness-audit.md
- lines: §11
- title: Ranked changes did not trace to verdict rows

**Problem:**
#5 had no row; #7 mixed owners.

**Fix:**
Added C12 and a Verdicts column on every §11 row.

### 14
- status: applied
- severity: P3
- agent: architecture-reviewer
- category: accuracy
- confidence: 60
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling/verdicts.md
- lines: C4, C5
- title: C4 called the shard probe a CI gate; C5 picked the costlier fix

**Problem:**
probe-shard-lag.py is not a gate; the count rule prefers removing counts.

**Fix:**
C4 list corrected; C5 says remove prose counts first.

### 15
- status: applied
- severity: P3
- agent: architecture-reviewer
- category: accuracy
- confidence: 55
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling/verdicts.md
- lines: C8
- title: C8 overstated the P1 contradiction

**Problem:**
It bites in gated mode only.

**Fix:**
Reworded to 'ambiguous in gated mode'.

### 16
- status: applied
- severity: P2
- agent: security-sentinel
- category: privacy
- confidence: 85
- action_class: corroborated
- file: docs/audits/2026-12-20-unhobbling/inventory.csv
- lines: label column
- title: Global CLAUDE.md and global-rules text were published row by row

**Problem:**
The masking covered SOULs, MEMORY and evan-skills but not the global files.

**Fix:**
Global-file rows now carry '(private text) section N' labels only.

### 17
- status: applied
- severity: P2
- agent: security-sentinel
- category: privacy
- confidence: 85
- action_class: judgment
- file: docs/audits/2026-12-20-unhobbling/proposed-global-CLAUDE.md
- lines: whole file
- title: Proposed global file and the raw global prompt-audit output publish private operating rules

**Problem:**
They are the deliverable of change #1, but the repo is public and the branch is already pushed.

**Fix:**
Evan decided on 2026-12-21: both files are removed from the branch and kept private (attached to item 817); every link now says so. A fresh scan of the whole PR diff (8-word runs against the private sources, quoted phrases, emails, IPs, keys, ids) found eight more rows that copied private wording; they are paraphrased. Git history still holds the earlier commits.

### 18
- status: applied
- severity: P2
- agent: security-sentinel
- category: privacy
- confidence: 90
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling/tools/
- lines: various
- title: Orca profile id hard-coded in tools and inventory

**Problem:**
The id confirms layout and auth location.

**Fix:**
Tools use home-relative globs; inventory paths show <profile-id>.

### 19
- status: deferred
- severity: P2
- agent: security-sentinel
- category: safety
- confidence: 75
- action_class: judgment
- file: docs/audits/2026-12-20-unhobbling/evals/run1.sh
- lines: 1-34
- title: Eval sandbox is not a wall

**Problem:**
The real profile is the config dir, the network is open, absolute paths are readable.

**Fix:**
Header now states the limits; stubs are asserted; budget capped at USD 3. A real wall (read-only bind) was blocked by auto mode; Evan decides whether evals run.

### 20
- status: applied
- severity: P3
- agent: security-sentinel
- category: safety
- confidence: 60
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling/evals/run1.sh
- lines: 15-19
- title: Run id and sandbox path unvalidated before rm -rf

**Problem:**
A crafted id could traverse.

**Fix:**
Run id and sandbox path are validated; placeholders became required env vars.

### 21
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: measurement
- confidence: 60
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling/tools/autoload.py
- lines: 1-20
- title: Autonomy load count is a lower bound stated as a fact

**Problem:**
Only top-level Skill/Read calls are seen.

**Fix:**
Probe and report say 'at least'; sessions deduped across profiles.

### 22
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: measurement
- confidence: 55
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling/tools/startcost.py
- lines: 5-40
- title: startcost scaled parts by a ratio that inflates when parts are missing

**Problem:**
The per-part ratio was API tokens over found chars.

**Fix:**
Fixed 2.61 chars/token, fails without usage or instructions, prints the unaccounted rest.

### 23
- status: deferred
- severity: P2
- agent: silent-failure-hunter
- category: measurement
- confidence: 60
- action_class: judgment
- file: docs/audits/2026-12-20-unhobbling/tools/inventory.py
- lines: 50-75
- title: Inventory block splitter merges a paragraph into the bullet before it and drops a fence after a heading

**Problem:**
Row counts and tags can drift between neighbours; references/ files are not globbed.

**Fix:**
Deferred: the inventory is a heuristic map and no verdict rests on a single row count. Fix before reusing it for a later audit.

### 24
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: accuracy
- confidence: 70
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling/measurements.md
- lines: §6
- title: Booster word list in prose did not match the probe

**Problem:**
The probe also counts NOT, DO NOT, REQUIRED.

**Fix:**
Prose lists the probe's words and says NOT makes it count high.

### 25
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: measurement
- confidence: 70
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling/tools/check-quotes.py
- lines: 20
- title: Quote checker passed with zero quotes

**Problem:**
An empty or untagged input printed 0/0 and exited 0.

**Fix:**
Exits 1 when no quote was checked. Curly-quote tags are still not parsed (they would be skipped, not passed).

### 26
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: safety
- confidence: 75
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling/evals/stub.py
- lines: 10-30
- title: Stub succeeded silently on unmatched commands

**Problem:**
A missing fixture looked like success.

**Fix:**
Unmatched calls are logged to UNMATCHED.log; SBX_LOG_DIR and SBX_FIXTURES are required.

### 27
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: safety
- confidence: 60
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling/evals/run1.sh
- lines: 23-32
- title: run1.sh ignored copy errors and the run's stop reason

**Problem:**
A truncated run could be graded.

**Fix:**
Copy errors exit; the grader reads is_error and the stop reason.

### 28
- status: applied
- severity: P3
- agent: previous-comments-reviewer
- category: convention
- confidence: 70
- action_class: mechanical
- file: docs/audits/2026-12-20-unhobbling-harness-audit.md
- lines: 3-7
- title: docs/ is gitignored and the PR force-adds it without saying why

**Problem:**
The convention is live in many shards.

**Fix:**
The report header states the force-add is deliberate, with the crypto-inventory precedent.

### 29
- status: applied
- severity: P3
- agent: previous-comments-reviewer, architecture-reviewer
- category: residuals
- confidence: 50
- action_class: corroborated
- file: memory/tasks.d/2026-12-20-docs-formulation-unhobbling-audit.md
- lines: 1-20
- title: Open work (evals, deferred findings) had no durable sink

**Problem:**
Item 817 had no shard line.

**Fix:**
Shard added listing the unrun evals and the deferred findings.

---

**Summary:** 29 findings (2 P1, 18 P2, 9 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
