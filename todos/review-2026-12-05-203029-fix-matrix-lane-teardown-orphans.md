---
date: 2026-12-05T20:30:29
scope: pr:#172
branch: fix/matrix/lane-teardown-orphans
agents:
  - adversarial-reviewer
  - previous-comments-reviewer
  - silent-failure-hunter
  - pr-test-analyzer
  - comment-analyzer
config: "no cepa.local.md in this repo: stack inferred (bash + Python stdlib scripts); scope PR #172 head 9d37300"
agents_skipped:
  - agent: learnings-researcher
    reason: "docs/solutions/ is gitignored and absent in this lane; no corpus to search"
  - agent: security-sentinel
    reason: "no cepa.local.md roster; no auth, secrets or network surface; adversarial-reviewer covered the chown advice and the find scan"
  - agent: architecture-reviewer
    reason: "no cepa.local.md roster; one script's internal step and two doc paragraphs, no module boundary changed"
  - agent: python-reviewer
    reason: "no cepa.local.md roster; the only Python is test code and a stub"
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
    signal: "diff is about 380 lines and adds a refusal on lane removal plus a destructive docker recipe"
  - agent: reliability-reviewer
    dispatched: false
    reason: "signal absent: no queue, webhook or transaction; bounded local CLI calls only"
  - agent: previous-comments-reviewer
    dispatched: true
    signal: "todos/review-*.md exist; PR #170's findings and residual shard touch orca-lane.sh"
agents_failed: []
learnings_research: "skipped — docs/solutions/ absent (gitignored)"
deploy_verdict:
  verdict: not-evaluated
  basis: "deployment-verifier skipped — nothing deploys from this repo"
  conditions: []
detection_signals:
  passed: 0
  source_docs: 0
  backfill_candidates: 0
  suspect_bullets: 0
  corpus: not-consulted
summary:
  total: 19
  p1: 0
  p2: 9
  p3: 10
  pending: 0
  ready: 0
  skipped: 0
  applied: 16
  deferred: 3
  completed: 0
---

# Review Findings — 2026-12-05 20:30 — PR #172 `lane-teardown-orphans`

Applied fixes are pinned by `RM a …` L122 cases in `scripts/check-orca-lane.sh` and calibrated `own-*` mutants in `scripts/check-orca-lane-controls.sh`.

### 1
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: correctness
- confidence: 85
- action_class: judgment
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_own_scan
- title: The ownership scan refused lanes Orca can delete

**Problem:**
Deleting an entry needs write access to its parent, not ownership of the entry. `! -uid` flagged a root-owned file in a directory the caller owns, which Orca can delete, so `rm` refused a removable lane.

**Fix:**
The scan now lists only directories that block a recursive delete: not readable, not searchable, or not writable and not empty. Cases "RM a directory that blocks a delete is refused before rm" (an empty 0555 directory and one inside a blocked one are not listed) and "RM a lane with only a root-like file in a writable directory is removed"; mutants `own-empty-flagged`, `own-no-prune`.

### 2
- status: applied
- severity: P2
- agent: adversarial-reviewer
- category: correctness
- confidence: 60
- action_class: judgment
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_own_scan fix text
- title: The fix text did not say to stop the stack first

**Problem:**
The pre-scan runs before the archive hook stops the stack, so a running container can write new root-owned files after the chown, and the refusal repeats.

**Fix:**
The fix text now starts "stop the lane's stack first (a running container can write more)". The case asserts the full text.

### 3
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: silent-failure
- confidence: 85
- action_class: corroborated
- file: plugins/cepa/scripts/orca-lane.sh
- lines: post-rm re-scan
- title: A failed re-scan after a failed rm was dropped

**Problem:**
The post-rm branch acted only on return 1. A timed-out or failed re-scan fell through to the plain "may be kept" failure, and the reason was lost. comment-analyzer found the same gap in the header.

**Fix:**
Return 2 now fails with the scan's reason and a manual `find` command. Case "RM a runtime_error with a failed re-scan names the scan"; mutant `own-post-rc2-ok`.

### 4
- status: applied
- severity: P2
- agent: silent-failure-hunter
- category: silent-failure
- confidence: 80
- action_class: corroborated
- file: plugins/cepa/skills/lane-stack/SKILL.md
- lines: contract item 2 sh block
- title: The archive recipe hid a failed down or image list, and broke in a Makefile

**Problem:**
`ids=$(docker image ls … | sort -u)` took `sort`'s status, so a daemon error read as "no images". The `|| echo` said every failure was "still in use". adversarial-reviewer (F5) added that the recipe fails silently as separate Makefile lines, because each line is its own shell and make expands `$ids`.

**Fix:**
The recipe now uses `set -e`, a separate `image ls`, and the message "docker kept some of these images". The text says to run it as one script, and that only docker's refusal is soft.

### 5
- status: applied
- severity: P2
- agent: comment-analyzer
- category: docs
- confidence: 80
- action_class: mechanical
- file: plugins/cepa/skills/autonomy/SKILL.md
- lines: §12b rule 2
- title: The archive recipe was restated in four places

**Problem:**
autonomy §12b rule 2, the orca-lane.sh IMAGES header and the orca.yaml example comment all repeated the flags. Lane-stack item 2 owns them.

**Fix:**
The three places now cite contract item 2 and do not repeat the flags.

### 6
- status: applied
- severity: P2
- agent: comment-analyzer
- category: docs
- confidence: 70
- action_class: mechanical
- file: plugins/cepa/scripts/orca-lane.sh
- lines: IMAGES header
- title: "The same … image rm that step 8 runs" overstated

**Problem:**
Step 8 also proves the project and skips images in use. The archive recipe only filters by label.

**Fix:**
The line now says only that the archive removes the images and `rm` is the backstop. The lane-stack text says "also by label and never forced".

### 7
- status: applied
- severity: P2
- agent: pr-test-analyzer
- category: test-coverage
- confidence: 85
- action_class: mechanical
- file: scripts/check-orca-lane.sh
- lines: L122 cases
- title: The find timeout and find failure branches were untested

**Problem:**
If the 124/137 branch or the failure branch were deleted, a hung or failed scan could read as "nothing found", and rm would go ahead.

**Fix:**
A `find` stub on PATH (`STUB_FIND=<rc>`) added cases "RM a find that times out refuses" and "RM a find that fails refuses with its reason", with mutants `own-timeout-ok` and `own-findfail-ok`.

### 8
- status: applied
- severity: P2
- agent: pr-test-analyzer
- category: test-coverage
- confidence: 80
- action_class: mechanical
- file: scripts/check-orca-lane.sh
- lines: L122 cases
- title: The pre-rm unknown-result branch had no mutant and no ending-line check

**Problem:**
`*) kept` could turn into a no-op and no case would fail.

**Fix:**
Mutant `own-pre-rc2-ok`. The id, timeout and find-failure cases assert the ending line.

### 9
- status: applied
- severity: P2
- agent: pr-test-analyzer
- category: correctness
- confidence: 70
- action_class: mechanical
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_own_scan find -printf
- title: A newline in a container-written name split one path into two records

**Problem:**
`%P\n` records made the count wrong and could break the awk field split.

**Fix:**
find now prints NUL-separated records. `tr '\n\0' '?\n'` turns a newline in a name into `?`, and `PIPESTATUS[0]` keeps find's exit code.

### 10
- status: applied
- severity: P3
- agent: pr-test-analyzer
- category: test-coverage
- confidence: 65
- action_class: mechanical
- file: scripts/check-orca-lane.sh
- lines: post-rm case
- title: The sort order and the 5-path cap were not asserted

**Problem:**
The post-rm case checked only that `extra0` was present.

**Fix:**
The case asserts the exact first five names in byte order and `and 2 more`. Mutants `own-no-sort` and `own-no-count`.

### 11
- status: applied
- severity: P3
- agent: adversarial-reviewer
- category: correctness
- confidence: 70
- action_class: mechanical
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_own_scan fix text
- title: The chown advice did not quote the lane path and followed symlinks

**Problem:**
A lane path with a space would split. `chown -R` follows symlinks.

**Fix:**
The path is quoted with `printf %q`. The command is now `chown -hR … && chmod -R u+rwX`.

### 12
- status: applied
- severity: P3
- agent: adversarial-reviewer
- category: reliability
- confidence: 50
- action_class: mechanical
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_own_scan list
- title: `sort | head` could take SIGPIPE under a later pipefail

**Problem:**
`head` closes the pipe early.

**Fix:**
Changed to `awk 'NR <= 5'`, which reads all of its input.

### 13
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: silent-failure
- confidence: 60
- action_class: mechanical
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_own_scan
- title: find's stderr was discarded, so a failure had no reason

**Problem:**
`2>/dev/null` dropped the cause.

**Fix:**
stderr now goes to the run's temp dir, and its first line (stripped) goes into the refusal. The case asserts `find exit 1: find: stub failure`.

### 14
- status: applied
- severity: P3
- agent: silent-failure-hunter
- category: docs
- confidence: 55
- action_class: mechanical
- file: plugins/cepa/scripts/orca-lane.sh
- lines: OWNERSHIP header
- title: `-xdev` skips a mount inside the lane, and the header did not say so

**Problem:**
A blocking directory on a nested mount is not seen.

**Fix:**
The header states this limit.

### 15
- status: applied
- severity: P3
- agent: comment-analyzer
- category: docs
- confidence: 65
- action_class: mechanical
- file: plugins/cepa/scripts/orca-lane.sh
- lines: rm steps 5b/5c, OWNERSHIP
- title: Header order, count wording and the unmeasured trash claim

**Problem:**
The header said 5c comes after the ignored-file list, but the code runs it before. It said "then a count" for every run. It stated Orca's trash behavior as measured, but this repo did not measure it.

**Fix:**
5c now says "before the ignored-file list of 5b". The count reads "`and N more` when there are more". The claim now says it was reported by farmtender's session and was not re-measured here.

### 16
- status: applied
- severity: P3
- agent: comment-analyzer
- category: docs
- confidence: 55
- action_class: mechanical
- file: plugins/cepa/skills/lane-stack/SKILL.md
- lines: contract item 2
- title: The refusal message named every image as kept

**Problem:**
`docker image rm a b c` removes what it can and then fails.

**Fix:**
The message reads "docker kept some of these images:".

### 17
- status: deferred
- severity: P3
- agent: adversarial-reviewer
- category: correctness
- confidence: 65
- action_class: judgment
- file: plugins/cepa/scripts/orca-lane.sh
- lines: post-rm re-scan
- title: The post-rm re-scan cannot see a lane Orca already moved to its trash

**Problem:**
In the reported incident the lane left its path, so `[ -d "$r_path" ]` skips the re-scan, and the plain failure follows. The `rmroot` stub leaves the lane in place.

**Fix:**
The limit is stated in the OWNERSHIP header. Scanning Orca's trash needs its location, measured on a live Orca. Filed in `memory/tasks.d/2026-12-05-fix-matrix-lane-teardown-orphans.md`.

### 18
- status: deferred
- severity: P3
- agent: adversarial-reviewer
- category: correctness
- confidence: 60
- action_class: judgment
- file: plugins/cepa/scripts/orca-lane.sh
- lines: cepa_ln_dk_rm
- title: An image ID with two tags is refused by `docker image rm` without --force

**Problem:**
Both the archive recipe and step 8 remove by ID. Docker refuses an ID that more than one repository references, so such an image stays even when nothing uses it.

**Fix:**
The lane-stack text names it. A fix would remove by `repo:tag` reference. Filed in the residual shard.

### 19
- status: deferred
- severity: P3
- agent: previous-comments-reviewer
- category: process
- confidence: 55
- action_class: judgment
- file: memory/tasks.d/2026-12-05-fix-matrix-lane-teardown-orphans.md
- lines: new
- title: L122 has no shard line; the punch-list line is tools-bot's

**Problem:**
`git grep -n 'L122\b' -- memory/tasks.d/` finds no line to flip.

**Fix:**
This branch files its own residual shard. tools-bot writes the punch-list line.

---

**Summary:** 19 findings (0 P1, 9 P2, 10 P3)
**Next step:** Run `/cepa:triage` (batch auto-apply by default; pass `interactive` for one-at-a-time).
