---
date: 2026-12-17T13:28:03
scope: fix/matrix/lane-name-repo-suffix
branch: fix/matrix/lane-name-repo-suffix
commit: ceae79c25426b8fe90dc2f23b8395f9337c370a0
agents:
  - learnings-researcher
  - python-reviewer
  - silent-failure-hunter
  - pr-test-analyzer
  - adversarial-reviewer
  - previous-comments-reviewer
summary:
  total: 6
  p1: 0
  p2: 2
  p3: 4
  pending: 0
  ready: 0
  skipped: 0
  applied: 3
  deferred: 3
  completed: 0
agents_skipped:
  - agent: security-sentinel
    reason: "not rostered; no cepa.local.md in this repo"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: true
    signal: "rm removes lanes: a wrong name match removes the wrong lane (Sonnet; no Opus signal, no Opus request)"
  - agent: reliability-reviewer
    dispatched: false
    reason: "no queue, webhook, transaction, lock or external-call code added"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md files exist"
opus_pass: "none — no risk signal and no request (§9d)"
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier is not rostered; nothing deploys from this repo"
  conditions: []
detection_signals:
  matched_docs: 2
  docs_with_detection: 2
  signals_passed: 5
  sources:
    - docs/solutions/logic-errors/a-leg-that-runs-a-fenced-block-selects-it-by-a-line-no-mutant-edits.md
    - docs/solutions/logic-errors/a-shard-line-is-flipped-in-the-commit-that-closes-its-item.md
  backfill_candidates: []
  suspect_bullets: 0
  corpus: present
learnings_research: "ok"
---

# Review Findings — 2026-12-17 13:28

PR #177. No P1. The two P2 findings were test gaps; both are applied in the
follow-up commit, with one mutant. `orca-lane.sh` itself needed no logic change.

## Findings

### 1
- status: applied
- severity: P2
- agent: pr-test-analyzer
- category: test-gap
- confidence: 80
- action_class: mechanical
- file: scripts/check-orca-lane.sh
- lines: 725-760
- title: no case runs the name action while Orca shows the suffix

**Problem:**
Every suffixed `name` case only checked the skip. The real path is a rename after which Orca shows `<lane> (<repo>)`: the post-set re-list must read `fixed <lane>`, and a second run must be a no-op. A regression there would show only as a live `name` failure.

**Fix:**
Added `SUFFIX NAME proves a rename Orca shows with the suffix` and the second-run no-op, both in stub mode `reposuffix`.

### 2
- status: applied
- severity: P2
- agent: pr-test-analyzer
- category: test-gap
- confidence: 75
- action_class: mechanical
- file: scripts/check-orca-lane.sh
- lines: 725-760
- title: no case covers a repo name that is not a plain name

**Problem:**
`reponame` prints an empty name for a display name outside the plain-name pattern, so no suffix is stripped. Nothing pinned that fail-closed path, and a fallback to the path basename would pass.

**Fix:**
Stub mode `reponamebad`; cases keep the lane on rm and fail create on the unreadable name. New mutant `suffix-repo-name-unchecked` is killed by exactly those two cases.

### 3
- status: applied
- severity: P3
- agent: adversarial-reviewer, pr-test-analyzer
- category: comment-accuracy
- confidence: 85
- action_class: mechanical
- file: plugins/cepa/scripts/orca-lane.sh
- lines: 180-195
- title: comments said Orca adds the suffix only when another repo has the same lane name

**Problem:**
Live `worktree list --json` shows the suffix on lanes with no twin (`matrix (cepa)`, `ingest (evan-skills)`). Only `beacon` has a cross-repo twin. The code does not depend on the claim.

**Fix:**
The script header, the `lane_name` comment, the stub comment, the check header and the autonomy line now say Orca shows the suffix, always on a clash and on other lanes too.

### 4
- status: deferred
- severity: P3
- agent: adversarial-reviewer, silent-failure-hunter
- category: operator-message
- confidence: 90
- action_class: judgment
- file: plugins/cepa/scripts/orca-lane.sh
- lines: 1575-1580
- title: a suffix that is not this repo's current name reads as '?' and the message hides the real name

**Problem:**
Live data: `renewal (calendar-sync)` sits in the repo now named `m365-manager-sync` (a stale suffix after a repo rename). `rm renewal` is kept with "the sidebar shows it as '?'", which hides the real name; `name` skips fixed lanes, so no script action repairs it. Stripping any `(…)` would be wrong (mutant `suffix-any-repo` pins that).

**Fix:**
Name the stored name in the kept line, or say in the Ending line that a suffix other than this repo's Orca name is not read and the operator renames the lane in Orca. Needs a decision on the wording and on whether `safe()` may echo the name.

### 5
- status: deferred
- severity: P3
- agent: silent-failure-hunter, adversarial-reviewer
- category: latent-gap
- confidence: 70
- action_class: judgment
- file: plugins/cepa/scripts/orca-lane.sh
- lines: 868-880
- title: reponame's plain-name pattern is narrower than Orca's repo names

**Problem:**
A repo display name with `&` or `+` gets an empty name, so create makes the lane and then fails on `nu (A&B)` read as `?` (resumable, no data loss). Every current repo name matches, so it is latent.

**Fix:**
Widen the pattern, or have `reponame` fail loudly with the reason in the Ending line.

### 6
- status: deferred
- severity: P3
- agent: pr-test-analyzer
- category: test-gap
- confidence: 55
- action_class: mechanical
- file: scripts/fixtures/orca-lane-stub.py
- lines: 65-80
- title: stub suffix skips main rows and create's poll path is untested with suffixed rows

**Problem:**
Live Orca suffixes main rows too (`main (cepa)`); the stub does not, and no `createlate,reposuffix` case exists. Main is excluded everywhere it matters, and the poll uses the same reader, so no bug is shown.

**Fix:**
Add a main-row suffix and one `createlate,reposuffix` case if the poll path changes.

---

**Summary:** 6 findings (0 P1, 2 P2, 4 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
