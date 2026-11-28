---
date: 2026-11-28T15:16:06
scope: fix/matrix/runtime-issue-reset
branch: fix/matrix/runtime-issue-reset
agents:
  - security-sentinel
  - adversarial-reviewer
  - previous-comments-reviewer
  - silent-failure-hunter
  - pr-test-analyzer
  - comment-analyzer
summary:
  total: 14
  p1: 0
  p2: 5
  p3: 9
  pending: 0
  ready: 0
  skipped: 0
  applied: 11
  deferred: 3
  completed: 0
agents_skipped:
  - agent: performance-oracle
    rule: "no cepa.local.md roster; no ORM, query or frontend code"
  - agent: python-reviewer
    rule: "no cepa.local.md roster; the embedded python is a yaml.safe_load extractor covered by the test and silent-failure passes"
  - agent: data-integrity-guardian
    rule: "no migrations, transactions or data stores in diff"
  - agent: architecture-reviewer
    rule: "no cepa.local.md roster; no module-boundary change"
  - agent: schema-drift-detector
    rule: "no models, migrations, serializers, forms or admin in diff"
  - agent: frontend-reviewer
    rule: "no templates/JS/CSS in diff"
  - agent: deployment-verifier
    rule: "CI workflow and repo tooling only; no deploy surface, dependency, Docker, env or migration change"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: true
    signal: "diff is about 510 lines"
  - agent: reliability-reviewer
    dispatched: false
    reason: "the external-API failure paths were assigned to the adversarial and silent-failure passes to bound cost"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md exist; memory/tasks.d entries (L109 source shard) touch the diff"
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier skipped: CI workflow and repo tooling, no deploy surface"
  conditions: []
detection_signals:
  matched_docs: 0
  docs_with_detection: 0
  signals_passed: 0
  sources: []
  backfill_candidates: []
  suspect_bullets: 0
  corpus: consulted
learnings_research: "skipped — worker run; docs/solutions grep for runtime-deprecation / tracking issue / escalat returned 0 files (grep -rli over docs/solutions)"
---

# Review Findings — 2026-11-28 (PR #160)

No `cepa.local.md` in this repo: roster inferred from the diff (one GitHub
Actions job's run: block, a new bash test harness, two residual shards).
Reviewed at head ce13604; fixes applied in the next commit on the branch.

## Findings

### 1
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: Correctness
- confidence: 60
- action_class: judgment
- file: .github/workflows/model-pins.yml
- lines: clean-close branch
- title: A clean pass could close the issue while the workflow that hit was skipped as stale

**Problem:** the close needed only inspected>0 and unread==0. A commit that
touches any workflow file skips the hitting workflow as stale, so the pass
reads clean and the clock resets with nothing fixed.

**Fix:** the issue body and each hit comment carry `hit-workflow-ids:`. The
close reads the newest one back and closes only when every id was READ in
this run; no line means no close. Cases clean-push-skipped, clean-push-hitw2,
clean-push-noids, clean-push-bodyids; mutants ignore-hit-ids, no-body-fallback.

### 2
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: Silent failure
- confidence: 45
- action_class: mechanical
- file: .github/workflows/model-pins.yml
- lines: annotations read
- title: Annotations were read from page 1 only, so a warning on page 2 would now close the issue

**Problem:** the annotations endpoint returns 30 per page; a hit past page 1
read as clean, which this PR turns into a close.

**Fix:** `--paginate` on the annotations call. Case hit-push-page2, mutant
first-page-only.

### 3
- status: applied
- severity: P3
- agent: security-sentinel
- category: Security
- confidence: 70
- action_class: mechanical
- file: .github/workflows/model-pins.yml
- lines: find_issue
- title: The tracking issue was matched by title alone on a public repo

**Problem:** anyone could open an issue with the title and so carry the clock,
be closed by the bot, or push the real issue off the first page.

**Fix:** `creator=github-actions%5Bbot%5D` server-side plus a
`.user.login == "github-actions[bot]"` check in the jq. Checked live: the
filter returns 61 for "mutation sweep is failing". Case jq-shape.

### 4
- status: applied
- severity: P3
- agent: previous-comments-reviewer, silent-failure-hunter, adversarial-reviewer
- category: Correctness
- confidence: 70
- action_class: corroborated
- file: .github/workflows/model-pins.yml
- lines: find_issue
- title: With duplicate open issues the newest was used, so an older one kept a stale clock

**Problem:** `.[0]` is the newest match; a clean pass closed only it.

**Fix:** `min_by(.number)`: the oldest wins, so a duplicate can only make
escalation earlier. Each later clean push closes the next one.

### 5
- status: applied
- severity: P3
- agent: adversarial-reviewer, silent-failure-hunter, security-sentinel
- category: Reliability
- confidence: 80
- action_class: corroborated
- file: .github/workflows/model-pins.yml
- lines: close block
- title: Comment-then-close repeated a comment on every push while the close failed

**Problem:** a failing PATCH after a posted comment added one more comment per
clean push, and a failing comment blocked the close.

**Fix:** close first, comment after; a failed comment only warns. Cases
clean-push-closefail, clean-push-commentfail.

### 6
- status: applied
- severity: P2
- agent: silent-failure-hunter, pr-test-analyzer
- category: Test coverage
- confidence: 85
- action_class: corroborated
- file: scripts/check-runtime-deprecation.sh
- lines: stub
- title: The harness never exercised "skipped workflows do not block the close"

**Problem:** the stub served one workflow at tip, so a mutant that gated the
close on zero skips survived.

**Fix:** a two-workflow scenario with a stale second run and a compare stub.
Case clean-push-skipped, mutant skips-block-close.

### 7
- status: applied
- severity: P2
- agent: pr-test-analyzer
- category: Test coverage
- confidence: 80
- action_class: mechanical
- file: scripts/check-runtime-deprecation.sh
- lines: stub and cases
- title: Guards had no isolating case: the ref half, comment failure, create title and body, jq shape

**Problem:** the GITHUB_REF half had no hit-side case or mutant; the stub
could not fail a comment, did not record the create title, and did not check
that a body file existed.

**Fix:** cases hit-push-otherref, clean-push-commentfail, jq-shape; the stub
logs the title and the body's ids and flags an empty body; mutants
close-on-other-ref, spliced-title.

### 8
- status: applied
- severity: P3
- agent: pr-test-analyzer, silent-failure-hunter
- category: Test coverage
- confidence: 70
- action_class: corroborated
- file: scripts/check-runtime-deprecation.sh
- lines: mutants
- title: A mutant counted as killed when any case failed; no boundary or zero-annotation case

**Problem:** a crashing mutant proved nothing about its guard; -gt vs -ge
and the zero-annotation clean shape were unpinned; a zero-case run exited 0.

**Fix:** each mutant names its killer case and must turn that case red; cases
hit-push-at-bound, hit-push-past-bound, clean-push-zero; mutants
escalate-at-bound, no-digits-check; rc requires at least one case.

### 9
- status: applied
- severity: P2
- agent: comment-analyzer
- category: Comment accuracy
- confidence: 70
- action_class: mechanical
- file: .github/workflows/model-pins.yml
- lines: check job, harness step
- title: The harness step's comment credited the stub, not the read-only token, for its safety

**Problem:** the step runs PR-head code in the check job; what bounds it is the
`contents: read` token, not the stub.

**Fix:** reworded to name the token.

### 10
- status: applied
- severity: P3
- agent: comment-analyzer
- category: Comment accuracy
- confidence: 85
- action_class: mechanical
- file: .github/workflows/model-pins.yml
- lines: ESCALATE_AFTER_DAYS comment; not-filing message; harness header
- title: Stale wording after the change: "reddening a PR", the fork-token reason, header trailers, hardcoded 21

**Problem:** several texts still described the old behavior or restated a
value.

**Fix:** the comment says "the default branch"; the message says "not a push
to <tip>"; the harness header names both trailers and carries the live probe;
cases read the bound from the extracted env.

### 11
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: Silent failure
- confidence: 70
- action_class: mechanical
- file: .github/workflows/model-pins.yml
- lines: hit-path writes
- title: Failed issue writes on the hit path omitted the API error

**Problem:** a 403 and a 5xx printed the same warning.

**Fix:** both warnings append the first line of stderr.

### 12
- status: deferred
- severity: P3
- agent: adversarial-reviewer
- category: Reliability
- confidence: 70
- action_class: judgment
- file: .github/workflows/model-pins.yml
- lines: runtime-deprecation job
- title: Two near-simultaneous pushes during a hit with no issue can each file one

**Problem:** the workflow has no concurrency group; both runs see no issue and
both create.

**Fix:** oldest-wins (finding 4) keeps the clock honest and a later clean pass
closes them one per push. A job-level concurrency group would prevent it but
cancels pending runs on main; left as a decision. Residual shard entry.

### 13
- status: deferred
- severity: P3
- agent: adversarial-reviewer, silent-failure-hunter
- category: Reliability
- confidence: 35
- action_class: mechanical
- file: .github/workflows/model-pins.yml
- lines: find_issue
- title: The lookup reads one page of 100 open bot issues

**Problem:** past 100 open bot-filed issues the tracking issue could fall off.

**Fix:** the creator filter makes this need 100 open bot issues (2 bot issues
exist in total today); not paginated. Residual shard entry.

### 14
- status: deferred
- severity: P3
- agent: previous-comments-reviewer
- category: Behavior note
- confidence: 60
- action_class: judgment
- file: .github/workflows/model-pins.yml
- lines: clean-close branch
- title: The reset lags the fixing merge by at least one push

**Problem:** the bump commit touches workflow files, so every run is stale on
that push; the close comes when the hitting workflows have run again.

**Fix:** none needed; written down so the lag is not read as a bug. Residual
shard entry.

---

**Summary:** 14 findings (0 P1, 5 P2, 9 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
