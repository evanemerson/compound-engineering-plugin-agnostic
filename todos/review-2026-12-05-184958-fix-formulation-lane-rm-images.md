---
date: 2026-12-05T18:49:58
scope: pr:#170
branch: fix/formulation/lane-rm-images
agents:
  - learnings-researcher
  - adversarial-reviewer
  - previous-comments-reviewer
  - silent-failure-hunter
  - pr-test-analyzer
  - comment-analyzer
config: "no cepa.local.md in this repo: headless, stack inferred (bash + Python stdlib scripts); scope PR #170 head 5edd1c0"
agents_skipped:
  - agent: security-sentinel
    reason: "no cepa.local.md roster; no auth, secrets or network surface — adversarial-reviewer covered the destructive docker calls"
  - agent: architecture-reviewer
    reason: "no cepa.local.md roster; one script's internal steps, no module boundary changed"
  - agent: python-reviewer
    reason: "no cepa.local.md roster; the only Python is a test stub"
  - agent: performance-oracle
    reason: "no ORM, queries or frontend in the diff"
  - agent: data-integrity-guardian
    reason: "no migrations or data model in the diff"
  - agent: schema-drift-detector
    reason: "no models, migrations or serializers in the diff"
  - agent: frontend-reviewer
    reason: "no templates, JS or CSS in the diff"
  - agent: deployment-verifier
    reason: "nothing deploys from this repo; no config, compose or env file in the diff"
conditional_dispatch:
  - agent: adversarial-reviewer
    dispatched: true
    signal: "diff is about 560 lines and adds destructive docker image removal"
  - agent: reliability-reviewer
    dispatched: false
    reason: "signal absent: no queue, webhook or transaction; bounded local CLI calls only"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md exist; residual shards touch orca-lane.sh"
agents_failed: []
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier skipped — nothing deploys from this repo"
  conditions: []
detection_signals:
  passed: 0
  source_docs: 0
  backfill_candidates: 0
  suspect_bullets: 0
  corpus: "docs/solutions/ absent (gitignored)"
summary:
  total: 14
  p1: 0
  p2: 4
  p3: 10
  pending: 0
  ready: 0
  skipped: 1
  applied: 10
  deferred: 3
  completed: 0
---

# Review Findings — 2026-12-05 18:49 — PR #170 `lane-rm-images`

Applied fixes are pinned by `RM images …` cases in `scripts/check-orca-lane.sh` and calibrated mutants in `scripts/check-orca-lane-controls.sh`.

### 1
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: correctness
- confidence: 65
- action_class: judgment
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_dk_pre
- title: A project name shared with the main checkout could lose its images

**Problem:**
A compose file with a fixed `name:` gives every checkout one project. With the main checkout's containers down, the pre-read saw only the lane's containers, so `rm` would remove images the main checkout still needs.

**Fix:**
A project counts only when its name contains `-wt-`, which lane-stack requires of every lane project; otherwise its images are kept and the line says why. Case "RM images a project without -wt- is kept"; mutant `img-no-wt`.

### 2
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: silent-failure
- confidence: 80
- action_class: corroborated
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_dk_rm image rm
- title: `image rm … || :` hid a call that was never made

**Problem:**
With the rm budget spent, `cepa_ln_dk` returns 2 without running docker; the line then said "asked docker to remove N". adversarial-reviewer found the same (P3-3).

**Fix:**
The return code is read: 2 says no time was left and keeps the images; 124/137 names a timeout in the line. Case "RM images a timed-out removal is named"; mutant `img-rm-rc-ignored`.

### 3
- status: applied
- severity: P3
- agent: adversarial-reviewer
- category: correctness
- confidence: 75
- action_class: corroborated
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_dk_pre read
- title: Tab is IFS white space, so an empty project field shifted the row

**Problem:**
`id\t\t/path` read as proj=/path, which failed the shape check and skipped removal for the whole lane with a wrong reason. silent-failure-hunter found the same.

**Fix:**
Fields are now split on \x1f in both the docker format and `read`. Case "RM images an empty project field does not shift the row".

### 4
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: error-handling
- confidence: 75
- action_class: corroborated
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_dk_pre ps
- title: Every pre-read failure was called "not reachable"

**Problem:**
A timeout or a spent budget read as "docker is not reachable (not running?)".

**Fix:**
rc 2, 124/137 and other failures each get their own line. Case "RM images a timed-out container list is named"; mutant `img-pre-timeout-misworded`.

### 5
- status: applied
- severity: P3
- agent: comment-analyzer
- category: comment-accuracy
- confidence: 80
- action_class: corroborated
- file: plugins/cepa/scripts/orca-lane.sh
- lines: header STATED LIMITS
- title: The worst-case budget sum did not add up and the margin shrank

**Problem:**
The terms summed to 595, not 596; local git work on top could pass 600 s (adversarial-reviewer, previous-comments-reviewer).

**Fix:**
The pre-read bound is 3 s (5 s with the kill); the terms now sum to 593 s and the docker cap is 594 s; the header says step 8 can get no time in the worst case.

### 6
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: error-handling
- confidence: 50
- action_class: mechanical
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_dk_pre printf
- title: A failed temp-file append could hide a sharing row

**Problem:**
An unchecked `printf >>dkrows` could drop the row that marks a project shared.

**Fix:**
The append is checked; a failure skips image removal.

### 7
- status: applied
- severity: P2
- agent: pr-test-analyzer
- category: test-coverage
- confidence: 85
- action_class: mechanical
- file: scripts/check-orca-lane.sh
- lines: RM images
- title: A multi-tag image was not modeled

**Problem:**
Real `image ls` prints one row per tag; the dedup guard had no case.

**Fix:**
The stub prints one row per tag; case "RM images a multi-tag image counts once"; mutant `img-dedup-off`.

### 8
- status: applied
- severity: P3
- agent: pr-test-analyzer
- category: test-coverage
- confidence: 70
- action_class: mechanical
- file: scripts/fixtures/orca-lane-docker-stub.py
- lines: list calls
- title: The stub ignored -a and --no-trunc, and crashed on a filter with no value

**Problem:**
A mutant dropping `-a`/`--no-trunc` would survive; `img-label-any` was killed by a stub exit, not by behavior.

**Fix:**
The stub exits 98 without `-a`/`--no-trunc`, 97 on an unknown call, and a value-less label filter matches every labeled image, so `img-label-any` now shows the over-deletion.

### 9
- status: applied
- severity: P3
- agent: comment-analyzer
- category: comment-accuracy
- confidence: 65
- action_class: mechanical
- file: plugins/cepa/skills/autonomy/SKILL.md
- lines: rule 2
- title: Doc edits restated the contract and overstated the script

**Problem:**
The autonomy and lane-stack edits restated the --rmi rule and said rm removes "any image still labeled".

**Fix:**
autonomy cites lane-stack item 2; both say "the images of the lane's proved compose project" and point at the header for the exceptions; the orca.yaml comment says "e.g.".

### 10
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: error-handling
- confidence: 65
- action_class: mechanical
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_dk_rm message
- title: A refused removal did not say why

**Problem:**
"removal failed, left:" gave no cause.

**Fix:**
The line names docker's usual causes (a tag, a child image, a container) and the command to read the reason.

### 11
- status: skipped
- severity: P2
- agent: silent-failure-hunter
- category: correctness
- confidence: 70
- action_class: judgment
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_dk_rm left
- title: `left` could count an image twice across two projects

**Problem:**
Claimed an image could appear in two projects' re-lists.

**Fix:**
No change: a label key has one value per image, so an image is in at most one project's list.

### 12
- status: deferred
- severity: P3
- agent: pr-test-analyzer
- category: test-coverage
- confidence: 80
- action_class: judgment
- file: scripts/check-orca-lane.sh
- lines: RM images
- title: Some guards still have no case or mutant

**Problem:**
No case for: an image-ID shape miss in `image ls`, the container-list shape guard, the first `image ls` failure, the empty-container branch, the budget guard in `cepa_ln_dk`, the project-name half of the row regex, `cepa_ln_dkshort` past 10, docker not installed; no mutant moves step 8 before the proof (its set spans four legs).

**Fix:**
Add cases and mutants in a follow-up; filed in the shard.

### 13
- status: deferred
- severity: P3
- agent: adversarial-reviewer
- category: correctness
- confidence: 40
- action_class: judgment
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_dk_pre
- title: A project started through a symlink inside the lane counts as the lane's

**Problem:**
Compose records the logical cwd, so `cd <lane>/link` (link pointing outside) labels the project under the lane. Only its unused images can go.

**Fix:**
Stated limit; filed in the shard.

### 14
- status: deferred
- severity: P3
- agent: previous-comments-reviewer
- category: tracking
- confidence: 65
- action_class: judgment
- file: memory/tasks.d
- lines: L121
- title: L121 has no punch-list line yet

**Problem:**
The punch list ends at L120; the header's stated limits are tracked nowhere.

**Fix:**
This branch files its own residual shard; the punch-list line is tools-bot's to write.

---

**Summary:** 14 findings (0 P1, 4 P2, 10 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
