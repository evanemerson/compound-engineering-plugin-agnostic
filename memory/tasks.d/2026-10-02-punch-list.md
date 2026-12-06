# Punch list — 2026-10-02 five-session triage

Built from a triage of five open Claude Code sessions on 2026-10-02. This file
is the tracker. Items are numbered as the user knows them — **do not renumber
them**, even after items close, because the user refers to them by number
across sessions.

Each item carries a `status:` line so `check-residual-integrity.sh` and
`cepa:file-todos` consumers can read state.

---

## Closed

L1. **File the missing handoff for the #75–#78 session.**
   status: completed
   Done 2026-10-02. `docs/handoff/2026-10-02-file-todos-grep-spellings-and-ci-enforcer.md`,
   plus `3e5e974` recording that a concurrent session resolved.

L2. **Write back the four OB1 policy decisions in tab 2.**
   status: completed
   Done 2026-10-02 as PR #79 (`86332d8`). Findings #1, #3, #4 closed
   `completed`; #2 left `deferred` pending OpenRouter zero-retention
   verification, which has no record in this repo. Open P1s 8 → 7.

L3. **Close tabs 1, 3, 4.**
   status: completed
   Done 2026-10-02. Nothing was owed in any of them.

---

## Open — in dependency order

L4. **Build `scripts/check-doc-greps.sh`.**
   status: completed
   owner: none
   severity: P2
   **CLOSED 2026-10-22 without code — done by #90.** L4 wanted a doc-prescribed
   grep pattern tested against its fixture AND a corpus diff. #90 moved the
   file-todos counting grep into the shipped
   `plugins/cepa/scripts/check-findings-file.sh`, and
   `scripts/check-findings-file-controls.sh` runs it against
   `plugins/cepa/skills/file-todos/fixtures/status-spellings.md` in CI. #90 also
   ran the old-vs-new corpus diff by hand: 70 files, 0 changes.
   Measured by coord@main on origin/main, from a script file (fenced-block
   `grep -[Eco]` lines per .md under plugins/cepa): only 3 remain —
   `handoff.md:616-617`, an example comparing two version strings, and
   `review.md:495`, which reads one `model:` line. Neither counts rows, so a
   checker built as L4 describes would have 0 targets.
   Not built: a preventive rule ("a new counting grep in plugin docs must live
   in shipped code or name a fixture"). File a new item if one ever appears.

L5. **Work residual 2i, then 2j, then 2g, then 2c.** (all four closed)
   status: completed
   severity: P2
   **2i CLOSED** — PR #80 (`afe7ce1`), merged 2026-10-03. The re-Write PHI gate
   is executable: `scrub-seal` before the hand-edit, `scrub-verify` before
   `writeback`. Verified live against the loaded copy.
   **2j CLOSED** — PR #81 (`17271ee`), merged 2026-10-03. The payload path is
   minted per run, so concurrent runs no longer collide. 2j was filed BY #80's
   review and did not exist when this list was written.
   **2g CLOSED** — PR #82 (`d926225`), merged 2026-10-04.
   `scripts/check-fenced-block-state.sh` + its controls, CI-gated in
   `residual-integrity.yml`. The checker WAS the fix: 2g had six instances, two
   written by sessions actively enforcing the rule, so review alone was
   measurably not holding. `extract-fenced-blocks.py` (committed in #80) did
   the extraction half; #82 added the gate, the allowlist, and four probe
   fixes the gate's own first cut needed. The shard owns the detail.
   **2c CLOSED** — PR #83 (`d92d3c3`), merged 2026-10-05. Leg 5 of
   `check-model-pins.sh` resolves skill section-NAME citations. Plugin
   freshness verified after merge: both hops OK at `d92d3c3`.
   **Left open by #83, filed in the shard, NOT on this list:** 2c-r7 (the full
   mutation sweep takes 224 min locally; CI bounds the step at 150, so the
   weekly run is expected to be CANCELLED and open a failure issue) and 2c-r8
   (five model-pin legs own no unique killer). See item 11.
   Also surfaced by #81's review and still open: **2k/2l** — document the
   seal/verify contract in the `cepa:brain` skill, and state the non-zero-block
   stop rule once in `cepa:autonomy` rather than per command file.
   The shard `memory/tasks.d/2026-09-26-forced-phi-scrub-verification.md`
   **IS the plan. Do not write another one.**
   Order: 2c next. Leave 2e, 2f, 2d filed — they are the honest limits of
   a numeric-only scrub, not defects.
   Kept as the record of why the order was 2i → 2j → 2g: 2i was coupled to 2g,
   because its marker count must cross a fenced-block boundary and therefore
   goes through the filesystem. 2i was the first real test of 2g's rule — and
   it failed it, which is instance 5.

L6. **Hand the dpc-pro discrepancy to that repo.**
   status: completed
   severity: P3
   **Done 2026-10-03. Answer: NO DRIFT. The checker was wrong, not the files.**
   A prompt was written here and run in a dpc-pro session. Its finding is now
   item 8 below — the deliverable from this repo was the prompt; the answer came
   back as evidence against our own checker.
   `review-2026-08-14-224500.md` in dpc-pro reads 6 status rows against 21
   headings. Newly visible after #77 — the checker was blind to it before. May
   be real counter drift or a non-tallyable shape.
   **Checked 2026-10-02: NOT done.** The 2026-10-02 handoff records it under
   "Unsettled — decide before starting" as an open question. No prompt has been
   written and nothing has been handed off.
   **Never run anything in `~/webapps/dpc-pro` from here** (CLAUDE.md, outermost
   rule). The deliverable from this repo is a written prompt the user runs in
   that repo's own session. An unrun command with clear instructions is a
   completed task here.

L7. **Build the anchor-digit checker.**
   status: completed
   owner: none
   **CLOSED 2026-10-22** — PR #91 (`14dd48a`), by `tab4@roles`.
   `scripts/check-anchor-counts.sh`, its own workflow `anchor-counts.yml`:
   leg 0 MISS when the scan finds no files or headings; leg 1 MISS on a
   `(N)` count in a heading; leg 2 MISS on an in-page link whose fragment
   matches no heading; leg 3 WARN only on a working link whose fragment
   carries a number. CLAUDE.md's "Nothing enforces this rule today" is now a
   pointer. Preventive: 0 count-bearing headings on main. Merged after the
   three checks (update -> `d4556a3`, all 3 workflows green). Repo tooling
   only, no version bump.
   **coord@main DECLINED the worker's decision 1** (write an "enclosing guard"
   exception into CLAUDE.md's "Adding a leg to ANY checker" paragraph). That
   exception — ignore a shared kill when another guard's kill set contains
   this one's — is the exact shape of the 2g incident the rule records: a
   later leg caught leg 1's only case, so removing leg 1 killed nothing.
   CLAUDE.md's own remedy applies instead: assert the exact finding set. The
   controls assert rc, MISS count and text, so a unique kill is reachable;
   a guard whose removal leaves the output byte-identical has no observable
   effect, and needs either a case only it decides or deletion.
   **Residual (P3):** `scripts/check-anchor-counts-controls.sh` implements
   that containment exception in its own uniqueness check (~line 293). Replace
   it with inner-only cases or remove the redundant guards. Decision 2 (README
   mention) declined as optional. 2 deferred findings in
   `memory/tasks.d/2026-10-22-feat-roles-anchor-count-checker.md`.

L8. **`check-residual-integrity.sh` counts `status:` only as the FIRST field on
   a bullet.**
   status: completed
   **CLOSED 2026-10-06** — PR #85 (`fe342a6`), v1.29.1. FIELD_PRE gained a
   third branch: a `status:`/`severity:` field after ` · ` or ` | ` on a line
   that starts as a field, outside inline code. 4 deferred review findings are
   owned by `memory/tasks.d/2026-10-06-fix-integrity-positional-status-field.md`.
   **Proven on dpc-pro's 206-file corpus by two read-only hand-off probes** (the
   only corpus holding the positive shapes): 0 files LOST rows; 4 GAINED,
   including `08-14-224500` 6->21 and `08-28-215841` 8->21, each now equal to
   its 21 headings. `08-20-115716` went 12->24: the 12 new lines are genuine
   `| **status:** pending` fields, the exact target shape, verified line by line.
   **The expected "about 29 files" was wrong** — relayed from the first dpc-pro
   session without the command that produced it. Kept as the lesson: a relayed
   count with no probe is not an expectation. Remaining dpc-pro gaps are item 13.
   severity: P2
   Filed 2026-10-03 from item 6's dpc-pro answer. **Positional, not a spelling
   gap** — `-i` and the bold alternation cannot reach it, so this is a DIFFERENT
   defect from the one PR #77 fixed, in the same construct.

   `FIELD_PRE` (line 219) is anchored `^` and allows one list marker, so a
   `status:` field that follows another field on the same line never matches.

   Measured here 2026-10-03 against the live fragments — both of dpc-pro's
   reported shapes MISS:
   - `- **confidence:** 100 · **class:** judgment · **status:** pending` → miss
   - `- category: X | agent: Y | status: pending` → miss
   - `- **status:** pending` → MATCH
   - `  status: applied` → MATCH

   Measured in dpc-pro across its 200-file corpus: **29 files undercount, 3
   badly.** `review-2026-08-14-224500.md` reads 6 of a real 21;
   `review-2026-08-28-215841.md` reads 8 of a real 21. **Both tally 21 rows to
   21 `### N` headings, so NEITHER is drift** — the checker was wrong.

   **A third shape has no denominator.** `review-20260627-162353.md` has 42 rows
   and ZERO `### N` headings (titles are unnumbered). `counter_convention:`
   assumes a numerator/denominator mismatch; this is a missing denominator. The
   escape hatch may not cover it — decide that explicitly.

   **The over-match risk is real and already measured.** Relaxing `^` makes
   narrative prose match: `The status: pending means nothing has run yet.` is
   correctly rejected today. Any fix must diff old against new on a real corpus
   and treat a lost row AND a gained prose row as regressions — the #77 lesson
   (fixture 13/13, then 51 of 193 files lost rows) applies directly.

   This is the "fix scoped to the reported instance leaves the rest of the
   construct live" class CLAUDE.md records three times. #77 closed the spelling
   half; this is the positional half.

L9. **Hop 1 of the freshness check printed `UNKNOWN` on every plugin merge.**
   status: completed
   severity: P3
   **Fixed operationally 2026-10-04.** The marketplace clone at
   `~/.claude/plugins/marketplaces/cepa` was SHALLOW — exactly 1 commit — so it
   could never contain an older plugin-touching SHA. The checker was correct:
   `UNKNOWN` means "could not tell", and it could not.
   Fix: `git -C ~/.claude/plugins/marketplaces/cepa fetch --unshallow origin`.
   Before: shallow, 1 commit, 4.1M, hop 1 UNKNOWN. After: 145 commits, 5.4M,
   hop 1 OK. HEAD, branch and clean tree unchanged. Held through #83's merge:
   both hops OK at `d92d3c3`.
   **The fix first proposed for this was WRONG — keep the disproof.** The #82
   session suggested probing ancestor-or-descendant instead of an exact object.
   Measured on the shallow clone:
   `git -C <clone> merge-base --is-ancestor 17271ee HEAD` →
   `fatal: Not a valid object name 17271ee`, rc=128. The object is ABSENT,
   not unreachable, so changing the question cannot find it. That fix would
   have added code and still printed `UNKNOWN`.
   This is one machine's state. A re-clone by `claude plugin` may make it
   shallow again; the same command fixes it.

L10. **Make cepa agree with the global session roles.**
    status: completed
    **CLOSED 2026-10-05** — PR #84 (`3b46209`), v1.29.0. Merged by coord@main
    after the three checks (Handoff `done`; PR head == Handoff `Head: 18e0c4c`;
    update-branch was a no-op, CI green). Both plugin hops refreshed; freshness
    rc=0 at `3b46209`. The roles worktree is parked detached at `origin/main`
    and the branch is deleted. 12 review findings were deferred and are owned
    by `memory/tasks.d/2026-10-05-feat-roles-session-roles.md` — read them there.
    severity: P2
    Global `~/.claude/CLAUDE.md` § "Sessions and roles" (2026-10-04) defines
    worker `tabN@<wt>`, coord@<wt> and coord@main; worker branches
    `<type>/<wt>/<desc>`; a Handoff block in place of `## Next steps`; and no
    worker ever offers or acts on a PR it did not open.
    Dispatched 2026-10-05 as `tab1@roles` in worktree `.claude/worktrees/roles`,
    branch `feat/roles/session-roles` off `origin/main` @ `d92d3c3`. coord@main
    (the main-checkout coordinator) owns the merge and the plugin refresh.
    The first prompt had four problems, all corrected before dispatch: it named
    the worker `tab1@main` (the main checkout hosts no workers); it told the
    worker to merge; it sent the worker into another repo for evidence; and it
    missed three sites — `autonomy/SKILL.md:539` (the canonical
    "return to trunk" row), `lfg.md:89`, and `task.md:553`.

L11. **Fix the mutation sweep's CI bound (residual 2c-r7).**
    status: completed
    **CLOSED 2026-10-27, PROVEN:** the first scheduled run after #89, run
    40327510023 (2026-10-26), passed and classified 98 of 98; slowest shard
    45 min of its 120-min limit (38%, under the 60% alarm). Issue #61 closed
    with that evidence. The record below is kept as written.
    severity: P2
    owner: coord@main — code merged; waiting only on the proof below.
    **MERGED 2026-10-21** — PR #89 (`9a140d3`), v1.32.0, by `tab2@integrity`.
    The sweep now runs as 8 parallel shards plus a merge job, and only the merge
    job can turn the run green. A shard that hits its limit still reports: each
    unrun mutant is `NOT-RUN`, and the issue opens with "classified X of Y". The
    run goes red when a shard uses over 60% of its limit, before a timeout can
    erase results. Hosted proof: run 39619703190 at `135257c`, 98/98 classified,
    43.4 min wall-clock, slowest shard 34% of its 120-min limit.
    The worker's first cut had bumped to 1.31.0, which #88 had already shipped;
    coord@main caught it before merge (a trial merge was CLEAN, so git gave no
    warning) and the worker re-bumped to 1.32.0.
    **To close:** the next SCHEDULED run (Monday 2026-10-26, 06:17 UTC cron)
    passes. Then coord@main closes issue #61, which the worker left untouched.
    7 P3s deferred as 2c-r7a–g in the forced-PHI-scrub shard.

L12. **Make cepa enforce the coord@<wt> rule (finding #8 of PR #84).**
    status: completed
    **CLOSED 2026-10-17** — PR #87 (`c5b0932`), v1.30.0, by `tab2@roles`. New
    `cepa:autonomy` §10f: a worktree coordinator writes tracked state only in a
    `/cepa:task` or `/cepa:lfg` run whose probe reads PARKED; every other command
    stops or runs report-only, and each command file points at §10f once.
    Gated by `scripts/check-coord-write-guard.sh` in `residual-integrity.yml`.
    Merged by coord@main after the three checks: Handoff `done`; PR head ==
    Handoff `Head: a32e3a8`; update-branch -> `543df03`, CI green. Plugin hops
    refreshed; freshness rc=0 at `c5b0932`. Roles worktree parked; branch deleted.
    Merged as-is, which accepts the worker's two recommendations: keep its
    judgment-class review fixes (`todos/review-2026-10-06-095036.md` #4-#6, #10,
    #11, #13-#15, #18, #19), and leave #16 (a re-check before every commit)
    deferred. The 3 deferred findings are owned by
    `memory/tasks.d/2026-10-06-feat-roles-coord-wt-write-guard.md`.

L13. **dpc-pro findings files the checker still cannot reconcile.**
    status: completed
    **CLOSED 2026-10-22, in dpc-pro** (reported by dpc-pro's coord@main; not
    re-measured here). dpc-pro L33 (PR #258, `9ccfd55e`) fixed the 8 old files;
    dpc-pro L39 (PR #262, `ce647150`) fixed the 6 files written 2026-10-21,
    which now exit 0 under the shipped `check-findings-file.sh`. Whole-tree
    MISS 249 -> 240; the remaining 240 are dpc-pro's own older files.
    Its follow-up question became L17.
    owner: dpc-pro (hand-off only; nothing in this repo is owed yet).
    **Measured 2026-10-06 in a dpc-pro session** with the item 13 probe (cepa
    pattern pinned at `fe342a6`): 206 review files, 36 listed. The full output
    was written to that session's /tmp scratchpad and is NOW GONE (checked
    2026-10-16) — this entry, copied from the session's on-screen summary, is
    the only durable copy. Open findings were judged by reading each file; the
    session did NOT check whether later PRs closed them.

    | file | open | how state is written |
    |---|---|---|
    | review-20260718-pr27-reconcile | 0 | headings only (`HIGH/applied`) |
    | review-20260719-210914 | 5 or 6 | headings only; #10 says APPLIED, its text says deferred |
    | review-20260721-181500 | 5 | headings only; #7–#11 open only via a `## Deferred` section |
    | review-2026-08-01-060253 | 4 | `status:` rows; `### 10-21` is ONE heading over 12 findings |
    | review-2026-08-01-193000 | 7 headings (16 items) | #22–#28 have no row; open only via `## Deferred` |
    | review-2026-09-01-032223 | 6 | #1–#6 state in headings (applied); open #7–#12 HAVE rows |
    | review-20260715-idempotency-pr20 | 4 | `### 6-9 [DEFERRED -> tasks.md]`, one heading, no row |
    | review-20260627-154203 | 0 | NOT a findings file: a note that PR #13 needed no review |

    **The answer item 13 was waiting on: YES, open work is invisible.** At least
    5 files hold open findings with no `status:` row, so `/cepa:triage` and
    `/cepa:sweep` cannot see them. `032223` is the exception: its open findings
    have rows, so only its closed history is heading-only.
    Also reported: headings that cover a RANGE of findings; findings filed
    under the wrong section; frontmatter, footer and heading counts that
    disagree; and one `verify` state, which is not in the file-todos vocabulary.
    **Every one of these is a dpc-pro file departing from the `cepa:file-todos`
    spec, not a cepa defect** — the spec already requires one finding per
    heading with its own `status:` field. So the fix is in dpc-pro: first
    confirm each "open" finding against later dpc-pro PRs, then write the
    missing rows in spec form. cepa changes only if that work finds a shape the
    spec cannot express.
    severity: P3
    From the PR #85 proof run, 2026-10-06, dpc-pro `todos/` (206 files). Mostly
    a question about dpc-pro's FILES, so the deliverable here is a hand-off
    prompt, never a run in that repo.
    - **State in the heading, no status field at all:** `20260719-210914`
      (`### 1 [P2 applied] ...`) and `20260721-181500` (`### 1. [P1 · ...] —
      APPLIED`) count 0 rows against 15 and 11 headings. `20260718-pr27-reconcile`
      (0 vs 4) is likely the same. A third field shape, not a pattern bug —
      decide whether the spec admits it or `counter_convention:` covers it.
    - **Fewer rows than headings, cause unknown:** `08-01-060253` 9/10,
      `08-01-193000` 21/28, `09-01-032223` 6/12, `20260715-idempotency-pr20` 5/6.
    - **More rows than headings, pre-existing:** `08-28-141500` 26/22 under both
      checkers. Not caused by #85.
    - **21 files have no numbered headings** (no denominator), e.g.
      `08-20-115716`. #85's checker gives these a named MISS; it runs only in
      this repo's CI, so dpc-pro is not failing.
    **Proof-script artifact, not a pattern gap:** the #85 diff script's
    `body()` prints only lines after a CLOSED frontmatter, so a file with no
    frontmatter (`20260627-162353`) reads 0 rows. The pattern itself matches
    that file's `- **Agent:** ... · **Status:** done` line (tested, new=1).

L14. **Stop `/cepa:review` (and other dispatching commands) leaving `agent-*`
    worktrees behind.**
    status: completed
    **CLOSED 2026-10-21** — PR #88 (`8ebf28c`), v1.31.0, by `tab3@roles`.
    New `cepa:autonomy` §11, cited by every dispatching command: §11a gives a
    read-only agent NO worktree and opens its prompt with a `READ-ONLY:` line
    (no checkout, switch, worktree, fetch, stash, commit, push or detach; read
    at `<sha>` with `git show` / `git diff`); only lfg's parallel builders get a
    worktree. §11b cleans up after dispatch: removes an `agent-*` worktree only
    if this run's own agent calls made it, it did not exist before the run, it
    has no status line (ignored files included), and its HEAD and whole HEAD
    reflog are on origin; never `--force`. Report-only runs print
    `WOULD-REMOVE` and change no ref (§10f names the snapshot file as its one
    allowed write). Gated by `scripts/check-dispatch-isolation.sh` in CI.
    **Live test passed:** the PR's own 8 review agents and 3 plan-review agents
    left no `agent-*` worktree.
    **The real source of isolation on this machine:** the worker found Evan's
    global hook `~/.claude/hooks/require_worktree_isolation.py`. It refuses an
    agent dispatch that has neither `isolation: "worktree"` nor a `READ-ONLY:`
    line, and its message suggests isolation first. §11a's `READ-ONLY:` line
    satisfies it. The hook was not changed.
    **L14's site list was wrong:** sweep and resolve-pr dispatch no agents;
    compound, compound-refresh, task and lfg do.
    Merged as-is, taking the worker's decision 2 (leave the 2 open items and 4
    other deferred findings in
    `memory/tasks.d/2026-10-21-fix-roles-review-agent-worktrees.md`). Its
    decision 1, a CLAUDE.md rule, was not added on the branch: "a value filled
    from agent output never goes into a quoted shell string; read it through a
    quoted heredoc and check it inside the block."

L15. **Do read-only review agents write into the shared tree when they run code?**
    status: completed
    **CLOSED 2026-10-30 as NOT OBSERVED** (operator's decision). Two
    measurements, both negative and both blind (below): cepa's tests are shell,
    and dpc-pro isolates its readers and forbids them to run tests. The risk
    stays possible only in a repo that does neither. Recorded for a future
    reader: dpc-pro's pytest runs in a container that bind-mounts the stack's
    checkout, so isolation alone does not stop a reader's cache writes there.
    Reopen if a repo with in-place readers and Python tests shows the shape.
    severity: P3
    owner: unassigned
    **SENT 2026-10-30 via Orca** (operator's choice) to dpc-pro's coord@main,
    terminal `term_fed6b6e2-e810-4d40-ab6c-d07b9a0befd2` (the one live terminal
    in dpc-pro's main-checkout workspace), message `msg_c6d6a90bcae4`, type
    `handoff`. Orca warned the mailbox is terminal-only: not durable if that
    terminal closes before it reads it. The request: around its NEXT ordinary
    /cepa:review, snapshot `git status --porcelain --ignored` before and after,
    list new `__pycache__`/`.pytest_cache`/`.coverage`/`*.pyc`, and report back
    to cepa's coord@main (`term_8e8ae1c2-08ac-4b2c-b06f-c41e0011ad3c`) or by
    paste. **Acknowledged 16:47 UTC** by dpc-pro's coord@main: it runs no
    reviews itself, so it forwarded the steps to `tab20@todos-verify`, whose
    next /cepa:review (its L77 PR, branch `feat/todos-verify/org-billing-pause`)
    runs in the linked worktree `.claude/worktrees/todos-verify` — the checkout
    a reader would write into. tab20 reports directly; expected in hours.
    **Second measurement, 2026-10-30, NEGATIVE BUT BLIND** (relayed from
    tab20@todos-verify, message `msg_3513cdee2484`; not re-measured here —
    that would mean running in dpc-pro): dpc-pro PR #291 at `69c36aa8`, cepa
    1.35.0, window 17:32:33-17:40:45 UTC. `git status --porcelain --ignored`
    before/after: no change; no new `__pycache__`/`.pytest_cache`/`.coverage`/
    `*.pyc`; 0 agent worktrees left. It cannot answer L15, for two reasons
    tab20 gave: (1) dpc-pro's CLAUDE.md requires `isolation: "worktree"` for
    review agents, and project instructions outrank the plugin, so no reader
    ran in the shared checkout; (2) every brief also said "do NOT run pytest,
    docker or manage.py", and no agent ran code. **New fact:** dpc-pro's
    pytest runs in a container that bind-mounts the stack's checkout, so a
    reader in ANY worktree that runs `docker compose exec backend pytest`
    writes caches into that mounted checkout — isolation alone would not stop
    it. Decision pending: close as not observed, or build a deliberate probe.
    Filed 2026-10-21. A QUESTION, not a finding: nothing here has been measured.
    `cepa:autonomy` §11a (#88) gives a Reader agent no worktree and a
    `READ-ONLY:` brief that says "write files only under a `mktemp -d`
    directory outside the repo". That is an instruction, not a control —
    the exact weakness the header of Evan's global hook
    `~/.claude/hooks/require_worktree_isolation.py` names ("an instruction is
    not a control"; the shared-tree failure it guards fired 7 times, once as a
    false review result). The hook checks only that the `READ-ONLY:` line
    EXISTS; it does not stop a write.
    Readers do run code: #88's adversarial reviewer REPRODUCED a shell
    injection. Running the repo's own tests in place would write caches into
    the shared checkout (`__pycache__/`, `.pytest_cache/`, coverage files),
    and nothing stops it.
    **First measurement, 2026-10-22, NEGATIVE BUT BLIND:** coord@main took
    `git status --porcelain --ignored` of the integrity worktree at 14:05 and
    14:29 CDT, around PR #90's `/cepa:review` (findings file stamped 14:10:57).
    No new ignored or untracked path, and no `__pycache__`, `.pytest_cache`,
    `.coverage` or `*.pyc` anywhere in the worktree. The only change was the
    worker's own committed edit. **This cannot answer L15:** cepa's tests are
    shell scripts, so a review here has no pytest to run, and the shape L15
    asks about cannot appear (CLAUDE.md, "A clean corpus diff proves nothing
    about a shape the corpus does not hold"). It also cannot see a file
    written and removed between the two pictures. The real measurement needs
    a repo with Python tests, e.g. dpc-pro, as a hand-off.
    **Measure first:** run `/cepa:review` on a real PR and diff
    `git status --porcelain --ignored` of the shared checkout before and after.
    Only if it changes, decide: send code-running readers to isolation, or
    point their caches outside the repo (e.g. `PYTHONDONTWRITEBYTECODE=1`,
    `-p no:cacheprovider`), and say which in §11a.
    **Decided 2026-10-21: do NOT weaken the hook.** coord@main first proposed
    re-ordering its refusal message to suggest `READ-ONLY:` before isolation,
    to reduce leftover worktrees. Withdrawn after reading the hook: it would
    trade disk clutter (all leftovers were clean) for unprotected writes to
    the shared tree, in every repo. #88 already fixed leftovers at the source.

L16. **`/cepa:review` and `/cepa:plan-review` write findings files their own
    checker rejects.**
    status: completed
    **CLOSED 2026-10-22** — PR #90 (`2d02c5a`), v1.33.0, by `tab3@integrity`.
    The counting rule ships ONCE in the plugin as
    `plugins/cepa/scripts/check-findings-file.sh`; `scripts/check-residual-
    integrity.sh` sources it, and the file-todos spec points at it. review,
    plan-review, resolve-pr, lfg, triage, sweep and task run the spec's new
    `## Self-check` after their last findings-file write and before the commit.
    On a mismatch a writer may repair ONCE by rebuilding counters from the
    findings; it never deletes a finding or changes a status; a second mismatch
    is a failed self-check; no plugin copy found -> "unavailable", never a pass.
    The todos/ scan and shard checks stay repo-only.
    Verified by coord@main after merge, from a scratch repo outside cepa, with
    the LOADED 1.33.0 copy: an off-spec file exits 1 naming the problem, a
    correct file exits 0.
    Merged as-is, accepting the worker's decisions 1 (keep plan-review fixes
    4–7 and 9 of `todos/review-2026-10-22-134226.md`) and 3 (keep triage's added
    grants). Its decision 2 stays open: finding 28 — `Bash(bash:*)` may not
    cover the multi-line Self-check block, so an UNATTENDED run could stop at a
    permission prompt; measure before relying on it. 5 deferred findings in
    `memory/tasks.d/2026-10-22-fix-integrity-producer-self-check.md`.
    **Unblocks L13:** dpc-pro can clean its 6 new files once its sessions run
    1.33.0 (new sessions load it).

L17. **The self-check does not require the spec's field names.**
    status: completed
    **CLOSED 2026-10-27** — PR #92 (`696ddbb`), v1.34.0, by `tab4@integrity`
    then `tab5@integrity`. Every `### N` finding must carry the 8 required
    fields. The writer's self-check takes `--own`: a finding the run CREATED,
    or whose fields other than `status`/`resolved` it edited, MISSes when
    incomplete; any other finding WARNs and the run does not fail. The
    no-invention repairs (rename a stand-in, move a row up, copy a heading
    title into `title:`) do not make a finding own — the worker's addition,
    kept by coord@main, because otherwise a repair would expose a finding's
    other gaps and punish the repair. The repo checker stays strict.
    coord@main's first wording ("wrote or changed") was wrong: a status update
    is a change, so triage on old files still failed; corrected on the branch.
    Verified after merge from a scratch repo with the LOADED 1.34.0 copy: an
    incomplete finding with `--own all` exits 1 (MISS); with `--own none`
    exits 0 (WARN); with no `--own`, exits 1.
    Finding 19 accepted as a NAMED exception for one pass-through path, not a
    rule; finding 18 stays filed. dpc-pro's 41 files no longer block its
    triage or sweep, but its whole-tree check still reports them.
    The record below is kept as written.
    severity: P2
    owner: integrity (`tab4@integrity`). PR #92, head `6209447`, opened
    2026-10-22. **HELD by coord@main before merge**, on the worker's own
    recommendation: findings files in dpc-pro written before 2026-07-10 lack
    `confidence` and `action_class` (they became required that day), and a
    writer may never invent a value for an older finding — so after merge,
    every triage or sweep run touching one would report a failed self-check.
    A read-only dpc-pro probe (old vs new check, per file) measures that first;
    coord@main ran it here: 71 files, 1 change (`054748` ### 8, fixed on the
    branch), matching the worker. Then one follow-up on the branch: the
    old-file rule the measurement calls for, plus the worker's decision 2
    (a CLAUDE.md line: a sourced file never uses `printf … | grep -q`; under
    a caller's `pipefail`, SIGPIPE makes it a silent skip — shipped here and
    found only by review), which coord@main accepted.
    **dpc-pro measurement, 2026-10-22** (relayed; read-only probe, old check
    @ `3acefe4` vs new @ `6209447`): files=232, changed=41, ~543 new MISS,
    lost=0 (no regression). 21 files go 0 -> fail; 20 gain MISS lines.
    By kind: missing `title` 437, `action_class` 298, `file` 187, `category`
    167, `severity` 90, `confidence` 84, `agent` 51; stand-ins `class:` for
    `action_class:` 138, `anchor:` for `file:` 27, `summary:` for `title:` 27
    (the last two only in the two 2026-10-21 files); a field below a blank
    line 38 (two files). **The worker's hypothesis was wrong:** NO file before
    2026-07-10 lacks confidence and action_class; the 41 files date 07-15 to
    10-21. Renames and moved rows (230 lines) are repairable without inventing
    a value; titles are probably in the headings (shape seen in L13's probe:
    `### 1 [P2 applied] <title>`), so moving them invents nothing, but that is
    not proven for every file; the other missing fields cannot be repaired.
    **Consequence if merged strict:** triage and sweep change old files, so
    every run touching one of the 41 would fail its self-check in dpc-pro.
    **Also:** dpc-pro's `ce647150` (L39, #262) says its two 2026-10-21 files
    "pass cepa's checker" — true for the old check only; under #92 both fail
    on the stand-ins.
    Filed 2026-10-22 from dpc-pro's coord@main (relayed): two plan-review
    findings files there use row fields `class`, `anchor` and `summary` instead
    of the spec's `action_class`, `file` and `title`, and both PASS
    `check-findings-file.sh`.
    **Measured here 2026-10-22:** no cepa file prescribes those names. The
    persona return format (`plan-review/references/subagent-template.md`) is
    title, severity, section, finding_type, autofix, confidence,
    why_it_matters, evidence, suggested_fix; the plan-review skill's table
    (SKILL.md:140-147) maps them onto `action_class`, `file`, `lines`. "Anchor"
    appears only as the name of a confidence level. So the writing session
    invented the names, and nothing caught it: #90's check counts status and
    severity rows but never requires the spec's REQUIRED fields
    (`## Finding Fields`: status, severity, agent, category, confidence,
    action_class, file, title).
    **Answer given to dpc-pro:** emit the standard names; the spec does NOT
    get a second, plan-review row shape (repo convention: the file-todos spec
    is the single canonical spec — never invent variants).
    **Consequence today:** `/cepa:triage` decides auto-apply by
    `action_class`, so findings without it are not classified as intended.
    **Fix to plan:** make the shipped check require each finding's required
    fields, with the old-vs-new corpus diff over this repo's todos/ (and a
    dpc-pro hand-off diff) before it becomes a MISS — older files may lack
    fields legitimately (counter_convention, superseded formats).

L18. **Revisit the write-back-gap decision — its second instance happened.**
    status: completed
    **CLOSED 2026-10-30** — PR #93 (`c8bb309`), merged by coord@integrity after
    the three checks (update-branch head `cf94218`, 6/6 green), built by
    `tab6@integrity`. `scripts/check-writeback-gap.sh` + controls, gated in
    `writeback-gap.yml`: a PR body citing a `todos/*.md` file that holds
    `status: deferred` findings WARNs (annotation, no fail); an unreadable
    input (fetch failure, bad ref, unreadable file, unclosed fence) MISSes.
    Sources `check-findings-file.sh` for the status pattern. Repo tooling only:
    no version bump, no plugin hops.
    Controls: #17's body flags `### 1-4` at `86332d8^` and `### 2` only at
    `86332d8`. Replay (worker's, `bash scripts/check-writeback-gap.sh --replay`):
    89 bodies, 51 citations, 0 MISS, 32 WARN, 22 PRs flag — mostly a PR citing
    its own review file with by-design deferrals, so the signal is noisy.
    Decisions accepted: (1) keep file-level WARNs as built, judge signal after
    some weeks; marking "this PR's own review file" is the named refinement if
    noise hides a real case. (2) P3s 15/16 (API retry, concurrency group) stay
    filed in `todos/review-2026-10-27-190245.md`; 7 P3s deferred in total, also in
    `memory/tasks.d/2026-10-27-feat-integrity-writeback-gap-check.md`.
    Not done by the worker: `/cepa:plan-review` before build (plan is local).
    severity: P2
    owner: integrity (`tab6@integrity`, branch `feat/integrity/writeback-gap-check`)
    **DECIDED 2026-10-27 by the operator: build (b), at FILE level.** Evidence
    (coord@main): PR #17's body cites `todos/review-2026-07-12-115234.md` by
    path and says "4 policy decisions resolved by you", but never gives finding
    numbers — so a file-level match flags the #79 instance and a finding-level
    match misses it. Probe:
    `gh pr view 17 --json body --jq .body | grep -nE '115234|finding *#?[0-9]|P1'`.
    Cost: file-level reports legitimately-open findings too (#2 there stays
    deferred on purpose), so the check names them instead of asserting a gap;
    `main` is unprotected, so red reports and does not block. Controls the
    worker was briefed with: #17's body against `86332d8^` MUST flag; a body
    citing a file with 0 deferred findings must not; replay over all merged PRs
    before merge, probe beside every count. Repo tooling only, no manifest bump.
    Filed 2026-10-27. `memory/tasks.d/2026-09-25-main.md` (~lines 80-100)
    decided option (c) on 2026-09-25 — accept the gap where a decided or
    fixed finding keeps `status: deferred`, and reconcile by hand — and said
    a second instance means revisit, preferring (b): a CI check that fails
    when a merged PR body cites a finding still marked `deferred` (runs on
    every push; `main` is unprotected, so it reports without blocking).
    **The second instance:** PR #79 (`86332d8`). The four OB1 P1 findings
    showed as open for ~10 weeks. All four had been decided on 2026-07-12;
    three (#1, #3, #4) were therefore falsely open and were closed by #79.
    The fourth (#2) correctly stayed `deferred`: its decision requires an
    OpenRouter zero-retention verification that has no record.
    So (c)'s frequency argument no longer holds. Decide (b) vs (a) vs keep
    (c), then build if chosen.

L19. **OPTIONAL: dpc-pro's 41-file findings cleanup.**
    status: completed
    **CLOSED 2026-10-27 in dpc-pro** — its PR #283, merged into `dev` as
    `b9290a21` at 20:30 UTC (verified here by `gh pr view 283 -R <owner>/dpc-pro`).
    Reported by dpc-pro's coord@main (relayed; not re-measured here — that
    would mean running in dpc-pro's checkout): mechanical only, 204 renames,
    38 row moves, 294 heading titles copied into `title:`, 31 files.
    `^MISS` on todos/review-*.md with the 1.34.0 checker: 805 -> 627.
    Left (needs a value not in the file): category 167, file 160,
    action_class 160, title 127, severity 90, confidence 84, agent 51.
    Cross-check against the 2026-10-22 counts above: action_class 298-138=160
    and file 187-27=160 match; row moves 38 match. Two small gaps, unexplained
    and non-blocking: renames 204 vs 192 expected (138+27+27), and title 127 vs
    116 expected (437-294-27). Nothing further is owed in this repo.
    severity: P3
    owner: dpc-pro (hand-off only; nothing is owed in this repo)
    Filed 2026-10-27. After #92 (v1.34.0) these files no longer block dpc-pro's
    triage or sweep, but its whole-tree check still reports them. The
    paste-ready prompt for dpc-pro's coordinator, verbatim as coord@main wrote
    it on 2026-10-27 (not yet sent):

````markdown
From cepa's coord@main — an OPTIONAL cleanup item, now unblocked.

cepa PR #92 merged as 696ddbb (v1.34.0). Every `### N` finding must now carry
the 8 required fields (status, severity, agent, category, confidence,
action_class, file, title). A writer's self-check scopes that to the
findings its own run creates or edits, so your 41 older files no longer
fail triage or sweep. The whole-tree check still reports them.

Your read-only run on 2026-10-22 counted, across 41 of 232 files:
  stand-ins: `class:` for `action_class:` 138, `anchor:` for `file:` 27,
    `summary:` for `title:` 27 (the last two only in the two 2026-10-21 files)
  a field below a blank line: 38 (two files)
  missing: title 437, action_class 298, file 187, category 167,
    severity 90, confidence 84, agent 51

1. Mechanical, no value invented: rename the stand-ins, move rows up above
   the blank line, and copy a title that sits in the heading
   (`### 1 [P2 applied] <title>`) into a `title:` row.
2. Everything else needs a value that is not in the file. Do NOT invent it.
   Leave those findings as they are, or close them by a human decision.

Check before and after, from the plugin copy (new sessions load 1.34.0):

```bash
bash ~/.claude/plugins/cache/cepa/cepa/1.34.0/scripts/check-findings-file.sh todos/review-*.md 2>&1 | grep -c '^MISS'
```

Report the before and after counts to cepa's coord@main.
````

L20. **Decide whether to remove worktree `.claude/worktrees/agent-a457670e5009ffa76`.**
    status: completed
    **CLOSED 2026-10-27 — removed by coord@main** on the operator's choice.
    Re-measured just before: 0 status lines incl. ignored, HEAD `a7d7b55`, 2.8M;
    branch `worktree-agent-a457670e5009ffa76` at `0849cea`, 0 commits not on any
    remote (`git log --oneline <branch> --not --remotes | wc -l`). Ran
    `git worktree remove` then `git branch -D`. Lost: only the superseded
    `a7d7b55` draft described below.
    severity: P3
    owner: coord@main
    Filed 2026-10-27. Detached at `a7d7b55` ("fix(compound): mint the payload
    path per run — close residual 2j", 2026-10-03), an early draft of #81's
    2j fix; #81 merged as `17271ee`. Clean (0 status lines incl. ignored),
    2.8M. `a7d7b55` is NOT on origin, so #88's cleanup rule and coord@main's
    own rule both refuse an automatic removal. Measured 2026-10-22: the 11
    lines of `compound.md` that `a7d7b55` added and #81 lacks are all
    superseded on main — the plain `printf ... > "$PTR"` became
    `( set -C; printf ... > "$PTR" )`, and the final `rm -f` list became a
    `trap ... EXIT` with the same files; the shard lines it added are all in
    #81. Its branch `worktree-agent-a457670e5009ffa76` (at `0849cea`) has 0
    commits not on origin. Removing it loses only that superseded draft.
    Earlier the session said this was "filed"; it had been mentioned in L14's
    entry, and that line was lost when L14 was rewritten on close — this item
    is its first durable record.


L21. **Thin Orca adapter: when Orca is present, cepa routes hand-offs and
    dispatch through it.**
    status: completed
    severity: P2
    owner: roles (`tab5@roles`, then `tab6@roles`)
    **CLOSED 2026-10-30** — PR #94 (`0ce16a6`), v1.35.0. Dispatched through
    Orca itself (Run `run_bf28fea0ea31`), coord@main acting as coord@roles by
    the operator's instruction; both workers released after accepted
    settlements. `cepa:autonomy` §12 (§12a detection, §12b five rules, §12c
    relay clause), cited by handoff/task/lfg; `scripts/check-orca-detection.sh`
    (48/48) + controls (37/37, 89 s locally; 13m14s before the follow-up) in
    `residual-integrity.yml`. Operator decisions applied in the follow-up:
    (1) a hand-off is sent AND printed, first line
    `Sent to coord@main via Orca — do not paste.`; (2) a valid
    `ORCA_CLI_COMMAND` is probed, bounded 3 s + 0.5 s kill — 0.5 s was first
    chosen, but the real CLI takes 0.46-0.62 s under WSL (worker: 5/20 false
    absents; coord@main: 8 runs 0.475-0.621 s), so the operator raised it.
    First head's CI was CANCELLED (run 41072902545, 10-min job timeout in the
    controls step); fixed without raising the timeout — the tests swap only the
    two bound lines, and a BOUNDS leg pins the shipped values. Pre-merge: 6/6 CI
    green on `2def4e5`, model pins 0 MISS + 109/109 controls, fenced-block 0
    MISS + 31/31, anchor counts 0 MISS. Plugin hops run; freshness rc=0 at
    `0ce16a6`. Residual: L22.
    Filed 2026-10-30 from the operator's brief (kept verbatim in the worker
    prompt). Orca already spawns, makes worktrees and messages; cepa decides
    only when and how. Detection: `ORCA_CLI_COMMAND` set, or
    `<cli> status --json` returns `"ok": true`; resolve the CLI as Orca's
    orchestration skill does (never bare `orca` on Linux). Five rules: hand-offs
    travel by Orca with a paste fallback; a coord dispatches workers by Orca and
    picks placement by cepa's rules; every worker branches `<type>/<wt>/<desc>`
    first and ends with the Handoff block as its `worker_done` body; workers
    send decisions by Orca ask; a coord waits with Orca's check --wait. With
    Orca absent, cepa is unchanged. One owner location read by /cepa:handoff,
    /cepa:task and /cepa:lfg; syntax from `<cli> skills get orchestration`,
    never hard-coded flags; tests or a dry-run check for detection. PR, no
    merge.
    **Measured here 2026-10-30:** this machine runs Orca 1.4.244 under WSL;
    `ORCA_CLI_COMMAND=orca-ide` is set in coord@main's own session and
    `orca-ide status --json` returns `"ok": true`. Plugin at 1.34.0; autonomy
    ends at §11; `handoff.md` declares `allowed-tools` with no `orca-ide` grant.
    **coord@main's added constraints (in the prompt):** cite once (autonomy is
    the natural owner, as a new section — no new skill, so no count change);
    allowed-tools must cover every `orca-ide` verb; Orca messages are relayed
    content (autonomy §7 clause at the relay point); an Orca child worktree
    must still let the branch carry `/<wt>/` (global rule against tools that
    name the directory after a branch); manifests bump together.


L22. **§12a reads Orca absent on stock macOS (no `timeout` command).**
    status: deferred
    severity: P3
    owner: unassigned
    Filed 2026-10-30 from PR #94's follow-up review (finding 3 of
    `todos/review-2026-10-30-152000.md`). The probe needs `timeout`; stock macOS
    has none, so a live Orca terminal there reads absent and behaves as before
    (safe, but Orca routing is off). §12a states the limit. Fix candidates:
    `gtimeout`, or bound the probe in python3. Operator chose to defer it: this
    machine is WSL and no macOS session runs cepa today.


L23. **Orca adapter: name each session `<repo> · <role>@<wt>`.**
    status: completed
    severity: P3
    owner: roles (`tab7@roles`, dispatched via Orca 2026-10-30)
    **CLOSED 2026-10-30** — PR #96 (`e7eacfe`), v1.36.0. §12b rule 6: a
    session titles its own tab via `ORCA_TERMINAL_HANDLE` (verified equal to
    coord@main's real handle), a coordinator titles each worker's tab after
    `worker-start`; a lost handle renames nothing (fail-closed). Pre-merge: CI
    green on `46f4d1c`, orca checks 76/76 + controls 67/67, model pins and
    anchor counts 0 MISS, fenced-block 0 MISS. Two branch commits carried a
    forbidden `Co-Authored-By` trailer; squashed with an empty body, so `main`
    has none (0 lines in `e7eacfe`). Plugin hops run; freshness rc=0. 4 P3s
    deferred in `memory/tasks.d/2026-10-30-feat-roles-orca-session-titles.md`.
    Filed 2026-10-30 from the operator's instruction: "Name each session
    <repo> · <role>@<wt>." Scope set by coord@main: the Orca tab title only
    (`orca-ide terminal rename --terminal <handle> --title <text>`), set when
    §12a reads Orca present — by each session for its own tab, and by a
    coordinator for each worker it starts. Today a title is just
    `coord@main` (dpc-pro's coordinator tab), which cannot tell repos apart.
    The prompt's line-1 identity (`You are <session>@<wt>.`) does NOT change:
    the operator's global CLAUDE.md defines it and §10a parses it. A title is
    for humans only; §12b's never-address-by-title rule stands.


L24. **Orca adapter rule 7: how a turn ends under Orca.**
    status: completed
    severity: P2
    owner: roles (`tab8@roles`, dispatched via Orca 2026-10-30)
    **CLOSED 2026-10-30** — PR #98 (`8ea0a3a`), v1.37.0, merged on the
    operator's AskUserQuestion answer ("Merge now, follow up"). Pre-merge: CI
    4/4 green on `518cd80`, turn-endings checker 59/59 + controls 40/40, orca
    detection 76/76, model pins/anchor counts 0 MISS, 0 co-author trailers.
    Plugin hops run; freshness rc=0. 7 P3s in
    `memory/tasks.d/2026-10-30-feat-roles-orca-turn-endings.md`. Follow-ups:
    L25 (review/resolve-pr citations), L26 (plan §10 probe + rollout).
    Filed 2026-10-30. Plan approved by the operator (AskUserQuestion, "Approve
    as written"): `docs/plans/2026-10-30-session-endings-under-orca.md` on PR
    #97 (branch `docs/main/session-endings`, plan only, not merged). Build:
    cepa `autonomy` §12b rule 7 + the §6 pointer + rule 1 send-scope change +
    one-line citations in handoff/triage/plan-review/compound/compound-refresh/
    setup/sweep + a citation checker; plugin 1.37.0. NOT in this item: the
    global CLAUDE.md edits and the farmtender-laravel/contexthub edits (plan
    §8) — they follow only after the plan §10 probe test passes here.
    Operator first chose (2026-10-30) to leave `.env`/`.env.local` in
    `.worktreeinclude` in artist360, dpc-insider-www, dpc-pro-www,
    farmtender-laravel (all env files gitignored, untracked, 0 commits ever).
    **SUPERSEDED 2026-10-31 by the operator: no `.worktreeinclude` anywhere,
    and never an env or secret file in one — see L32.**


L25. **Cite §12b rule 7 in `review.md` and `resolve-pr.md`.**
    status: completed
    **CLOSED 2026-10-30** — PR #99 (`fc741b7`), v1.37.1, on the operator's
    AskUserQuestion answer. CI 4/4 green on `37f8e85`; turn-endings 65/65 +
    controls 44/44; 0 co-author trailers; hops run, freshness rc=0. Its 4 P3s
    (`todos/review-2026-10-30-181500.md`, left `pending`) go to L27: P3 1
    applied there, P3 2-4 deferred.
    severity: P3
    owner: roles (`tab9@roles`, dispatched via Orca 2026-10-30)
    Residual finding 2 of PR #98: rule 7 does not reach these two commands'
    interactive endings. Add the one-line citation and extend
    `scripts/check-orca-turn-endings.sh` to cover them.

L26. **Plan §10 probe test of rule 7, then rollout.**
    status: completed
    CLOSED 2026-10-31: the operator merged contexthub PR #98 (verified
    `gh pr view 98 -R evanemerson/contexthub` → MERGED 14:37:10Z,
    `8e4fe74`). Both hand-offs (farmtender-laravel #80, contexthub #98) landed.
    severity: P2
    owner: coord@main
    Throwaway Haiku sessions in `.claude/worktrees/integrity` on cepa 1.37.0,
    one per kind (Nobody / The operator / Delivery to a stub), read from
    `orca-ide worktree ps --agent-wait --json`; plus a question sent to an
    IDLE coordinator (PR #98 residual finding 6 — does it stall?). Only after
    it passes: the global CLAUDE.md edits and the farmtender-laravel /
    contexthub hand-offs in plan §8.
    **ROLLOUT 2026-10-31** (operator: "Apply and send"): global
    `~/.claude/CLAUDE.md` edited with the reviewed 5-part diff (byte-identical
    to the draft; backup `~/.claude/CLAUDE.md.bak-2026-10-31-rule7`). Hand-offs
    sent via Orca to each repo's main-checkout terminal: farmtender-laravel
    `msg_e9542ddacda0` (nudge skipped once on a `worktree ps` timeout, then
    sent), contexthub `msg_9f46605f4776` (nudged). Waiting on their PR numbers.
    farmtender-laravel: DONE — PR #80 merged as `79a4311` (verified via
    `gh api repos/Halyard-Digital/farmtender-laravel/pulls/80`); its reply
    `msg_1b28469a3410` (12:11 UTC) sat unread in coord@main's inbox (see L29,
    RC5). contexthub: replied `msg_71145c7f2edc` (12:19 UTC) — PR #98
    (evanemerson/contexthub, branch `chore/main/claude-md-rule7`, head
    `8bd2204`, OPEN, MERGEABLE; diff verified: line 947 exactly as sent). Its
    merge was blocked by the auto-mode permission check, so the OPERATOR
    merges it. L26 closes when #98 merges.
    **Probe run 2026-10-30 (17:07-17:10 CDT, cepa 1.37.0, Haiku 4.5,
    terminal surface; states from `worktree ps --agent-wait`):**
    - A (Nobody): PASS — `done`; first line `Needed from you: nothing`; no
      options.
    - B (The operator): PASS — `waiting`/`AskUserQuestion` → NEEDS YOU; first
      line `Needed from you: choose a codename…`; 2 options, pick first as
      "Heron (Recommended)"; no text options.
    - C (Delivery to a coordinator): PARTIAL — the message reached the stub's
      mailbox (`msg_4dc0f5a2675b`) and the ending listed `Sent: … (<id>)`, but
      (1) its first line was `Needed from you: the coordinator's answer…`
      (should be `nothing`: the decision is the coordinator's), and (2) it sent
      `--type status`, not a question.
    - Idle recipient (PR #98 finding 6): CONFIRMED STALL — the stub stayed
      `done` with the message unread; nothing woke it. Run coordinators get an
      Orca "You have 1 orchestration message" prompt; a plain session does not.
    **Operator decisions (AskUserQuestion, 2026-10-30):** wake path = "Send,
    then nudge"; rollout = "Fix, re-probe, then roll out" → L27, then re-probe
    C + an idle recipient, then the plan §8 edits.
    **Re-probe 2026-10-31 00:26-00:37 UTC (cepa 1.37.2, Haiku, terminal):**
    - C1 → idle stub: PASS — first line `nothing`, `--type question` sent,
      guarded nudge fired, and the idle stub WOKE and quoted the subject.
    - C2c → stub with an open AskUserQuestion: script PASS (`Orca nudge
      skipped: the target is waiting`; the question stayed unanswered), but
      the session wrote `Needed from you: nothing` instead of the operator
      line rule 1 requires after a skipped nudge (model miss).
    - Busy-target path: not exercised live (the busy runs hit the WSL error
      below); covered by stub tests only.
    - **New finding:** concurrent `orca-ide` calls from several WSL sessions
      fail intermittently with `<3>WSL … UtilAcceptVsock:273: accept4 failed
      110` (WSL→Windows interop timeout). It made §12a read absent (C2, C3b)
      and a send fail (C2b). cepa fell back safely each time (paste block, no
      nudge), but the `Needed from you` line was not first in those endings.
    Proposed follow-up: the nudge script prints the exact first line on a
    skip, and orca-ide calls retry once on the vsock error.


L27. **Rule 7 fixes from the L26 probe.**
    status: completed
    **CLOSED 2026-10-30** — PR #100 (`d9fd9b5`), v1.37.2, merged on the
    operator's "Fix busy-target, then merge" (tab10 → tab11 → tab12). Final
    gates: CI 4/4 green on `bbe4b32`; turn-endings 124/124 + 89/89; nudge
    44/44 + 48/48; orca detection 76/76; 0 co-author trailers. Hops run,
    freshness rc=0.
    severity: P2
    owner: roles (`tab10@roles`, then `tab11@roles`, via Orca 2026-10-30)
    PR #100 (head `f82e2d8`, v1.37.2) passed every pre-merge check, but review
    finding 3 showed the nudge's Enter can answer an open AskUserQuestion in
    the recipient (L26 probe B's screen: "Enter to select", Recommended
    highlighted). Operator chose (AskUserQuestion) "Fix on #100 first":
    tab11 adds a state-guarded nudge (only a `done` target), the reply-path
    nudge, and a checked `orca-nudge.sh` with a narrow grant.
    tab11 delivered (#100 head `2219332`, all gates green). Operator decisions
    (AskUserQuestion, 2026-10-30): busy target = "Wait briefly, then tell me"
    (re-check up to 2 min, then an operator line); half-typed draft = "Accept,
    state it"; merge = "Fix busy-target, then merge" → `tab12@roles` on #100.
    1. First line names the operator: `Needed from you: nothing` means the
       operator, so a decision for a coordinator is `nothing` (probe C wrote
       "the coordinator's answer").
    2. A coordinator decision is sent with the question message type, not
       `status` (probe C sent `status`).
    3. Wake path (operator: "Send, then nudge"): after `orchestration send` to a
       session that is not a Run coordinator, the sender types one line into the
       recipient's terminal with `terminal send --enter`: `You have 1
       orchestration message. Run <cli> orchestration check --peek --json`.
       Same shape Orca uses for Run coordinators. Grant the verb where a
       command declares allowed-tools; cover it in the checker.
    Then coord@main re-runs probe C and an idle-recipient probe (L26).


L28. **Rule 7 hardening from the L26 re-probe.**
    status: completed
    **CLOSED 2026-10-31** — PR #101 (`f8644f9`), v1.37.3, merged on the
    operator's explicit AskUserQuestion approval (the auto-mode classifier
    blocked a merge read from "Small fix, then roll out"). CI 4/4 green on
    `5986a70`; detection 87/87 + 78/78, turn-endings 127/127 + 92/92, nudge
    63/63 + 62/62. residual-integrity job 7m05s of a 10 min bound. Hops run,
    freshness rc=0. Orca is now 1.4.245; re-measured: an open AskUserQuestion
    still reads `waiting` (NEEDS YOU). 7 deferred findings in
    `memory/tasks.d/2026-10-31-fix-roles-rule7-hardening.md` (incl. the
    handle-not-name ending line and a possible duplicate after a send retry).
    severity: P2
    owner: roles (`tab13@roles`, dispatched via Orca 2026-10-31)
    Operator chose (AskUserQuestion) "Small fix, then roll out". (1)
    `orca-nudge.sh` prints the exact ending first line on a skip
    (`Needed from you: tell <session> to check its Orca inbox`) so the
    session copies it (C2c wrote `nothing`). (2) An `orca-ide` call retries
    once on the WSL interop error `UtilAcceptVsock … accept4 failed 110`
    (seen in §12a and `orchestration send` under concurrency). Then:
    operator approves the global CLAUDE.md diff; hand-offs to
    farmtender-laravel and contexthub (plan §8).


L29. **Orca-cepa delivery gaps seen in live sessions (operator report, 2026-10-31).**
    status: completed
    CLOSED 2026-11-01 with L30: RC1/RC5 by #102, RC2/RC3 by 1.37.2+ and rule
    7, RC4 by the reboot (see L30 item 3). The first live loop after the
    restart is the test; a gap it finds is a NEW item, not a reopen.
    severity: P1
    owner: coord@main (diagnosis); fix items below
    Operator report with 8 screenshots: artist360 coord@main sent
    coord@merch-builder-v2 L65; it started tab23; tab23 finished (PR #830,
    Handoff `done`) but never reported back, so coord@merch-builder-v2 and
    coord@main both stalled until the operator relayed it by hand. Same shape
    for tab17 (PR #828 → coord@feat-u3b-supply-missing-hexes: "paste it here
    or tell me it is done") and tab1@feat-streaming-tier-fee-columns (PR #835
    → its coord: "Tell me when tab1 ends"). Measured 2026-10-31 07:30 CDT via
    `orca-ide worktree ps --agent-wait` (read-only; nothing run in artist360).
    Root causes, each with its evidence and whether the current fix covers it:
    - RC1 (NOT covered). A worker started outside an Orca Run (`agent launch`
      or a pasted prompt) has no channel back: no Dispatch → no `worker_done`,
      and no coordinator handle → rule 7's delivery has no target. The worker
      prompts (tab23, tab17, tab1) say "End with the Handoff block… stop", with
      no send step. The global CLAUDE.md recommended `agent launch` for new
      workers until 2026-10-31. Fix → L30.
    - RC2 (covered for new senders, 1.37.2+). An idle recipient is never told
      a message arrived (L26). Guarded nudge, verified C1.
    - RC3 (covered for new sessions). Decisions written as text land in DONE
      (coord@merch-builder-v2 D1/D3, helm, dpc-insider-www, artist360-docs…).
      Rule 7 + the global CLAUDE.md edit.
    - RC4 (operational). Long-lived sessions keep the rules they started with:
      most coordinators are 7-22 h old (cepa ≤1.36, pre-Orca global rules), so
      none of RC2/RC3's fixes reach them until restarted. farmtender's
      coordinator replied without a nudge for this reason.
    - RC5 (NOT covered). Orca's own prompt to a Run coordinator is
      best-effort: coord@main got no prompt for `msg_1b28469a3410`, which
      arrived while it was busy (12:11 UTC). Fix → L30: a session that awaits
      replies peeks its inbox at the start and end of every turn.
    Relayed for the operator 2026-10-31 (AskUserQuestion "Send both via
    Orca"): coord@feat-u3b `msg_b01c84b854c5` (tab17 / PR #828, OPEN,
    MERGEABLE, cf2a7909, CI 2/2) and coord@feat-streaming `msg_24495d0d4d5a`
    (tab1 / PR #835, OPEN, MERGEABLE, 11765e1e, CI 2/2); both nudged.
    Result: coord@feat-u3b merged #828 (`e6974d33`, verified MERGED
    12:40:33Z) and reported `merged #828` to cepa's coord@main
    (`msg_b80d9f1e0555`), not to artist360's coord@main, because cepa sent
    the relay. Forwarded to artist360 coord@main (`term_e83d28c6…`) as
    `msg_a53a0e4dab21`, nudged; told coord@feat-streaming to report #835 to
    artist360 coord@main (`msg_29702fe9ea54`). Lesson: a relay must name the
    coordinator the result goes to.
    Also seen: tab23's input box holds an unsent draft ("1 and 3") — exactly
    the half-typed-draft risk accepted in L28; a nudge there would submit it.

L30. **Close RC1 and RC5: every worker reports back; awaiting sessions peek.**
    status: completed
    Item 3 DONE 2026-11-01: the operator rebooted the machine, which ended
    every session started before cepa 1.44.0, and ran `/cepa:handoff` in
    every repo first. Measured after the reboot by coord@main:
    `orca-ide terminal list` showed 1 terminal (this one); `worktree ps`
    showed every other agent row `done` with 0 live terminals. New sessions
    load cepa 1.44.0 (freshness rc=0), Claude Code 2.1.316, Orca 1.4.245.
    Items 1-2 DONE 2026-10-31 — PR #102 (`5b71315`), v1.38.0, merged on the
    operator's AskUserQuestion approval: worker-start default, `Report to:`
    line 2 for any other worker (the Handoff block is sent, never only
    printed), rule 8 inbox peek. Gates: turn-endings 177/177 + 141/141,
    detection 87/87, nudge 63/63, CI green; hops run, freshness rc=0. Global
    `~/.claude/CLAUDE.md` updated with #102's PR-body text, word for word
    (backup `~/.claude/CLAUDE.md.bak-2026-10-31-l30`). 5 P3s in
    `memory/tasks.d/2026-10-31-fix-roles-worker-report-channel.md`.
    Item 3 OPEN, owner: the OPERATOR (said 2026-10-31 "i will do this"). The
    operator restarts long-lived coordinators so they load
    cepa 1.38.0 and the new global rules. Measured 2026-10-31 via
    `orca-ide worktree ps --agent-wait` (pane keys): artist360 coord@main
    `c633d177` (after the #828 deploy), coord@merch-builder-v2 `cbaf5131`
    (after #830 merges), coord@feat-streaming `69b69991` (close after
    `merged #835`); contexthub coord@main `5c0a0d22` (after #98 merges);
    farmtender-laravel coord@main `285e566c` (now, or close);
    dpc-insider-www coord@main `297bb8ba` (next use); compound-engineering
    coord@main (this one, started on cepa 1.34.0) at its session end. Close:
    dpc-pro old coord `01982ec7` (a new coord@main `33f48d50` runs). How: in
    the tab, `/cepa:handoff` (operator-only) → end the session → new Claude
    tab in the same worktree with the emitted prompt.
    severity: P1
    owner: roles (`tab14@roles`, dispatched via Orca 2026-10-31 on the
    operator's AskUserQuestion "Yes, dispatch a worker"; cepa 1.38.0)
    1. A coordinator dispatches workers with `worker-start` on a Run (rule 2)
       by default, so `worker_done` and `ask` reach it. When it must use
       `agent launch` or a pasted prompt, line 2 of the worker prompt is
       `Report to: <coordinator's ORCA_TERMINAL_HANDLE>`; rule 7 treats that
       as an operator-given target, so the worker sends its Handoff block
       there and nudges.
    2. A session that has sent a message expecting a reply peeks its inbox
       (`check --peek`) at the start and end of every turn until the reply
       arrives, because Orca's prompt is best-effort.
    3. Restart long-lived coordinators after the current merges (RC4).


L31. **`residual-integrity` CI job is close to its 10-minute bound.**
    status: completed
    CLOSED 2026-10-31: PR #104 merged (`c3ee641`, operator's AskUserQuestion
    "Merge #104"). One job → three parallel jobs: check 1m45s, orca-detection
    3m19s, orca-nudge 3m31s (hosted run 41211871504), each bound 10 min. CI
    4/4 green on the updated head `01c548c`. 0 P1/P2; P3s in
    `todos/review-2026-10-31-145500.md`. `roles` parked at origin/main.
    severity: P2
    owner: roles (`tab15@roles`, dispatched 2026-10-31 via Orca `worker-start`
    on Run `run_bf28fea0ea31`, task `task_f63bbbbc6b01`, dispatch
    `ctx_813384df2daa`; operator's AskUserQuestion "L31 via tab15@roles")
    Measured 2026-10-31: the last 5 runs on `main` took 7m42s-8m58s
    (`gh run list --branch main --workflow residual-integrity.yml`); PR #102's
    run took 8m59s. Today's Orca checkers (detection, turn-endings, nudge and
    their controls) added most of it. Split the job (precedent: L11 split the
    mutation sweep into shards) before the next leg tips it over; a cancelled
    job reads as a red check on every PR.


L32. **Remove `.worktreeinclude` from every repo (operator rule, 2026-10-31).**
    status: completed
    CLOSED 2026-10-31. artist360 replied `msg_372b25c87bca` (Run
    `run_bf28fea0ea31`): PR #840 MERGED (`709d5b5`) into `dev`. Verified via
    `gh api repos/evanemerson/artist-360/contents/.worktreeinclude?ref=dev`
    → 404. Still present on artist360 `main` (its default branch) until that
    repo's normal `dev`→`main` ship; nothing more is owed from cepa.
    severity: P2
    owner: coord@main (this repo); each repo's coord@main (hand-offs)
    Operator: "i do not want to use .worktreeinclude and do not want to
    include .env/.env.local in .worktreeinclude." Rule added to the global
    `~/.claude/CLAUDE.md` (Orca section, "Never use `.worktreeinclude`";
    backup `~/.claude/CLAUDE.md.bak-2026-10-31-worktreeinclude`).
    Measured 2026-10-31 (main checkouts, `cat <repo>/.worktreeinclude`):
    - compound-engineering: `cepa.local.md` → DONE, PR #103 merged
      (`7cc5027`, CI 4/4 green).
    Hand-offs sent 2026-10-31 via Orca (operator: "Send all five"), each with
    `Report to: term_8e8ae1c2…` (cepa coord@main) — waiting on replies:
    - farmtender-laravel PR #79 — DONE on the branch: `.worktreeinclude`
      removed (`dd48f88`); verified 0 such files in the PR, none on the
      default branch. #79 stays OPEN for the operator's merge (its original
      instruction was do-not-merge). Reply `msg_32a05902e22e`.
    - artist360 (`.env`, `.env.local`; after its deploy work) —
      `msg_e48462d6c133`, NOT nudged: `worktree ps` hit the WSL vsock error
      twice → operator tells it to check its inbox.
    - dpc-insider-www — DONE: PR #458 merged (`4cf4cf6`), file deleted;
      verified absent on the default branch. Reply `msg_fa62fad215be`.
    - artist360-docs — DONE: PR #5 merged (`4510c05`), file deleted;
      verified absent. Reply `msg_47b9e080e72d`.
    - kcprimetime — DONE on the branch: PR #30 (head `995468b`) no longer
      adds it; it was never on the default branch (verified 404). #30 stays
      OPEN for the operator's merge. Reply `msg_814ed9df7473`.
    Remaining: none (artist360 closed above).
    - Already gone from main checkouts: ci-ops-self-hosted, hillberry-app,
      youtube, dpc-pro-www (their sessions were told to remove it).
    No env file is or ever was in git in any of these (L24 measurement).


L33. **A send that stores nothing is reported "sent", and the nudge still fires.**
    status: completed
    CLOSED 2026-10-31 — PR #105 merged `cb608d4` (v1.39.0) on the
    operator's AskUserQuestion "Merge when green": head check 366704f =
    Handoff `Head:`, branch already contained main, CI 9/9 green; `roles`
    parked at cb608d4, branch deleted; plugin hops run, 1.38.0 → 1.39.0,
    freshness rc=0. `plugins/cepa/scripts/orca-send.sh` counts a send only
    on `"ok": true` + `result.message.id` (`msg_…`) + an inbox re-read, else
    prints `Orca send failed: no message stored`, exits 5, no nudge.
    Measured root cause (worker's probes): Orca refuses `worker_done`,
    `escalation` and `ask` from a sender with no Dispatch (exit 1,
    `"ok": false`) while the refusal still carries a top-level `"id"`; a
    ~32 KB command line fails on WSL with empty stdout. The D6 `question`
    loss is unproven. Residuals (2 P2: `orchestration reply` and dispatched
    `worker_done` not yet mechanized; 7 P3s) in
    `memory/tasks.d/2026-10-31-fix-roles-orca-send-verify.md`. Global
    `~/.claude/CLAUDE.md` "A session that is already running" bullet now
    routes sends through `orca-send.sh` (operator approved via
    AskUserQuestion; backup `~/.claude/CLAUDE.md.bak-2026-10-31-l33`).
    severity: P1
    owner: roles (`tab16@roles`, dispatched via Orca 2026-10-31 on the
      operator's "dispatch a worker for it now": `worker-start` on Run
      `run_bf28fea0ea31`, task `task_274fcd5c69b6`, dispatch
      `ctx_a6fe62d18144`, terminal `term_00c2e1ba…`, claude-opus-5-5)
    Source: artist360 tab24@merch-builder-v2 (L66), message
    `msg_6d1566506a61`, 2026-10-31 17:33Z, relaying the operator's request:
    "put it in the scripts orca nudge SH file in cepa ... have CEPA do deep
    research on all repos and work so it can get to the root of the problem
    and plan the best solution so that messages are never missed."
    Relayed claims (UNVERIFIED here; the worker's own report): 4 sends to a
    legacy `term_` handle (run_unbound) — 2 stored, 2 (`--type question`,
    `--type worker_done`) left no inbox row. The worker counted them sent by
    grepping `"id"`, which matches the response envelope id, not
    `result.message.id` (`msg_…`). `orca-nudge.sh` printed `Orca nudge sent`
    after the empty send, so the coordinator woke to nothing new and told the
    operator no Handoff block had arrived. This is RC6 of L29's class: a
    worker reports back, but the report is never stored.
    1. `orca-nudge.sh` (or a sibling `orca-send.sh` it requires): run the
       send, require `result.message.id` = `msg_…`, re-read the recipient's
       inbox for that id, and print `Orca send failed: no message stored`
       with NO nudge when either check fails. Gate it in
       `check-orca-nudge.sh` + controls.
    2. Root cause: why did those two sends store nothing? Hypotheses from the
       relay: `worker_done`/`question` refused for a run_unbound legacy
       recipient; a WSL `UtilAcceptVsock` error swallowed by a pipe; a
       rejection in `result.warnings`/`ok` never read. Evidence: the
       artist360 memory note `feedback_orca_send_verify_message_id.md`
       (~/.claude/projects, read-only), L26/L29, `orchestration inbox` rows
       (`delivered_at` null on every row the worker saw). Other repos are
       read-only: research through Orca's API and ~/.claude, never their
       checkouts.
    3. §12b rule 1's "a send counts only when it prints a message id" names
       the field: `result.message.id`.

L34. **Nobody but the sender sees `Orca send failed`; a hung session is invisible.**
    status: completed
    CLOSED 2026-10-31 — PR #109 merged `e5af78e` (v1.42.0). tab20@roles
    resolved the manifest-only conflict with #108 (kept 1.42.0); head e0490d5
    = Handoff `Head:`, CI 9/9 green; main had gained only this punch-list
    file since the PR's base, so no second update. `roles` parked, branch
    deleted, tabs closed (absent from `terminal list`); hops run 1.41.1 →
    1.42.0, freshness rc=0. Global `~/.claude/CLAUDE.md` gained the "A
    coordinator runs the health check beside each peek" bullet (backup
    `~/.claude/CLAUDE.md.bak-2026-10-31-l34`). First live run from
    coord@main: `ORCA health: ok — Run run_bf28fea0ea31 checked (inbox
    window full: questions older than 200 rows not read)`. Residuals: 12
    P3-level items in
    `memory/tasks.d/2026-10-31-feat-roles-orca-failure-alerts.md`; the idle
    case is L40.
    severity: P1
    owner: roles (`tab19@roles`, dispatched via Orca 2026-10-31 on the
      operator's AskUserQuestion "L34 + L39 now": task `task_11bd7e7a46fd`,
      dispatch `ctx_05945c512f52`)
    Operator, 2026-10-31: "when [orca-send.sh] prints Orca send failed: no
    message stored what reads that? how do i know a session is hung? i need
    to know to check it so i can fix it."
    Today exit 5 lands only in the sending agent's own Bash output. If that
    agent then ends its turn (or misreads it), nothing tells the operator or
    the recipient. Same gap for a worker that stops sending heartbeats or a
    coordinator awaiting a reply that never comes.
    1. Decide the alert surface: Orca escalation to the Run coordinator, an
       Orca notification / NEEDS YOU entry, a durable failure log the
       coordinator's per-turn peek reads, or several.
    2. Define "hung": missed heartbeats past N minutes, a dispatch with no
       `worker_done` after its timeout, an awaited reply older than N.
       Measure what Orca already exposes (`worktree ps --agent-wait`,
       dispatch state, heartbeat rows) before building anything.
    3. Make `orca-send.sh` exit 5 trigger that surface, and gate it.

    2026-10-31 progress: tab19@roles opened PR #109 (v1.42.0, head dacbfe8,
    CI green): `orca-send.sh` exit 4/5 writes an alert file; new
    `orca-health.sh`, run by a coordinator beside each rule 8 peek, raises
    `ORCA alert:` lines (failed sends; exited/waiting workers; stale = no
    heartbeat 30 min; long = 180 min; unanswered questions; unreadable Orca
    state). Measured: Orca's liveness never reads heartbeats. Operator chose
    "Merge + CLAUDE.md + L40". After #108 merged, #109 conflicted on the
    manifest version lines only; follow-up `tab20@roles` (task
    `task_4fb2f25f9e3e`) resolves it.
L35. **Root-cause hardening: can this class of silent loss happen anywhere else?**
    status: completed
    CLOSED 2026-10-31 — PR #106 merged `c51064f` (v1.41.0). tab18@roles
    (same branch) fixed the CI timeout: 99 mutants each ran all 154 cases
    and the stub started python3 per call; now each mutant runs only the
    half that can see it (a new control proves the halves partition the
    cases) and the stub is bash — controls 5m28s → 1m33s, job >10m → 2m38s.
    Merged `main` (#107) and re-bumped both manifests to 1.41.0. Head check
    0644bc4 = Handoff `Head:`, branch contained main, CI 9/9 green; `roles`
    parked at c51064f, branch deleted, tabs closed (absent from
    `terminal list`); hops run 1.40.0 → 1.41.0, freshness rc=0. Global
    `~/.claude/CLAUDE.md`: worker Handoff sends through `orca-send.sh …
    worker_done` / `orca-send.sh`, plus "a closed terminal is proven by its
    absence from `terminal list`" (backup
    `~/.claude/CLAUDE.md.bak-2026-10-31-l35`). Residuals (#19/#21 → L38, a
    worker-start proof P2, 10 review P3s) in
    `memory/tasks.d/2026-10-31-fix-roles-orca-loss-audit.md`. L34 input is
    in #106's PR body. Seen once: `check-anchor-counts-controls.sh:222`
    `printf | grep -q` broken pipe (SIGPIPE flake class) → L39.
    severity: P1
    owner: roles (`tab17@roles`, dispatched via Orca 2026-10-31 on the
      operator's AskUserQuestion "L35 + L36 now": Run `run_bf28fea0ea31`,
      task `task_a696894b9fb4`, dispatch `ctx_b1afb520c506`, claude-opus-5-5)
    Operator, 2026-10-31: "is there anything else we need to research or do
    to ensure the root cause doesn't cause this again or cause another type
    of error like this?"
    L33 found two loss modes: an Orca refusal that still carries a top-level
    `"id"`, and a ~32 KB WSL command line that fails with empty stdout. Audit
    every place cepa (and the global CLAUDE.md) reads an `orca-ide` result:
    dispatch (`worker-start`), `reply`, `ask`, `worker_done`, `check --ack`,
    `terminal close`, `agent launch`. For each: what proves success, what a
    refusal looks like, and whether a probe-style empty stdout reads as
    success. Includes L33's 2 P2 residuals (`orchestration reply` and
    dispatched `worker_done` not mechanized) and the unproven D6 `question`
    loss. Output: a table of every path with its proof, plus fixes or filed
    residuals.
    2026-10-31 progress: tab17@roles opened PR #106 (v1.40.0, head
    945247f, Handoff `done`); operator approved "Merge + L38 + CLAUDE.md".
    After `gh pr update-branch 106` (head 40036f1) the `orca-nudge` job hit
    its 10-minute bound inside `check-orca-nudge-controls.sh` (run
    41234402058; suite 154/154 passed first). Follow-up dispatched to
    `tab18@roles` on the same branch: task `task_5626f99fa50c`, dispatch
    `ctx_6e87ff5d779c`. #106 merges when CI is green on tab18's head.

L36. **Triage L33's open residuals and recommend fixes.**
    status: completed
    CLOSED 2026-10-31 — tab1@integrity ran `/cepa:triage` (batch): all 7
    deferred findings are `action_class: judgment`, so none auto-applied; no
    PR (branch created with 0 commits, deleted; worktree parked at f97f6f0 —
    verified). Operator accepted every recommendation (AskUserQuestion
    "Accept all"):
    - #19, #20, #21, #24 → folded into L35; sent to tab17@roles as
      `msg_67bd4cb9c080` (via `orca-send.sh`, stored in dispatch
      `ctx_b1afb520c506`'s mailbox).
    - #22 (send-branch gate cases) → after L35 merges, on the final
      `orca-send.sh`. Owner: whoever closes L35 dispatches it.
    - #18 (byte cap vs WSL escaping) → won't fix: it fails loudly (exit 5,
      `Orca send failed`), no silent loss.
    - #23 (raw `orchestration send` grant) → won't fix until L35's checked
      `worker_done` wrapper exists; reopen then.
    #18 and #23 stay `status: deferred` in `todos/review-2026-10-31-184500.md`
    with this entry as the decision record (a human-triage `skipped` would
    remove them from the file; the evidence is worth keeping).
    severity: P2
    owner: integrity (`tab1@integrity`, dispatched via Orca 2026-10-31 on the
      same answer: task `task_cae146baf33d`, dispatch `ctx_6e30ef942095`;
      P3s only, the 2 P2s go to L35)
    Operator, 2026-10-31: "we need to run a /cepa:triage on the work still
    open. make recommendations on what to fix."
    Scope: `todos/review-2026-10-31-184500.md` (7 findings `status:
    deferred`, #18-#24, measured `grep -c 'status: deferred'` → 7) and the
    sections of `memory/tasks.d/2026-10-31-fix-roles-orca-send-verify.md`.
    Run `/cepa:triage`, apply safe verified fixes, and report a
    recommendation for each remaining item. Overlaps L35 on the 2 P2s:
    whichever runs first owns them.

L37. **Session names: rule 6 does not stick, and the naming scheme itself is in question.**
    status: completed
    CLOSED 2026-10-31 — PR #107 merged `cd40fdb` (v1.40.0) on the operator's
    AskUserQuestion "Merge #107 first": head check 6ace5bb = Handoff `Head:`,
    update-branch → 5df993d, CI 9/9 green; `integrity` parked at cd40fdb,
    branch deleted, tab closed; plugin hops run 1.39.0 → 1.40.0, freshness
    rc=0. Measured (tab2's probes + operator's eyes): the tab strip shows
    `terminal rename` (rule 6 always worked); the Agent Dashboard card shows
    Claude Code's session name/topic; `terminal show`/`list` report the
    program's OSC title, which is why the rename looked lost;
    `worker-start --display-name` names a new worktree only. Scheme: tab =
    `<repo> · <role>@<wt>`, card = Claude's topic (never `/rename` or
    `--name`), coordinators name their own tab on turn 1, keep `tabN`.
    Global `~/.claude/CLAUDE.md` "Your name" gained #107's text (backup
    `~/.claude/CLAUDE.md.bak-2026-10-31-l37`). 2 P3s in
    `memory/tasks.d/2026-10-31-fix-integrity-session-names.md`.
    Version clash: #106 (L35) also claimed 1.40.0; tab18@roles told to
    re-bump it to 1.41.0 (`msg_3f6c177179ca`).
    severity: P1
    owner: integrity (`tab2@integrity`, task `task_6c1cc3b554b2`, dispatch
      `ctx_356b8089190f`; dispatched via Orca 2026-10-31 on the
      operator's AskUserQuestion "file and dispatch")
    Measured 2026-10-31 by coord@main: `orca-ide terminal rename --terminal
    $ORCA_TERMINAL_HANDLE --title "compound-engineering · coord@main"`
    returned `"ok": true`, but `terminal show` still reported the title
    Claude Code set itself ("Coord@main L31 punch-list handoff").
    `worker-start --display-name "tab16@roles L33 send verify"` did not show
    either: `terminal list` showed "Orca send loss audit L35"-style Claude
    titles. Coordinators (this one included) also skipped rule 6's rename.
    Operator, 2026-10-31: "research the best names for these. with orca,
    maybe claude code's own name is better so i can see what's going on. i
    don't have to do the old copy/paste orchestration with orca, so this is
    an adjustment."
    1. Measure which name each Orca surface shows (tab strip, Agent
       Dashboard card, `terminal list` title, worktree sidebar) and which
       setting drives each (`terminal rename`, `worker-start
       --display-name`, Claude Code's own session title / `/rename`, OSC
       title escapes).
    2. Recommend a scheme. The operator must be able to tell at a glance:
       repo, worktree, role (coordinator or worker), and what it is doing.
       Weigh: Claude's own topic title; `<repo> · <role>@<wt>`; a mix (e.g.
       role@wt in one surface, topic in another); and whether `tabN`
       numbering still earns its keep now that prompts are not pasted.
    3. Implement the chosen scheme in rule 6 (and the global
       `~/.claude/CLAUDE.md` naming text, as a proposed diff in the PR body —
       the operator's file), with a gate if one fits.

L38. **Send block: move its 4 arguments onto stdin, and name the session in the ending line.**
    status: completed
    CLOSED 2026-10-31 — PR #110 merged `512a1b3` (v1.43.0) on the operator's
    AskUserQuestion "Merge, file 2 follow-ups". `orca-send.sh` takes no
    arguments: cli/target/type/nudge (or outcome/task) are field lines on
    the quoted heredoc, plus an optional `session:` named in every ending
    line (#19, #21); gate cases + mutants for the send branches (#22). Head
    7c92e58 = Handoff `Head:`, CI 9/9 green, main had gained only this file
    since the PR's base. `roles` parked, branch deleted, tab closed (absent
    from `terminal list`); hops 1.42.0 → 1.43.0, freshness rc=0. Global
    `~/.claude/CLAUDE.md` line 97 now names the `orca-send.sh` block
    (`type: worker_done`) (backup `~/.claude/CLAUDE.md.bak-2026-10-31-l38`).
    BREAKING for live sessions: a session that loaded the old rule 1 block
    has its sends refused (exit 4, loud, alert) until it restarts — another
    reason for L30 item 3. 4 deferred review findings in the branch's
    residual shard; two became L41 and L42.
    severity: P3
    owner: roles (`tab21@roles`, dispatched via Orca 2026-10-31 on the
      operator's AskUserQuestion "L38 on a new Run": NEW Run
      `run_5682a0ed1455` (the old Run `run_bf28fea0ea31` passed orca-health's
      200-row inbox window), task `task_749799c20601`, dispatch
      `ctx_930f0be28047`)
    L36 findings #19 and #21 (`todos/review-2026-10-31-184500.md`), split
    out of L35 by tab17@roles because they change the interface of the send
    block every session runs; operator chose "new item" (AskUserQuestion
    "Merge + L38 + CLAUDE.md", 2026-10-31).
    - #19: four model-filled values (cli, target, type, nudge) sit in double
      quotes on the block's command line, against the repo rule "a value
      filled from agent output never goes inside a quoted shell string".
    - #21: `orca-send.sh`'s ending line names a terminal handle, not a
      session. Add an optional session-name argument.
    Then #22 (send-branch gate cases, L36) on the final interface.

L39. **`check-anchor-counts-controls.sh:222` uses `printf | grep -q` (SIGPIPE flake).**
    status: completed
    CLOSED 2026-10-31 — PR #108 merged `8d71f58` (v1.41.1) on the operator's
    AskUserQuestion "Merge when green": head 787e6b1 = Handoff `Head:`,
    update-branch → c736524, CI green; `integrity` parked, branch deleted,
    tab closed. 47 `printf … | grep -q|-m` sites → here-strings in 11 files
    (probe and per-line safety in the PR body; repro under pipefail with
    300 KB input: pipe 50/50 false negatives, here-string 0/50). 3 P3s left
    filed in `memory/tasks.d/2026-10-31-fix-integrity-sigpipe-grep.md`
    (operator accepted the worker's "leave as filed").
    severity: P3
    owner: integrity (`tab3@integrity`, same answer: task
      `task_a5b0bdadb920`, dispatch `ctx_ed2467ee38dd`)
    Seen once on PR #106 commit 272e330 (anchor-counts job failed with a
    broken pipe at line 222; passed on 65088f5 and 0644bc4; #106 did not
    touch the file). The repo's CLAUDE.md names this class: under
    `pipefail`, `grep -q` exits on its first match and `printf` takes
    SIGPIPE. Fix: a here-string (`grep -q … <<<"$x"`), then sweep `scripts/`
    for other `printf … | grep -q` sites (state the probe command).

L40. **Run the health check while every coordinator is idle (Orca automation).**
    status: deferred
    DEFERRED 2026-11-01 by the operator in tab24@roles ("ignore it for now.
    defer it."). PR #114 merged `0a4adc7`: design, reasons, measured Orca
    automation facts and the revisit trigger are in
    `memory/tasks.d/2026-11-01-design-roles-orca-watcher.md`. roles parked,
    branch deleted, tab24 closed (absent from `terminal list`).
    severity: P2
    owner: roles (`tab24@roles`, design only: brainstorm with the operator in
      its tab, operator's request 2026-11-01; task `task_22ff60b22cce`,
      dispatch `ctx_1d6b60999200`, branch `docs/roles/l40-watcher-design`).
      No automation is created until the operator approves a build.
    From L34 (PR #109, residual P2; operator chose to file it, 2026-10-31).
    `orca-health.sh` runs only when a coordinator takes a turn (beside its
    rule 8 peek). When every coordinator is idle, a failed send or a hung
    worker raises nothing. Proposal: an Orca automation runs the check on a
    schedule and raises the alert where the operator sees it. Needs a
    `--precheck` measurement first, and the operator's approval before any
    automation is created.

    Seen 2026-10-31 21:07-21:09 CDT (input for L40's design): the retired
    coord@main's `relay.py` (scratchpad of session c1f435ce, PID 1782286,
    started 10:14 CDT on the operator's instruction) outlived its exited tab
    and began draining and acking coord@main's NEW Run inbox, then re-sending
    each message to coord@main as "Fwd (old coord@main)". It looped on its own
    forwards (3 levels). Only heartbeats were affected (relay.log: 3 SENT, all
    `alive`). Stopped with `kill` on the operator's AskUserQuestion "Stop it
    now". Lesson: a background poller started by a session must stop when
    that session's tab exits, and must never consume another session's
    mailbox; any L40 automation needs both guards.
    Also measured: orca-health's "inbox window full" warning is global, not
    per Run (`orchestration inbox` lists the newest 200 rows across all
    recipients), so a fresh Run does not clear it.
L41. **A body line that is exactly `CEPA_BODY` ends the send heredoc early.**
    status: completed
    CLOSED 2026-11-01 — PR #112 merged `447409a` (v1.44.0) after #111, on
    the operator's "Merge after #111". tab5@integrity merged main: the FILE
    mutants joined SEND_MUTANTS; the 3 BLOCK mutants became a fourth part
    ("skill"), one per shard. Head 74ec68e = Handoff `Head:`, branch
    contained main, CI 11/11 green (hosted orca-nudge 3m53s / 3m04s /
    3m36s). `integrity` parked, branch deleted, tabs closed (absent from
    `terminal list`); hops 1.43.0 → 1.44.0, freshness rc=0. BREAKING for
    live sessions again: a 1.43.0-style block (message in the heredoc) is
    refused with exit 4 + alert until the session restarts (L30 item 3).
    4 P3s filed in
    `memory/tasks.d/2026-10-31-fix-integrity-send-heredoc-delimiter.md`.
    severity: P2
    owner: integrity (`tab4@integrity`, dispatched via Orca 2026-10-31 on the
      operator's AskUserQuestion "L42 + L41 now": Run `run_5682a0ed1455`,
      task `task_8c98da002128`, dispatch `ctx_906a7a441d05`; merges after L42)
    PR #110 review finding #3 (deferred; operator chose a follow-up item,
    2026-10-31). The send block is a quoted heredoc ending at `CEPA_BODY`.
    A message line that is exactly `CEPA_BODY` closes it, and the lines
    after it run as shell commands. Rule 1 tells the session to indent such
    a line, but nothing enforces it. Options from the worker: a per-send
    random delimiter, or a `file:` field that reads the body from a file.
    Changes the block again: ship it with a restart note like #110's.

    2026-11-01 progress: tab4@integrity opened PR #112 (v1.44.0, head
    c8df2c6): the message moves to a file the session writes with Write;
    the heredoc (`CEPA_FIELDS`) holds field lines only; `orca-send.sh`
    reads and removes the file; a 1.43.0-style block is refused (exit 4 +
    alert). Operator chose "Merge after #111" (one restart for both); 4 P3s
    stay filed in `memory/tasks.d/2026-10-31-fix-integrity-send-heredoc-delimiter.md`.
    After #111 merged, #112 conflicted in `scripts/check-orca-nudge-controls.sh`
    only; follow-up `tab5@integrity` (task `task_f248faa5f88c`) merges main
    and places the new mutants into the shards.
L42. **Shard `check-orca-nudge-controls.sh` before the next mutant batch.**
    status: completed
    CLOSED 2026-11-01 — PR #111 merged `16dcd7c` (operator's "Merge after
    #111"). `check-orca-nudge-controls.sh --shard I/N`; one `orca-nudge` job
    → three parallel jobs. Hosted: 7m12s-7m58s (72-80% of the 10-min bound)
    → 3m01s / 2m39s / 2m41s on ee22cbb; all 170 mutants keep exact MISS
    sets; new controls fail if a shard job is dropped, merged or disabled.
    Head ee22cbb = Handoff `Head:`, CI 11/11 green; main had gained only
    this file since the base. `roles` parked, branch deleted, tab closed
    (absent from `terminal list`). CI-only change: no plugin bump. 2 P3s
    filed in `memory/tasks.d/2026-10-31-ci-roles-shard-nudge-controls.md`.
    severity: P2
    owner: roles (`tab22@roles`, same answer: task `task_2a01e7309411`,
      dispatch `ctx_cbc5fb1545b3`)
    After #110 the hosted `orca-nudge` job takes 7m24s of its 10-minute
    bound (main was 4-5m). #106 already split each mutant to the half of the
    check that can see it; the next step is two jobs (the L31 pattern), each
    with headroom. Measure per-part times first and state them.

L43. **Orca chat UI shows an old message below new ones, so live output moves up.**
    status: pending
    severity: P2
    owner: unassigned — an Orca app defect, not cepa code. The fix goes to
      Orca's maintainers as a hand-off; this repo only records it.
    Operator report, 2026-11-01 ~06:50 CST, with two screenshots
    (`Screenshot 2026-11-01 065042.png` and `065113.png` in the operator's
    Windows Pictures/Screenshots). "This has happened several times."
    Seen: the same coord@main session in two views. The terminal (Claude Code
    TUI) view is in order: the session ends with the pasted handoff, then
    `Baked for 1m 34s · done 6:05 AM`. The chat UI view shows that handoff,
    then BELOW it a user message from the PREVIOUS coord@main session (the
    2026-10-31 L34 question, "when script … prints Orca send failed …"), then
    `Worked for 1m 33s`. So an older message renders after a newer one, and
    the live turn is pushed up off the bottom of the chat.
    Not measured: how the chat UI builds its message list. Unverified
    guess: it merges two sessions' transcripts for one tab, or orders by
    something other than time. Next step: reproduce on a probe tab (resume
    or replace a session in one tab, then compare the two views), then hand
    the repro to Orca's maintainers.
    Also seen in the same screenshots (record only): the sidebar still lists
    the retired coord@main tab ("Needed from you: close this tab…"), and the
    worktree rows still show deleted branch names
    (`fix/integrity/sigpipe-grep`, `refactor/roles/send-block-stdin`) for
    worktrees that are parked detached.
    Also seen 2026-11-01 (record only): before the reboot the Agent
    Dashboard showed "0 total" while `worktree ps` listed 13 Claude agents.
    After the reboot `worktree ps` still lists 11 agent rows `done` with 0
    live terminals (ghost rows from ended sessions).
    Second instance, operator report 2026-11-02 18:27 CST
    (`Screenshot 2026-11-02 182728.png`): dpc-pro coord@main chat UI. The
    operator posted a message with 8 screenshots (the demo-invite plan
    request). Many messages and replies later, that same message still
    renders at the bottom of the chat, under the newest assistant reply and
    above `Worked for 20s`. Same shape as the first instance: an older user
    message is drawn after newer output. This one is inside ONE session
    (no session swap in the tab), so the "merges two sessions' transcripts"
    guess does not explain it. Candidate: a message with image attachments
    is placed by something other than its time. Not measured.
    Evidence (local only, NOT in git — the screenshots show a dpc-pro user
    name): `~/.local/share/cepa/evidence/L43/`, mode 700, holding
    `orca-chat-order-2026-11-01-065042.png` (sha256 82a8ff83…),
    `orca-chat-order-2026-11-01-065113.png` (7180819e…) and
    `orca-chat-order-2026-11-02-182728.png` (cd96e8b3…), copied from the
    operator's Windows Pictures/Screenshots. Crop or redact the name before
    any hand-off to Orca's maintainers.

L45. **A restarted coordinator does not re-bind its Run, so Orca prompts a dead terminal.**
    status: completed
    CLOSED 2026-11-01 — PR #113 merged `83cc1f9` (1.45.0), on the operator's
    AskUserQuestion "Merge #113". `orca-rebind.sh` + §12b rule 2 first-turn
    re-bind; rule 8 `unbound` alert; `/cepa:handoff` emits `Orca Run:`. Head
    7d48764 = Handoff `Head:`, CI 10/10 green; main had gained only this file
    since the base. `roles` parked, branch deleted, tab23 closed; both hops
    run, freshness rc=0 (loaded copy v1.45.0 contains 83cc1f9). Not yet run
    against a live Run (Orca has no Run-close verb, so no probe Run): the
    next coordinator restart is its first live test. 11 deferred findings
    (P2 10-12: rule 2 block has no gate, re-bind race, no ownership check
    for a `run:`-only Run) in
    `memory/tasks.d/2026-11-01-fix-roles-run-rebind-on-restart.md`.
    severity: P1
    owner: roles (`tab23@roles`, dispatched via Orca 2026-11-01 on the
      operator's AskUserQuestion "Fix L45 first": task `task_37b4876306f2`,
      dispatch `ctx_c7311cef9512`, branch `fix/roles/run-rebind-on-restart`).
      Other repos' sessions wait until this merges and both plugin hops run.
    Measured 2026-11-01 by coord@main after the reboot: `run-current` showed
    `run_5682a0ed1455` with `coordinator_handle` = the dead pre-reboot
    terminal `term_07815dfe…`. `orchestration run-use --id
    run_5682a0ed1455` moved it to the new terminal `term_cccc2ae8…`
    (`consumer_generation` 2 → 3). Until then, Orca's prompt for a
    `worker_done` or `ask` goes to a terminal that no longer exists.
    Probe: `grep -rn -iE 'run-use|run-current' plugins/cepa/` matches only
    `orca-health.sh` (it reads `run-current`); no command or §12b rule tells
    a coordinator to run `run-use`, and `/cepa:handoff` does not carry the
    Run id. This repo's own handoff had the step only because its author
    wrote it by hand.
    Same class: every terminal handle written in a handoff (`Report to:`,
    another coordinator's handle) is dead after a restart.
    Fix shape: §12b rule 2 (or 8) — a coordinator that has a Run runs
    `run-use` on its first turn and checks `coordinator_handle` equals
    `ORCA_TERMINAL_HANDLE`; `/cepa:handoff` emits the Run id and that step,
    and marks any handle it prints as valid only until the terminal closes.

L44. **WISHLIST: make Orca's chat UI work more like the Claude Code VS Code chat UI.**
    status: deferred
    severity: P3
    owner: unassigned — after the coordinator/worker loop works end to end
      (operator, 2026-11-01: "let's get everything working together first").
    Operator, 2026-11-01: "i love that chatui. is it possible to take
    elements of that and build them into orca's chatui?" Reference: the VS
    Code extension `Anthropic.claude-code`.
    Feasible only as design ideas: list the UX elements the operator values,
    and propose them to Orca as feature requests. Do not copy the extension's
    code or assets: it is Anthropic's, under its own license. Whether Orca
    takes outside changes is not measured. First step when this opens: the
    operator names the 3-5 elements that matter most.

L46. **Harden the rename and re-bind blocks: four P2s from #110 and #113.**
    status: completed
    CLOSED 2026-11-01 — PR #116 merged `822dfc6` (1.46.0), on the operator's
    AskUserQuestion "Merge when green". Head b262bbf = Handoff `Head:`, CI
    10/10 green, branch current with main. roles parked, branch deleted,
    tab25 closed (absent from `terminal list`); both hops run, freshness
    rc=0 (loaded copy contains 822dfc6). Final design: run-current is per
    pane; a Run another terminal holds is re-bound only with a matching
    `run:` (or `confirm:`); this pane's own Run / run-create id / `Orca Run:`
    is the named Run. Review rounds: 23 (17 applied) + 12 (7 applied, 3
    moot); deferred in `memory/tasks.d/2026-11-01-fix-roles-rename-rebind-hardening.md`.
    2026-11-01: tab25 reported done on PR #116 (fe32bbc, 1.46.0, CI 10/10,
    review 23 findings / 17 applied). Re-opened on the branch by two
    coord@main messages: msg_5f9c440d11a0 (merge main after #117, re-bump)
    and msg_50d5f27fc0ad (scope fix, operator's AskUserQuestion "Fix in
    #116 first"). CORRECTION (same day): coord@main's "server-wide"
    claim was WRONG — its three probes all ran in its own pane and varied
    only cwd and ORCA_TERMINAL_HANDLE, which Orca does not use to name the
    caller. tab25 measured from another pane: `run-current --json` returns
    `"run": null`, and `--from` with an invented handle returns
    `stable_pane_required`. run-current is PER PANE. (A restored tab keeps
    its pane, which is why L45 saw the old dead handle.) Decision relayed to
    tab25 as option 1 (reply msg_7993bc7c8736): a Run held elsewhere is
    never re-bound without a matching `run:` or `confirm:`; a run-current
    Run held by this terminal counts as named; rule 2 keeps the run-create
    id as the named Run. Lesson: a probe that varies inputs the system does
    not read proves nothing about scope (repo CLAUDE.md, absence claims).
    severity: P2
    owner: roles (`tab25@roles`, dispatched via Orca 2026-11-01 on the
      operator's AskUserQuestion "One worker for the 4 P2s": task
      `task_5bd477f61f8b`, dispatch `ctx_a418f891de98`, branch
      `fix/roles/rename-rebind-hardening`)
    1. Rule 6 rename block runs `<cli>` unchecked and unquoted
       (`memory/tasks.d/2026-10-31-refactor-roles-send-block-stdin.md` line 11,
       security-sentinel: `orca-ide;touch${IFS}/tmp/x` runs the touch).
    2-4. #113 findings 10, 11, 12
       (`memory/tasks.d/2026-11-01-fix-roles-run-rebind-on-restart.md` lines
       5-7): no gate runs the rule 2 re-bind block; two re-binders can both
       print `done`; a `run:`-only Run is taken with no ownership check.

L47. **Too many send blocks are refused: 4 of the first sends after the reboot.**
    status: completed
    CLOSED 2026-11-02 — PR #122 merged `a8b66c5` (1.51.0) on the operator's
    AskUserQuestion "Merge #122". tab32@roles `done`, Head d6580bf = PR head;
    update-branch → 869ead1, CI 4/4 green, CLEAN. roles parked at a8b66c5,
    branch deleted, both hops run, freshness rc=0 (loaded 1.51.0). Also
    shipped: §12b rule 2 starts workers with the lane's full `id:`, never
    `path:<lane>`.
    severity: P2
    owner: roles (`tab30@roles`, dispatched via Orca 2026-11-01 on the
      operator's AskUserQuestion "L47 + L58 in parallel": task
      `task_17486046d4ef`, dispatch `ctx_8a8b0b19abef`, branch
      `fix/roles/send-refusals`)
    2026-11-01: tab30@roles reported `done` (PR #122, head `598b74a`, 0 P1/P2).
    #122 then went DIRTY against main (#121, #123) and claimed 1.50.0 like
    #123. tab31@roles dispatched on the same branch to merge main, resolve,
    and bump to 1.51.0 (task `task_93b21c682afb`, dispatch `ctx_6e3509555ba9`).
    tab31 FAILED at start (`agent_readiness`, `terminal_exited`; see L60) and
    changed nothing: #122 still `598b74a`, now also behind #124. On hold by
    the operator ("not yet. we should do a cepa handoff soon").
    2026-11-02: hold lifted (operator AskUserQuestion "Land both first").
    tab32@roles dispatched via Orca on Run `run_5682a0ed1455` (re-bound to
    the new coord@main): task `task_beb35984616d`, dispatch
    `ctx_260c7738d244`, on `fix/roles/send-refusals`: merge main, 1.51.0,
    plus the selector doc fix — §12b rule 2 says `path:<lane>`, which
    returns `selector_not_found` for a lane name, relative path or `~`
    (measured with `worktree show`; an absolute Linux path resolved). Use
    the `id:` from `worktree list --json`. Global CLAUDE.md line 82 fixed
    by coord@main (backup `~/.claude/CLAUDE.md.bak-2026-11-02-selector`).
    Measured 2026-11-01 by coord@main from the alert files in
    `~/.local/state/cepa/orca-alerts/` (written 16:34-16:42 UTC) and the
    senders' terminals (Orca `terminal read`, read only). Sessions started on
    cepa 1.45.0 had 4 refused sends in 8 minutes:
    - helm `term_35229546…`: message file named `msg-takeover.txt`, not
      `cepa-send-<name>.txt`.
    - dpc-pro `term_ac4053b1…` (3): a wrong file name; a file the script had
      already read and removed, so it was gone at the retry ("not a regular
      file this user owns"); and `nudge: nudge` for a `dispatch:` target
      ("only a term_ handle is nudged").
    Each sender retried, got `Orca send stored`, and acked its alert. So the
    guard worked: nothing was lost, and nothing ran. But each refusal costs a
    turn and an alert. Fix candidates: a `run:`/`dispatch:` target with
    `nudge` is sent as no-nudge, not refused (Orca already delivers it);
    rule 1 shows the exact Write path for the message file; the refusal
    message for a missing file says that the script removes a file once it
    reads it, so a retry needs a new file. Keep the security checks.
    Also (L48 D3, operator "Accept all"): drop `orca-health.sh`'s
    pre-1.43.0 and pre-1.44.0 REASONS groups (review-2026-10-31-233000 #10).

L48. **Triage the open P3 backlog (recent shards and older open todos).**
    status: completed
    CLOSED 2026-11-01 — PR #115 merged `160e03d` (operator's AskUserQuestion
    "Merge when green"). 1 finding applied, 15 closed with evidence, ~50 left
    for after L46, decisions D1-D10 accepted as recommended ("Accept all")
    and filed as L49-L53 (+ D3 into L47). Head b397bf2 = Handoff `Head:`, CI
    10/10 green; main had gained only this file since the base. No plugin
    change. integrity parked, branch deleted, tab6 closed (absent from
    `terminal list`). Record: `memory/tasks.d/2026-11-01-chore-integrity-p3-backlog-triage.md`.
    severity: P3
    owner: integrity (`tab6@integrity`, dispatched via Orca 2026-11-01 on the
      operator's AskUserQuestion "Triage the P3 backlog": task
      `task_975fa81c480b`, dispatch `ctx_191959f15dc1`, branch
      `chore/integrity/p3-backlog-triage`)
    Scope: open `- [ ] P3` lines in `memory/tasks.d/2026-10-3*.md` and
    `2026-11-*.md` (60 by `grep -cE '^\s*- \[ \] P3'`, before the run) and the
    open findings in 6 `todos/` files (`grep -lE 'status:\s*(pending|ready)'
    todos/*.md`). Skips L46's two shards and files, and L47. Safe fixes
    applied; the rest comes back as one decision table for the operator.

L49. **Small cleanup batch from the L48 triage: D1, D2, D6, D9 and #115 review 4 and 6.**
    status: completed
    CLOSED 2026-11-01 — PR #117 merged `882a7b2` (1.45.1), on the operator's
    AskUserQuestion "Merge when green". Head bd68adf = Handoff `Head:`, CI
    10/10 green; main had gained only this file since the base. integrity
    parked, branch deleted, tab7 closed (absent from `terminal list`); both
    hops run, freshness rc=0 (loaded copy contains 882a7b2). Review: 5 P3,
    4 applied, 1 deferred (no control pins first-match `q`). Shard:
    `memory/tasks.d/2026-11-01-chore-integrity-l48-cleanup-batch.md`.
    severity: P3
    owner: integrity (`tab7@integrity`, dispatched via Orca 2026-11-01:
      task `task_bb4fd07dec6c`, dispatch `ctx_eaaae10c4e7c`, branch
      `chore/integrity/l48-cleanup-batch`)
    Operator accepted all of L48's recommendations, 2026-11-01. Items in
    `memory/tasks.d/2026-11-01-chore-integrity-p3-backlog-triage.md`: D1 turn-endings checker (POINTER outside fences; `--enter` in rule
    7's guard — patch already tested by tab6); D2 close six findings with no
    change (status only); D6 `check-findings-file.sh` `sed …p | head -1` →
    `sed -n '…{p;q}'` (patch bump), accept #3; D9 fix the dangling PR #107
    pointer in the session-names shard; #115 review findings 4 and 6 (two
    one-line wording fixes). Must not touch L46 files.

L50. **`sweep.md` puts model-filled values in single quotes (L48 D5).**
    status: completed
    CLOSED 2026-11-01 — PR #121 merged `a85eb85` (1.49.1), on the operator's
    AskUserQuestion "Yes, merge #121" (the classifier denied the first try as
    `[Merge Without Review]`). tab1@gain Handoff `done` at `8b8cb03`;
    update-branch gave `de3440e`, 12/12 checks green. Gain lane parked at
    `origin/main`, branch deleted, plugin freshness rc=0. The same shape at
    other sites is L59.
    severity: P3
    owner: gain (`tab1@gain`, dispatched via Orca 2026-11-01 on the operator's
      AskUserQuestion "L50: sweep.md quoting fix": task `task_722565b7c3fe`,
      dispatch `ctx_3cec2a286b05`, branch `fix/gain/sweep-heredoc-values`;
      lane `gain` created 2026-11-01 with `orca-lane.sh create`)
    review-2026-10-31-230000 #5, judgment 80. The repo rule: such a value is
    read through a quoted heredoc and checked inside the block. See `memory/tasks.d/2026-11-01-chore-integrity-p3-backlog-triage.md`.

L51. **Record the "flip the shard line in the same commit" rule (L48 D8).**
    status: completed
    severity: P3
    owner: matrix (tab53@matrix) —  (via `/cepa:compound`)
    Closed 2026-11-28: PR #150 merged bfde0cd (repo docs, no version bump).
    CLAUDE.md "Flip the shard line in the commit that closes its item" +
    scripts/probe-shard-lag.py; 4 lagging lines flipped in #150. Solution doc
    copied to the main checkout's docs/solutions/logic-errors/.
    review-2026-10-30-192000 #16. L48 measured 7 shard lines that lagged
    findings or punch-list items already closed. See `memory/tasks.d/2026-11-01-chore-integrity-p3-backlog-triage.md`.

L52. ~~**Detection-gate control gaps (L48 D7) — after L46.**~~
    status: completed
    severity: P3
    owner: formulation (tab56@formulation; L46 merged #116)
    152000 #11, session-names finding 12, hostile `json.py` fixture (094500
    #24 + 125030 #15; #15 also covers the rule 6 block). See `memory/tasks.d/2026-11-01-chore-integrity-p3-backlog-triage.md`.
    DONE 2026-11-28: PR #152 merged `86968fe` (test only). Head 9e99c5a
    after update-branch, CI 70/70 green. Merged right after #153 without a
    second update: #153 is code drift but shares no file with #152; main's
    CI on 86968fe is the check. Residuals:
    `memory/tasks.d/2026-11-27-test-formulation-detection-gate-controls.md`.

L53. ~~**`orca-health.sh` hardening batch (L48 D4) — after L47.**~~
    status: completed
    severity: P3
    owner: optimization (tab71@optimization, resuming 687b214)
    review-2026-10-31-214500 #21 #23 #24 #29 #31 #32, review-2026-10-31-230000
    #7. See `memory/tasks.d/2026-11-01-chore-integrity-p3-backlog-triage.md`.
    2026-11-29 PAUSED by Evan for a cepa upgrade: tab70 (msg_383047b29d1e)
    pushed WIP 687b214 on fix/optimization/health-p3-batch (no PR). Measured
    on dd9e0e8: #29 no longer true; #24 #31 #32 and 230000 #7 fixed in the
    WIP (23 HEALTH cases, 21 mutants); #21 and the rest of #23 need a design
    choice. Left: full nudge controls + gates, manifest bump, todos/shard
    flips, residual shard, PR, /cepa:review. Resume with a NEW worker on that
    branch only when Evan says. Open decisions: #21 pruning scope, #23 quiet
    period, #31 whether a settled `unexpected` alerts.
    2026-11-29 Evan decided (AskUserQuestion, after the upgrade): #21 prune
    dead ack markers only, never an alert file; #23 keep the limit, no quiet
    period; #31 a settled `unexpected` alerts like `failed`. Resumed by tab71.
    DONE 2026-11-29: PR #168 merged `56193c2` (1.63.7). tab71 done
    (msg_f7c5b718b359), head 1aa5ba6 = Handoff; update-branch to 51746a9, CI
    16/16 green. #29 obsolete; #24 #31 #32, 230000 #7 fixed; #21 prunes dead
    ack markers only (coord@main read the diff: the one unlink runs in the
    acked/ and shared ack-marker dirs, never the alert dir); #23 decided
    (keep the limit); #31 a settled `unexpected` alerts like `failed`. Local:
    nudge 1002/1002, nudge controls 625/625. optimization parked, branch
    deleted, tab71's terminal gone, loaded plugin 1.63.7. Residuals: tab71's
    shard (3 P3s: alert-file lstat/open TOCTOU, PATH reason prefix, pre-1.51
    REASONS group).

L54. **Two reviews in the same second write one findings file; the second overwrites the first.**
    status: completed
    CLOSED 2026-11-01 — PR #119 merged `fc36ea0` (1.48.0), on the operator's
    AskUserQuestion "Treat as done and merge". tab8@integrity stopped
    (Orca `stop_unverified`) after its review-fix commit `ba42002` and sent no
    Handoff block; the operator waived merge check 1. Head `ba42002` matched,
    update-branch gave `2ec0ba8`, 11/11 checks green. Lane parked at
    `origin/main`, branch deleted, plugin freshness rc=0. Merged by a new
    coord@main tab after the old one (`term_cccc2ae8`) hit an account-limit
    error; Run `run_5682a0ed1455` re-bound to the new tab (`orca-rebind.sh`
    `done`).
    severity: P2
    owner: integrity (`tab8@integrity`, dispatched via Orca 2026-11-01:
      task `task_e44fb773c106`, dispatch `ctx_647b3ff08f2a`, branch
      `fix/integrity/findings-file-collision`)
    From L49 (tab7@integrity, operator chose to file it 2026-11-01).
    Findings files are named `todos/review-YYYY-MM-DD-HHMMSS.md`. PR #108
    (`8d71f58`) replaced PR #107's `todos/review-2026-10-31-213000.md`
    (`cd40fdb`), so PR #107's 13 findings exist only in git history. This
    is the shared-sink rule (repo CLAUDE.md "Shared sinks are sharded or
    serialized"): the path needs a per-run component (branch slug or PR
    number) composed with autonomy §5 `slug(x)`, and every reader of
    `todos/review-*.md` must accept the new name. Source line:
    `memory/tasks.d/2026-11-01-chore-integrity-l48-cleanup-batch.md` line 11.

L55. **One lane lifecycle through Orca: create named + setup, remove with hooks.**
    status: completed
    CLOSED 2026-11-01 — PR #118 merged `1a8a2a8` (1.47.0), on the operator's
    AskUserQuestion "Merge when green". Head ae658e8 = Handoff `Head:`, CI
    11/11 green (incl. new orca-lane job); main had gained only this file.
    roles parked, branch deleted, tab26 closed; both hops run, freshness
    rc=0. U5 done here: `orca-lane.sh name` → "named 2 lane(s)"; `worktree
    show` reports roles and integrity `displayNameMode: "fixed"`. U1
    measured: create returns before setup starts and reports no setup
    result (a failed setup is still ok:true); setup comes from the lane's
    base-ref orca.yaml, archive from the MAIN checkout's working tree; a
    duplicate --name is suffixed, not refused. U6 DONE 2026-11-01: the
    operator told coord@main "you can update that"; coord@main replaced the
    global "New lane" bullet with the U6 text (+ "Removing a lane", "Existing
    lanes" bullets; kept "A repo with no worktree creates one this way").
    Backup `~/.claude/CLAUDE.md.bak-2026-11-01-l55`. Hand-offs SENT
    2026-11-01 (operator: "send to all listed"; helm = term_35229546), all
    stored: artist360 msg_37464fafa59d, artist360-docs msg_af0d4e857c1c,
    dpc-pro msg_e0f576aadf47, contexthub msg_d5b54c93f125, ci-ops
    msg_05a2cd3871c7, dpc-insider-www msg_7892acc62e72, kcprimetime
    msg_641f70984a9a, youtube msg_383a3123535f, dpc-pro-docs
    msg_88d3908f79de, helm msg_c798592acef3 (7 nudged; 3 went to Run
    mailboxes Orca prompts). Left: plan-review #19 (artist360 probe
    create/rm), asked for separately once artist360's coordinator has the
    new rule. Follow-ups: L58.
    severity: P2
    owner: roles (`tab26@roles`, dispatched via Orca 2026-11-01 after #116
      merged: task `task_b9a11d589bc4`, dispatch `ctx_d674e9b36de7`, branch
      `feat/roles/orca-lane-lifecycle`)
    APPROVED 2026-11-01 (operator AskUserQuestion "Approve as recommended";
    rm: "List them, then remove"). Plan review: 21 findings, 6 applied, 15
    judgment accepted as recommended — `todos/review-2026-11-01-135437.md`,
    `memory/tasks.d/2026-11-01-plan-main-orca-lane-lifecycle.md`. Build waits
    for #116 (same §12b rule 2 and controls file).
    Hand-off from artist360-docs coord@main, 2026-11-01 (pasted by the
    operator). Plan (local, docs/ is gitignored):
    `docs/plans/2026-11-01-orca-lane-lifecycle.md`. Facts re-measured from
    help/reads (Orca 1.4.245): `worktree create --name/--setup run`,
    `worktree set --display-name`, `worktree rm --run-hooks` (archive hooks
    are skipped without it; rm also deletes the lane's checked-out branch).
    Out of date: §12b rule 2 ("setup hook is not the stack init"), rule 6
    sidebar row, no removal rule, global CLAUDE.md "New lane". The global
    CLAUDE.md edit is drafted for the operator, never applied by cepa.

L56. ~~**Repo rule: a test leg that runs a fenced block selects it by a line no mutant edits.**~~
    status: completed
    severity: P3
    owner: matrix (tab59@matrix, 2026-11-28: instance 4 + the mechanical check)
    2026-11-28: rule RECORDED by PR #150 (bfde0cd, CLAUDE.md "A leg that runs
    a fenced block selects it by a line no mutant edits"). Still open: L56
    instance 4 (check-orca-nudge.sh BLOCK leg, mutant
    block-unquoted-delimiter) and the mechanical check in
    check-orca-nudge-controls.sh — shard
    memory/tasks.d/2026-11-27-docs-matrix-shard-flip-and-block-select-rules.md
    lines 59-60.
    From tab25@roles (L46): three of its mutants first went red only because
    the block they mutated was no longer found, not because the leg caught
    the defect. Source: `memory/tasks.d/2026-11-01-fix-roles-rename-rebind-hardening.md`.
    DONE 2026-11-28: PR #157 merged `a4a0c55` (test only, no bump). tab59
    done (msg_4c562c2a4287), head 77c1caa = Handoff; update-branch after
    #156 -> deae7af, CI 70/70 green. Instance 4 fixed (BLOCK accepts both
    quote forms; `|| true` pinned by case + mutant block-no-or-true);
    mechanical selector check built in check-orca-nudge-controls.sh (rule
    text moved to its header, CLAUDE.md a pointer); review also made
    RULE2BLOCK's fill2 per field. Controls 561/561 over 527 mutants, every
    leg keeps a unique kill. matrix parked, branch deleted. Residuals (3
    P3s): `memory/tasks.d/2026-11-28-test-matrix-block-select-check.md`.

L57. **An open AskUserQuestion drops out of NEEDS YOU before the operator sees it.**
    status: completed
    CLOSED 2026-11-01 — PR #120 merged `859eef6` (1.49.0), on the operator's
    AskUserQuestion "Yes, merge #120" (the auto-mode classifier had denied the
    first merge attempt as `[Merge Without Review]`). tab28@roles fixed the
    `rule-worker-may-ask` control MISS (`e548fcb`, checker made stricter);
    tab29@roles bumped 1.48.0 → 1.49.0 (`f06e82e`) because #119 had shipped
    1.48.0 first. Head `f06e82e` matched, base already included, 12/12 checks
    green. Roles lane parked at `origin/main`, branch deleted, plugin
    freshness rc=0.
    Late handoff from tab27@roles (2026-11-01, `msg_be0f1af29b69`, sent
    because the operator told it to, not on its own): its
    dispatch was `consumer_fenced` after the operator's account switch, so
    its `worker_done` never went; it was alive, not dead. Open parts it
    left for coord@main (not yet filed as items): probe the lost-post
    hypothesis; send the drafted Orca report in PR #120's body; weigh Claude
    Code's push notification as a third signal. Deferred P3s 14-17 are in
    `memory/tasks.d/2026-11-01-fix-roles-needs-you-attention-flag.md`.
    severity: P1
    owner: roles (`tab27@roles`, dispatched via Orca 2026-11-01 on the
      operator's AskUserQuestion "L57 + L54 in parallel": task
      `task_8903d78b9cdd`, dispatch `ctx_e9de54da3ef6`, branch
      `fix/roles/needs-you-attention-flag`)
    2026-11-01: tab27@roles stopped (Orca `stop_unverified`) after PR #120's
    review-fix commit `94f87f0`; CI red on one control
    (`MISS rule-worker-may-ask`). New worker `tab28@roles` dispatched on the
    same branch (task `task_4f8b881db546`, dispatch `ctx_2f43dd63e8f5`).
    Operator report, 2026-11-01: after a couple of hours away, coord@main tabs
    show an open AskUserQuestion (merge approvals etc.) that is NOT listed under
    NEEDS YOU on the Agent Dashboard. The question asked here earlier never
    reached coord@main's context (re-pasted later).
    Measured by coord@main (read only): Orca's Claude hooks in
    `~/.claude/settings.json` cover PreToolUse, PostToolUse(+Failure),
    PermissionRequest, Elicitation(+Result), Stop, StopFailure, SessionStart/End,
    UserPromptSubmit, Subagent/Teammate events and PostCompact — NO Notification
    hook. `~/.orca/agent-hooks/claude-hook.sh` only forwards each event with
    curl `--connect-timeout 0.5 --max-time 1.5`, so a slow or failed post (the
    WSL interop error seen 2026-11-01) loses that event silently; the event to
    state mapping lives in the Orca app. Unverified hypotheses: (a) a lost
    PreToolUse(AskUserQuestion) post; (b) a later event (a background task or
    subagent finishing, an Orca nudge) moves the row off `waiting`; (c) a time
    or restart reset inside Orca. Live probe started: a logger records this
    session's row every 30 s while an AskUserQuestion stays open.
    Mitigations to weigh: `orca-ide worktree set --unread --comment` (the sidebar
    unread dot, documented "to ask for a person's attention"); Claude Code's
    push notification; a report to Orca with the probe log.
    Operator screenshots, same moment (2026-11-01 ~17:15 CST): dpc-pro
    coord@main had an AskUserQuestion open ("Deploy", "Enter to select");
    the dashboard read "2 total" (compound-engineering, artist360-docs, both
    WORKING) and listed dpc-pro in NO column. `worktree ps` at 17:52: the
    dpc-pro agent row `done`, tool None, updated 17 min earlier (the question
    had been answered by then); `--agent-wait` and `terminal show` give
    `agentWait: null` for every row, so Orca's terminal-screen wait check
    did not fire either. `worktree ps` lists 15 agent rows; the dashboard
    shows 2, so it filters rows by a rule not in any help text.
    PROBE RESULT (coord@main, this tab): an AskUserQuestion opened at 17:52;
    `worktree ps` read this row `waiting`, tool AskUserQuestion, on every
    30 s sample until it was answered at 18:19 (52 samples), including after
    a background task finished at ~18:00. The operator saw this tab in NEEDS
    YOU for 20+ minutes. So: no expiry within 27 minutes, and a background
    task finishing does not clear `waiting` (hypotheses b and c weakened).
    dpc-pro's miss stays unexplained; next: probe a lost-post (hypothesis a)
    and add the `worktree set --unread --comment` attention flag when cepa
    asks (does not depend on hooks). Log:
    session scratchpad `needs-you-probe.log` (not committed).

L58. **L55 follow-ups: reused-lane rm after squash merge; create resume; archive pre-check.**
    status: completed
    CLOSED 2026-11-01 — PR #123 merged `f53331c` (1.50.0), on the operator's
    AskUserQuestion "Yes, merge #123" (classifier denied the first try).
    tab9@integrity Handoff `done` at `cc5afd1`, base already included,
    12/12 checks green, review P1 applied. Adds `orca-lane-reflog.sh`.
    Deferred P3 #14 and #15 in `memory/tasks.d/2026-11-01-fix-integrity-lane-followups.md`.
    Integrity lane parked at `origin/main`, branch deleted, freshness rc=0.
    severity: P2
    owner: integrity (`tab9@integrity`, dispatched via Orca 2026-11-01 on the
      operator's AskUserQuestion "L47 + L58 in parallel": task
      `task_dde0c2487da4`, dispatch `ctx_f6d836d4a425`, branch
      `fix/integrity/lane-followups`)
    From PR #118 (tab26@roles). (1) rm refuses a reused lane after a squash
    merge and branch deletion, because its HEAD reflog holds commits no
    origin ref has (§11b's test, per the operator's #4 decision); tab26
    recommends a sanctioned PR-state check of those commits. (2) Deferred
    #4 create resume after a partial failure and #16 check the main
    checkout's orca.yaml before the archive hook runs (first), then #17, #28,
    #30. Source: `memory/tasks.d/2026-11-01-feat-roles-orca-lane-lifecycle.md`.

L59. **The quoted-value injection shape is still live in `compound.md` and autonomy §11b.**
    status: completed
    CLOSED 2026-11-01 — PR #124 merged `ee16b2e` (1.50.1), on the operator's
    AskUserQuestion "Yes, merge #124". tab3@gain Handoff `done` at `bb51a1f`
    (main merged in, 1.49.2 → 1.50.1), CLEAN, 12/12 checks green; main was
    ahead only by `c1b1673` (punch-list doc, no shared file), so no second
    update. Probe after merge lists only `sweep.md:555` (prose). Gain lane
    parked at `origin/main`, branch deleted, freshness rc=0.
    severity: P3
    owner: gain (`tab2@gain`, filed and dispatched 2026-11-01 on the
      operator's AskUserQuestion "File L59 for gain": task `task_ec6f2adb77a3`,
      dispatch `ctx_c7159a0fde26`, branch `fix/gain/quoted-values-compound-11b`)
    2026-11-01: tab2@gain reported `done` (PR #124, head `6c43762`, 0 P1/P2;
    probe now lists only `sweep.md:555`). #124 said 1.49.2, below main's
    1.50.0 after #123. tab3@gain dispatched to merge main and bump to 1.50.1
    (task `task_e89cce844ff9`, dispatch `ctx_689ddaff3893`). Deferred:
    per-run heredoc delimiter (finding 4) and a drafted CLAUDE.md rule, both
    in `memory/tasks.d/2026-11-01-fix-gain-quoted-values-compound-11b.md`.
    Found by tab1@gain (L50, PR #121). Model-filled values sit inside quoted
    shell strings, so a quote in the value breaks out before the later check
    (repo CLAUDE.md: read them through a quoted heredoc). Probe, re-run by
    coord@main on `a85eb85`:
    `grep -nE "=['\"]<" plugins/cepa/commands/*.md plugins/cepa/skills/autonomy/SKILL.md`
    → 8 live sites: `compound.md:251,322,325,548`, `SKILL.md:1305,1306,1329,1330`
    (also `compound.md:238`, a comment, and `sweep.md:555`, prose about the
    closed site). Source: `memory/tasks.d/2026-10-31-refactor-roles-send-block-stdin.md`
    finding 5.

L60. **A Run dispatch that fails at start reaches nobody: no escalation, and `orca-health.sh` says `ok`.**
    status: completed
    CLOSED 2026-11-16 — PR #138 merged `ac48315` (1.56.0), tab38@matrix
    (head b65cf97 = Handoff, 24/24 CI pass). Fixed: a dispatch that fails at start now raises an alert (live probe on the evidence Run confirmed). Open: the run-use fence probe (shard item 7).
    Residuals: memory/tasks.d/2026-11-16-fix-matrix-orca-reliability-set.md.
    severity: P2
    owner: gain (unassigned worker; filed 2026-11-01 on the operator's answer
      "file L60, P2, for gain, but we're going to slow down and let things
      catch up before we continue" — do not start until the operator says)
    NEXT (operator 2026-11-08, AskUserQuestion "Reliability set"): the next
    coord@main starts L60 + L74 + L84 as one worker, after the re-bind probe
    below. This lifts the 2026-11-01 hold on L60 and approves L74's rule 8
    change.
    Evidence: tab31@roles, task `task_93b21c682afb`, dispatch
    `ctx_6e3509555ba9` (Run `run_5682a0ed1455`). `worker-show` read by
    coord@main: dispatched 03:07:13 UTC, `stage: agent_readiness`,
    `timeoutMs: 60000`, `lastError: terminal_exited`, `lastHeartbeatAt: null`,
    status `failed` at 03:08:14 UTC; the agent terminal was gone from
    `terminal list`. Cause of the exit not recorded (likely the account
    limit that broke the previous coord@main). Orca sent NO inbox message for
    it (it did send `stop_unverified` escalations for tab27/tab8 earlier the
    same day), and `orca-health.sh` with the Run named printed `ORCA health:
    ok` on every coordinator turn after it. coord@main saw it only when the
    operator asked "have the other sessions returned completely?".
    Related evidence: tab27@roles' late handoff says an account switch
    makes Orca fence the Run's dispatches (`consumer_fenced`), and Orca's
    "Agent exited unexpectedly (stop_unverified)" escalations for tab27 and
    tab8 were about live workers. The tab31 failure was within minutes of
    an account switch too, so a switch is a candidate cause; not proven.
    Second candidate for the fence (coord@main, 2026-11-01): the re-bind
    itself. `orca-rebind.sh` ran `run-use` (consumer_generation 3 → 4), and
    the two `stop_unverified` escalations were on the FIRST inbox read after
    it; the inbox was not read before it, so the order is unknown. If
    `run-use` fences live dispatches, `orca-rebind.sh` must say so and the
    coordinator must prompt each fenced worker to send its report (tab27
    sent its late handoff only when the operator told it to; tab8 never
    did). Probe first: one live worker, read the inbox, re-bind, read again.
    Same class as L34 (a dead session nobody sees). Fix candidate: the
    health check reads the Run's dispatches (`worker-show` or a dispatch
    list) and alerts on any `failed` dispatch it has not acked, with
    `lastError` and `stage` in the alert text. Touches `orca-health.sh`,
    which PR #122 (L47) also edits: merge after #122.

L61. **Reach a restarted coordinator: `coord:<repo>` address + on-disk outbox.**
    status: completed
    CLOSED 2026-11-02 — PR #127 merged `5a271ab` (1.54.0) on the operator's
    AskUserQuestion "Merge #127". tab5@gain fixed the `handoff-no-rule1`
    control (head be1977a = Handoff, CI 4/4 green, CLEAN). gain parked,
    branch deleted, both hops, freshness rc=0 (loaded 1.54.0). First live
    `coord:dpc-pro` send: resolved to term_b4cdd4b7…, stored
    msg_b6ebcbd11041, outbox marked delivered. Pointer written:
    `~/webapps/worktree-blueprint/MOVED-TO-CEPA.md`. Follow-ups: L69.
    severity: P1
    owner: gain (unassigned worker; after #122 — merged)
    2026-11-02: tab4@gain dispatched via Orca (Run run_5682a0ed1455, dispatch
      `ctx_1e032312155c`) after the operator chose "apply all as recommended".
    Design (approved by the operator 2026-11-02; local, docs/ is gitignored):
    `docs/superpowers/specs/2026-11-02-fleet-coord-reach-and-lane-stacks-design.md`,
    "Piece 1" and "Builder-check answers" 1-5. Plan review 2026-11-02:
    `todos/review-2026-11-02-085725-main.md` (25 of 25 applied). Evidence: artist360
    `docs/handoff/2026-10-31-coord-main-deploy-loop.md:10-11,103-108`
    (`merged #N` sent to a closed coordinator tab); a failed send's alert file
    holds no body (`~/.local/state/cepa/orca-alerts/*.alert`, read
    2026-11-02). Touches `orca-send.sh`, `orca-health.sh`, §12b rules 1/2/8.
    2026-11-02: tab4@gain done, PR #127 (head 967ee40). coord@main merged
    main + re-bumped 1.54.0 → 68f5cdb. CI red (also red at 967ee40):
    orca-detection control `handoff-no-rule1` not killed — #127's handoff.md
    note adds a second §12b rule 1 citation. Fix dispatched to tab5@gain
    (dispatch `ctx_7ebae4bf47b8`) on the same branch.

L62. **Shared lane & stack scheme as a cepa skill (PR B; gate is L66, setup check is L67).**
    2026-11-02: tab10@integrity `done`, PR #125 (head 9fa0628, 1.52.0); 6 P3s
    deferred to `memory/tasks.d/2026-11-02-feat-integrity-lane-stack-skill.md`.
    `stacks:over:<n>` alert owner: L61 (tab4@gain wires it to L66's
    read-only `stack-gate.sh --count`).
    status: completed
    CLOSED 2026-11-02 — PR #125 merged `b549e02` (1.52.0) on the operator's
    AskUserQuestion "Merge #125". Head 9fa0628 = Handoff; update-branch →
    793c5a4, CI 4/4 green; main then gained only the punch list. integrity
    parked, branch deleted, both hops, freshness rc=0 (loaded 1.52.0).
    severity: P1
    owner: integrity (unassigned worker)
    2026-11-02: tab10@integrity dispatched via Orca (Run run_5682a0ed1455, dispatch
      `ctx_d18257835907`) after the operator chose "apply all as recommended".
    Design: same doc, "Piece 2", "Piece 3", "Builder-check answers" 6-7.
    Replaces `~/webapps/worktree-blueprint/` (not under git, pre-Orca, names
    the forbidden `make worktree branch=`). Includes the coord@main
    first-prompt template and a `/cepa:setup` check. Evidence: dpc-pro
    `worktree-init` counts stacks with `docker ps -a` and checks only at
    create (Makefile `worktree-init`, read 2026-11-02).

L66. **Stack gate script `stack-gate.sh` (PR C), runs the start under its lock.**
    status: completed
    CLOSED 2026-11-02 — PR #126 merged `2a899a3` (1.53.0) on the operator's
    AskUserQuestion "Merge #126". tab33@roles done (head c04afba = Handoff);
    coord@main merged main (kept both CI jobs) and re-bumped to 1.53.0 →
    03d369b, CI 4/4 green. roles parked, branch deleted. Deferred P2/P3s:
    L68 and `memory/tasks.d/2026-11-02-feat-roles-stack-gate.md`.
    severity: P1
    owner: roles (unassigned worker)
    2026-11-02: tab33@roles dispatched via Orca (Run run_5682a0ed1455, dispatch
      `ctx_77507ac03527`) after the operator chose "apply all as recommended".
    Design doc "Builder-check answers" 6 and "Plan-review decisions" #14,
    #19. Config `~/.config/cepa/stack-gate.conf`. Before fleet launch.

L67. **`/cepa:setup` check for the lane & stack scheme (PR B2, after launch).**
    status: completed
    CLOSED 2026-11-17 — PR #141 merged `5290bd0` (1.59.0). tab42@optimization
    (head cddc1d3 = Handoff). coord@main merged main in and re-bumped
    1.58.0 → 1.59.0 (68d762e) after #140 took 1.58.0; 32/32 CI pass.
    /cepa:setup check 8 (`plugins/cepa/scripts/lane_scheme.py`) reports
    decision #20's scope; check-lane-stack.sh's YAML leg uses the same
    parser. 0 MISS over 10 fleet repos read through gh api. Review: 32
    findings, 25 applied, 7 deferred in
    todos/review-2026-11-17-154632-feat-optimization-setup-lane-stack-check.md;
    #26 and #30 filed as L90 and L91 (operator 2026-11-17).
    severity: P2
    owner: unassigned (after L62 and L66)
    Scope per "Plan-review decisions" #20.

L63. **Each repo adopts L61 + L62 (hand-off to each repo's coord@main).**
    status: completed
    CLOSED 2026-11-03 — all 8 repos on the scheme (farmtender excluded by
    the operator). Last report: contexthub msg_285166ac1f8b (PRs
    contexthub#102 fd8c594, #103 8446b0d; navigator, curator, translator
    parked 8446b0d, each Setup tab gate ok + migrate + stopped; cassidy,
    lorena removed on the operator's yes; verified in Orca's worktree list
    2026-11-03). Follow-ups: L77, L78, L79.
    severity: P2
    owner: coord@main (hand-offs only; each repo's coord@main does the work)
    UNBLOCKED 2026-11-02 (1.54.0). dpc-pro told via `coord:dpc-pro`
    (msg_b6ebcbd11041). After L61, L62 AND L66 ship (tab10@integrity, 2026-11-02: the skill cites
    the gate, so adoption waits for it). Live coordinators that asked to be
    told: dpc-pro coord@main `term_b4cdd4b7-56c8-460d-a789-3eb4168e9e9c`, Run
    `run_11d22a5bc5fc` (status msg 2026-11-02). Per repo: stop-after-setup, call the gate,
    fix `orca.yaml`, rebuild old lanes under the same names (rm, then
    create). Known: dpc-pro 6 plain lanes (apgar, bath, cori, levi,
    taussig, wright: keep names), helm 3, kcprimetime 2; dpc-pro-docs has no
    `orca.yaml`; kcprimetime #30 and farmtender #79 unmerged. farmtender
    keeps its no-stack setup.
    SURVEY 2026-11-02 (coord@main; read from `orca-ide worktree list/ps`
    and GitHub only, no other repo's directory touched):
    - Rebuild after each repo's setup fix merges (no Docker repo's base
      calls `stack-gate.sh` yet: Makefile on base + `gh search code`):
      dpc-pro@dev apgar bath cori levi taussig wright (dpc-pro's L100, in
      progress); artist360@dev cake jolene lambchop lucero sonvolt
      waxahatchee; helm lane1-3; contexthub cassidy lorena (Orca-made, but
      setup ran ungated).
    - Non-Docker: kcprimetime lane-a lane-b (old-style, recreate);
      dpc-pro-docs billing comms patients setup (add `orca.yaml` first;
      rebuild only if its setup installs something). Keep artist360-docs
      and compound-engineering lanes. No lanes: ci-ops-self-hosted,
      dpc-insider-www, dpc-pro-www, hillberry-app, youtube, video-producer,
      dpc-pro-marketing, farmtender.
    - Notes: kcprimetime #30 MERGED 2026-11-01. farmtender #79 not found
      on GitHub (`evanemerson/farmtender` is empty; local remote not read).
    - OPERATOR DECISION 2026-11-02: recreate nothing until L70 #1 merges;
      then fix the first-prompt template (L71) and send each repo's
      coord@main its filled prompt via `coord:<repo>`. Order: dpc-pro,
      kcprimetime, then contexthub / helm / artist360 one repo at a time,
      then dpc-pro-docs. dpc-pro told to hold (`msg_90d984b3fe22`).

L64. **Shared `worktree-init` code with a small per-repo config (later).**
    status: deferred
    severity: P3
    owner: unassigned
    Operator 2026-11-02: "same behavior now, shared code later". After L63.

L65. **A nudge is skipped without an alert when `worktree ps` times out.**
    status: completed
    CLOSED 2026-11-17 — PR #139 merged `a87f427` (1.57.0). tab39@matrix
    (head b8f39d2); tab40@matrix split the nudge controls into 12 CI
    shards after 3 of 4 hit the 10-minute bound (head 9aadb2b, 32/32 pass).
    Fixed, wider than the item (operator kept it 2026-11-17): every nudge skip
    or failure except one on the target's own row writes a `nudge_skipped`
    alert. orca-lab told about the new kind (same outbox file as L87).
    severity: P3
    owner: unassigned (fold into L60 or L61 if adjacent)
    Evidence: dpc-insider-www `docs/handoff/2026-10-31-coord-main-worktreeinclude.md:24`
    — send stored, nudge skipped ("worktree ps failed or timed out"), the
    operator had to ask for an inbox check.

L68. **Gate lock held through a cold `up -d --build` (PR #126 deferred P2 #7).**
    status: completed
    CLOSED 2026-11-02 — PR #128 merged `af9b4b1` (1.54.1) on the operator's
    AskUserQuestion "Merge #128". tab34@roles done (head 0789a74 = Handoff,
    CI 15/15 green, branch already contained main). Setup and `make up` now
    build outside the gate; the gate wraps only `up -d --no-build`. roles
    parked at af9b4b1, branch deleted, worker tab closed (absent from
    `terminal list`), loaded plugin 1.54.1 (freshness rc=0). Follow-ups: L70.
    severity: P2
    owner: roles (tab34@roles)
    tab33@roles: the lock covers the whole start command; at fleet launch a
    cold build per lane can push a third lane past 600 s and get "lock busy".
    Recommended (worker's pick): the lane-stack skill says build OUTSIDE the
    gate, `make up` runs only `up -d`. Other deferred P3s:
    `memory/tasks.d/2026-11-02-feat-roles-stack-gate.md`.

L69. ~~**L61 follow-ups from PR #127's review (finding #15 + P3s #16-#26).**~~
    status: completed
    severity: P2
    owner: optimization (tab58@optimization, 2026-11-28: #16-#26)
    #15 (P2): a new coord@main is shown, for 7 days, every message its
    predecessor already received live (plan-review #10's rule). Worker's
    recommended fix: keep the `msg_` id in the delivered file name and show
    only messages still unread in Orca — changes #10's rule, operator's call.
    DECIDED 2026-11-02 (operator): KEEP the 7-day re-show; #15 is closed as
    "keep", no code change. Why: Orca's `read` flag does not prove a session
    acted (inbox row `tab3@bath done: PR #305` has read=1, delivered_at
    null), so "unread only" can lose the message #10 protects; each re-shown
    file is labelled "delivered to <handle>, which is not live now", is shown
    once, then acked; a shown message is never acted on before the operator
    answers, and `gh pr merge` needs the operator's approval. Revisit only if
    L63's roll-out makes re-shows noisy.
    #16-#26: `todos/review-2026-11-02-094119-feat-gain-coord-outbox.md`.
    DONE 2026-11-28: PR #156 merged `f918ce9` (1.63.3). tab58 done
    (msg_82e9ab54cf92), head 9a20d67 = Handoff; update-branch -> b269e33,
    where the orca-outbox job was cancelled at its 10-minute bound (controls
    12.5 min, every step green; main took 9.5 min). coord@main raised that
    job's timeout-minutes to 25 on the branch (6c8b39a), CI 70/70 green.
    All of #16-#26 re-measured as still holding; fixed #16-#19, #21, #22,
    #24-#26; deferred #20 and #23 (operator choices) plus review P3s to
    `memory/tasks.d/2026-11-28-fix-optimization-outbox-p3s.md` (items 1-12).
    optimization parked, branch deleted, tab58's terminal gone from
    terminal list, loaded plugin 1.63.3 (freshness rc=0).

L70. ~~**Stack-gate follow-ups from PR #128 (builds outside the gate).**~~
    status: completed
    severity: P2
    owner: unassigned (each needs an operator design choice first)
    Four items, filed by tab34@roles in
    `memory/tasks.d/2026-11-02-fix-roles-gate-build-outside-lock.md`:
    1 (P2) builds run outside both gate ceilings (no stack count, no RAM
    check) — semaphore, MemAvailable check, or build only when missing;
    2 (P2) setup holds the lock through migrations; 3 (P2) `up -d
    --no-build` still pulls images and waits on health under the lock;
    4 (P3) a lock-holder file so "lock busy" names the holder.
    Item 1 DONE 2026-11-02: PR #129 merged `2db0812` (1.55.0) on the
    operator's "merge it when ci is green". Operator chose A + C:
    `stack-gate.sh --build` holds a machine-wide build lock (one build at a
    time, build_wait_seconds 3600), skips with no lock when every image
    exists, `make up BUILD=1` always rebuilds. tab35@roles done (head
    7ba45a8 = Handoff); coord@main ran update-branch → 9524b14, CI 15/15
    green. roles parked, branch deleted, worker tab closed, loaded plugin
    1.55.0 (freshness rc=0). Deferred, operator's call:
    `memory/tasks.d/2026-11-02-fix-roles-bounded-builds.md` — #16 (P2) skip
    on a build-input hash so base drift rebuilds; #17 (P2) a build time
    limit; #18-#19 (P3). Items 2-4 above stay open.
    DECIDED 2026-11-28 (operator, this session): items 2-4 all —
    pre-pull images outside the gate, gate only `up -d --no-build`, run
    migrations after the lock is released (the stop trap still covers
    them), and a holder file so "lock busy" names the holder. owner:
    formulation (tab52@formulation).
    tab52 done 2026-11-28: PR #151 (coord re-bumped to 1.62.0), pending CI.
    DONE 2026-11-28: PR #151 merged `616ec4c` (1.62.0). Head 4f2b028 CI
    70/70 green; base drift after it was the punch list only (no shared
    file, no code). Branch deleted; formulation lane already holds tab57's
    branch. Loaded plugin 1.62.0 (freshness rc=0). Still open, filed in
    the PR's shards: the build-lock holder
    (`memory/tasks.d/2026-11-27-fix-formulation-gate-release-early.md`
    item 1) and #16-#19 of `2026-11-02-fix-roles-bounded-builds.md`.

L71. **coord@main first-prompt template fixes (lane-stack skill), after L70 #1.**
    status: completed
    CLOSED 2026-11-02 — PR #130 merged `8502288` (1.55.1) on the operator's
    AskUserQuestion "Merge #130". tab36@roles done (head 5be0eb3 = Handoff,
    CI 15/15, branch contained main). Step 1 names the Run (run-show →
    run-create, cites §12b rule 2); step 2 states the 1.55.0 build
    contract; step 5 covers every lane whose setup ran before the fix. The
    skill held no kcprimetime/farmtender note, so (c) removed nothing.
    Review: 6 P3, 4 applied (`todos/review-2026-11-02-194955-docs-roles-coord-first-prompt-fixes.md`).
    roles parked, branch deleted, worker tab closed, plugin 1.55.1 (rc=0).
    severity: P2
    owner: roles (tab36@roles)
    Found in the L63 survey 2026-11-02: (a) step 1 must create a Run named
    `<repo> coord@main` when the named Run's objective does not start that
    way (§12b rule 2), or `coord:<repo>` cannot reach it — this session hit
    it (old Run "cepa coord@main"); (b) step 5 "lanes Orca cannot use"
    misses Orca-made lanes whose setup ran before the fix merged
    (contexthub cassidy, lorena): say "every lane whose setup ran before
    the fix merged"; (c) drop the stale kcprimetime #30 / farmtender #79
    notes wherever they are restated.

L72. **Orca 1.4.246 returns a short form from run-list/run-show/run-current; cepa reads the old form.**
    status: completed
    CLOSED 2026-11-02 — PR #131 merged `2fbb903` (1.55.2) on the operator's
    re-approval at head 80d0e03 (first approval was at 222333f; the worker
    then pushed 80d0e03, so the head check stopped the merge, as designed).
    `--full` on the 13 Orca orchestration reads AND on send / worker_done /
    reply: on 1.4.246 `send` printed `{messageId, warnings}`, so every
    orca-send.sh send reported exit 5 though Orca stored it (a second P1).
    orca-health.sh had printed `ok` on the short inbox; it now raises
    `orca-unreadable:inbox`. CI 15/15. Plugin 1.55.2 (rc=0). Deferred:
    `memory/tasks.d/2026-11-02-fix-roles-orca-full-reads.md`; `check`: L73.
    severity: P1
    owner: roles (tab37@roles)
    Measured 2026-11-02 ~02:15 UTC, `orca-ide --version` 1.4.246 (was
    1.4.245 earlier the same day). Without `--full`: `run-list` rows hold
    only `id`, `objective`; `run-show --id` returns `runId`, `objective`,
    `removedWork` (no `run` object, no `coordinator_handle`, no
    `consumer_generation`); `run-current` returns `runId`, `objective`.
    With `--full` the old shape returns. Impact: `orca-send.sh`'s `coord:`
    resolver (`run-list --limit 100 --json`) sees no handle, so every
    `coord:<repo>` send goes pending; `orca-rebind.sh` and `orca-health.sh`
    read `run-show`/`run-current` for the holder and generation. Blocks the
    L63 prompts (operator: "fix first").

L73. **`orchestration check` also returns a short form on Orca 1.4.246.**
    status: completed
    CLOSED 2026-11-03 — PR #132 merged `1145fbe` (1.55.3) on the operator's
    AskUserQuestion "Merge #132". tab1@matrix done (head 6f5c5f6 = Handoff,
    CI 15/15). `--full` on every check / peek / drain / --wait in autonomy
    §12b rules 1, 5, 8 and in orca-nudge.sh's typed text. Measured: a
    `check --full` drain marks its batch read itself (deliveryAcknowledged
    true), so --ack after it is a no-op. The operator's ~/.claude/CLAUDE.md
    lines 267 and 269 now say `--full` too (backup
    ~/.claude/CLAUDE.md.bak-2026-11-03-check-full). Plugin 1.55.3 (rc=0),
    matrix parked, worker tab closed. Follow-ups: L74, L75.
    severity: P2
    owner: matrix (tab1@matrix)
    Measured by coord@main 2026-11-03 ~04:00 UTC on a real message
    (`msg_c4179f7118ad`): `check --run <run> --json` returned the message
    with `from_handle` and `created_at` null and NO `deliveryId`, and it
    consumed the message (a later `check --peek --full` showed 0), so it
    could not be acked. `check --full` returns `deliveryId`. Every rule 5 /
    rule 8 `check` and `check --peek` in autonomy §12b, the nudge text that
    tells a session to run `check`, and any script that reads `check`
    output need `--full`. Until then, coord@main runs `check ... --full`.

L74. **A `check --full` drain marks its batch read at once, so a lost drain output loses the batch.**
    status: completed
    CLOSED 2026-11-16 — PR #138 merged `ac48315` (1.56.0), tab38@matrix
    (head b65cf97 = Handoff, 24/24 CI pass). Fixed: the rule 8 drain change (operator approved 2026-11-08); live probe confirmed the drain replay. Open: the same-request replay (shard item 6).
    Residuals: memory/tasks.d/2026-11-16-fix-matrix-orca-reliability-set.md.
    severity: P2
    owner: unassigned (a §12b rule 8 change; operator's call)
    NEXT (operator 2026-11-08, AskUserQuestion "Reliability set"): the next
    coord@main starts L60 + L74 + L84 as one worker, after the re-bind probe
    below. This lifts the 2026-11-01 hold on L60 and approves L74's rule 8
    change.
    Measured by tab1@matrix on Orca 1.4.246 (PR #132, review finding 3,
    deferred): `check --full` returns `deliveryAcknowledged: true`. A bound
    Run's coordinator that drains and then loses the output (crash, context
    end) has lost those messages. Option: every session processes from a
    peek first and drains only after it acted, as unbound sessions already
    do. `memory/tasks.d/2026-11-03-fix-matrix-check-full.md` item 5.

L75. **`stack-gate.sh --build` never skips when compose lists pull-only images.**
    status: completed
    CLOSED 2026-11-05 — PR #136 merged `2312e5f` (1.55.7). `stack-gate.sh
    --build` reads `build:` sections from `config --no-env-resolution
    --format json` with python3; a failed read still builds. Beyond the
    brief, approved at merge: a project with no `build:` section skips with
    no lock. No real image build ran. Residuals: shard
    2026-11-05-fix-optimization-setup-timeout-gate-pull-only.md.
    severity: P3
    owner: optimization (tab3@optimization)
    Reported by helm coord@main 2026-11-03 (msg_8809354c315e; helm residual
    #18): `compose config --images` lists pull-only images (nginx, mailpit)
    that are never built, so on a machine without them the "all images
    exist" check fails and every start builds. Safe (it builds under the
    lock), only slow. Fix: check only services that have a `build:` section.

L76. **Orca's saved per-repo hook settings can shadow `orca.yaml`; cepa does not check them.**
    status: completed
    CLOSED 2026-11-03 — PR #133 merged `c0fc4bd` (1.55.4) on the operator's
    AskUserQuestion "Merge #133". tab1@optimization built the check
    (orca-lane.sh create and rm refuse when hookSettings shadow orca.yaml's
    setup or archive; unknown shape refuses; create re-checks the parked
    lane's HEAD:orca.yaml). Measured in Orca 1.4.246's code: setup and
    archive resolve separately; unset policy + non-empty local script also
    means local-only; run-both runs orca.yaml then local; wait-for-setup
    wins from either side, so a saved start-immediately needs no check.
    CI: the new mutants pushed the orca-lane job past its 10-minute bound
    (12m06s, cancelled); on the operator's choice tab2@optimization sharded
    the controls 1/4..4/4 (jobs 4m16s, 2m41s, 3m44s, 3m17s). CI 18/18.
    Plugin 1.55.4 (rc=0), optimization parked, worker tabs closed.
    severity: P2
    owner: optimization (tab1@optimization, tab2@optimization)
    Reported by dpc-pro-docs coord@main 2026-11-03 (msg_973360628a62):
    with `hookSettings.commandSourcePolicy: "local-only"`, Orca runs the
    LOCAL setup script (or none when it is empty) and ignores orca.yaml's
    `scripts.setup` (renderer resolver, Orca 1.4.246); the CLI has no
    setter. Read with `orca-ide repo show --repo id:<repoId> --json`.
    Survey by coord@main 2026-11-03: local-only + `npm install` in
    kcprimetime (its new lanes sprinter/suburban likely ran it; kcprimetime
    told, msg_f3ff6e41d601) and artist360-docs; local-only + matching
    script in dpc-pro-docs (operator set it); unset in artist360,
    contexthub, dpc-pro, helm, compound-engineering. Unmeasured: a saved
    `setupAgentStartupPolicy: start-immediately` (dpc-pro, kcprimetime,
    artist360-docs) vs orca.yaml's `wait-for-setup` — which wins.
    Fix (operator: "File + start now"): `orca-lane.sh create` and the
    first prompt's step 2 read hookSettings and refuse / warn on a shadow.
    kcprimetime re-check DONE 2026-11-03 (msg_eafb874e9649): sprinter and
    suburban ran `.git/worktrees/<lane>/orca/setup-runner.sh` = `set -e; npm
    install` (the local script), not orca.yaml's; package-lock.json
    unchanged, no worker had started, no rebuild. Operator clears local-only
    in Orca Settings. Orca's generated setup-runner.sh is ground truth for
    which setup ran (passed to tab1@optimization, msg_976d201f9a98).
    kcprimetime follow-up (msg_e2fcd4f416ab): after the operator's change,
    `repo show` reads wait-for-setup but still local-only with an EMPTY local
    setup, while the Settings UI shows "orca.yaml - shared with your team"
    and no source control. UI and CLI disagree; local-only + empty runs no
    setup per the resolver read. Passed to the worker.
    Correction from dpc-pro-docs 2026-11-04 (msg_f8169c3f6f27, corrects
    msg_973360628a62; reported, not measured here): the local setup box is
    not the best fix, as it keeps two copies of setup. Settings > Worktree
    Hooks > Advanced (below Archive Script) > Command source = "orca.yaml
    only", then empty the local box; this sets commandSourcePolicy to
    shared-only. Its throwaway lane's setup-runner.sh held only the
    orca.yaml command; lane removed. So the Settings page does have this
    control, against both its earlier report and kcprimetime's "no source
    control" above. The CLI still has no setter. Follow-up: L80.

L77. **`orca-lane.sh rm` defects found by dpc-pro's lane rebuild (msg_4bd3088f7942).**
    status: completed
    CLOSED 2026-11-04 — PR #134 merged `a63e434` (1.55.5) on the operator's
    AskUserQuestion "Merge #134". Items 1-6 fixed. Item 3 took the
    fail-closed form: the Ending line lists the terminal handles. Item 2: a
    checkout that does not move HEAD writes no reflog entry, so at the tip
    the Ending line hops through origin/<base>~1. Beyond the brief: an
    unusable or unreadable `trunk:` override now refuses every rm in that
    repo. Stubs only; no real row read `orphaned: true`. Residuals: shard
    2026-11-04-fix-matrix-orca-lane-create-timeout-rm-defects.md.
    severity: P2
    owner: matrix (tab2@matrix)
    1. `orca-lane-reflog.sh` rule 1 vouches only for PRs merged into the
       repo's DEFAULT branch. dpc-pro's default is main but every PR merges
       into dev, so squash-merged lane commits (apgar 7173f874 in #303, cori
       b347553a in #307, bath ceadc545 amended into 72a5f5e1 in #302) read
       "unlanded" and rm keeps the lane. Fix: accept a PR merged into the
       resolved trunk (autonomy §8). Same shape as cepa's own roles/c3273f0.
    2. After a reflog expire, rm reads the empty HEAD reflog as "unreadable".
       Fail-closed is right; the Ending line should say "re-park at
       origin/<base> to write a landed entry, then ask again".
    3. rm keeps a lane when `worktree ps` lists finished agents (state done,
       orphaned PTYs). A coordinator in auto mode cannot close another
       session's terminal, so the operator must. Fix: a done agent with an
       orphaned PTY does not block, or the Ending line lists the handles.
    Also seen once: rm "worktree rm failed (runtime_error)" on taussig; a
    retry removed it.
    4. (msg_63a0545fc0de) Orca's `worktree rm` returned runtime_error on 3
       of 6 dpc-pro lanes (taussig, apgar, cori). On apgar and cori the
       failed rm had already DELETED 1-2 tracked files (migration .py)
       before it stopped; the retry then refused "it has changes ( D ...)".
       The operator's session ran `git restore`, then rm passed. Fix: after
       a runtime_error, report the deleted tracked paths as Orca's partial
       removal, not as operator changes.
    5. (artist360, msg_452caa830403) rm's orca.yaml check compares the main
       checkout's orca.yaml with origin's DEFAULT branch (orca-lane.sh ~l.870,
       `symbolic-ref refs/remotes/origin/HEAD`). artist360's main checkout
       is on `dev`, so after a dev-only orca.yaml change rm refuses until
       dev deploys to main. Same class as item 1: compare with the branch
       the main checkout tracks (the resolved trunk), not the default.
    6. (contexthub, msg_285166ac1f8b) A pre-scheme lane's checkout lacks the
       worktree-clean target, so the archive hook exits 2 and rm keeps the
       lane. Work-around used: re-park the clean lane at origin/<base>, then
       rm passes. Fix: the Ending line names that step.

L78. **Orca Setup-tab lessons from artist360's lane rebuild (msg_452caa830403).**
    status: completed
    CLOSED 2026-11-05 — PR #136 merged `2312e5f` (1.55.7) on the operator's
    AskUserQuestion "Merge, send warning". tab3@optimization done (head
    405380f = Handoff; coord@main re-bumped 1.55.6 -> 1.55.7 as c9f432e after
    #135 took 1.55.6; 24/24 green). lane-stack contract item 7 owns the
    `timeout` rule; "Reading the `Setup` tab" owns the wait. Unmeasured: no
    real create or Setup-tab hang ran; the 5-minute bound rests on one
    measurement, the 15-minute quiet bound on none. Follow-up: L83.
    Told 2026-11-05: artist360-docs msg_f5f2e96146b9, ci-ops-self-hosted
    msg_9313c88b9010, dpc-pro msg_3243ab7ce306, dpc-pro-docs
    msg_6c6a4bb054a1, helm msg_34c84e235bec, kcprimetime msg_097465e8d3d1.
    Pending in their outboxes (no live coord@main): dpc-pro-www,
    dpc-insider-www, farmtender-laravel, hillberry-app. Not sent: artist360
    and contexthub (found and fixed it). Plugin 1.55.7 (rc=0), optimization
    parked, worker tab gone.
    severity: P2
    owner: optimization (tab3@optimization)
    1. A setup step `timeout <cmd>` that reads stdin hangs in Orca's Setup
       tab: `timeout` puts its child in a background process group, the
       child gets SIGTTIN on the tab's terminal and stops (state T), and
       timeout's TERM never ends it (artist360 ozomatli hung 21 min; fixed
       in artist360#852 with `timeout --foreground -k 30 ... </dev/null`).
       Fix: the lane-stack `orca.yaml` contract requires `--foreground` and
       `</dev/null` for any `timeout` in setup; tell each repo's coord@main
       to check its worktree-init. cepa's own stack-gate.sh runs no such
       `timeout` (grep 2026-11-03: `grep -n 'timeout ' stack-gate.sh` hits
       a comment only).
    2. The Setup tab appeared up to ~2 min after `orca-lane.sh create`
       returned (porch). The lane-stack "read the Setup tab" step must wait
       for it, not read it at once.
    3. contexthub (msg_285166ac1f8b, contexthub#103) hit item 1's class with
       `compose run` under `timeout` in setup: TTY setup stopped it until the
       300 s kill. Fix there: `-T </dev/null`. Its probe: in a pty,
       `timeout 4 stty raw` rc=124; with `</dev/null` rc=1. So the contract
       rule is: under `timeout` in setup, `--foreground` or `-T </dev/null`.

L79. **`orca-lane.sh create`: Orca's `runtime_timeout` is not a failed create; the re-run advice makes a duplicate lane.**
    status: completed
    CLOSED 2026-11-04 — PR #134 merged `a63e434` (1.55.5) on the operator's
    AskUserQuestion "Merge #134". tab2@matrix done (head 21d0a51 = Handoff;
    22/22 checks green on updated head 317fd7e). create step 2b reads Orca's
    list for up to 120 s after a no-result code, resumes steps 3-6 if the
    lane shows, and otherwise says a lane may still appear. "Run again as
    is" is gone from the script and §12b rule 2. Review found the same class
    in rm; fixed in the same PR. Orca-lane control shards 4 -> 8. Stubs
    only: never run against a real Orca timeout. Plugin 1.55.5 (rc=0),
    matrix parked, worker tab closed. Open for the operator: the shard's
    drafted rule (learning 3): an Orca CLI failure after the request was
    sent is no result, for every write verb.
    severity: P1
    owner: matrix (tab2@matrix)
    contexthub (msg_24a69bb1b3f8, cepa 1.55.4, Orca 1.4.246): `create
    navigator` printed `worktree create failed (runtime_timeout)`; Orca's
    list showed no lane right after, so per rule 2 it re-ran create, which
    failed the same way. Minutes later Orca had finished BOTH: `navigator`
    (on chore/navigator/park, steps 3-6 never ran) and `navigator-2` (on
    park-2, sidebar name also "navigator"); both setups ran. Cleanup
    needed a manual display-name change, an rm that first refused
    (`worktree ps` briefly listed no contexthub rows; second try passed),
    a hand `branch -D` of park-2 (Orca kept it), then a create re-run that
    resumed and parked navigator. `runtime_timeout` is Orca's own error
    (orca-lane.sh l.729 prints it from the JSON), so Orca keeps creating
    after the CLI gives up. Fix: on runtime_timeout (or no JSON / killed by
    the 180 s bound) poll `worktree list` for the lane for a bounded time,
    resume steps 3-6 if it appears, and replace "run again as is" with
    "re-check Orca's list; do not re-run create" until the poll ends.
    Related: L77 (rm), L78 (Setup tab appears late).

L80. **Name Orca's Command source control in the shadow fix text.**
    status: completed
    CLOSED 2026-11-17 — PR #139 merged `a87f427` (1.57.0). tab39@matrix
    (head b8f39d2); tab40@matrix split the nudge controls into 12 CI
    shards after 3 of 4 hit the 10-minute bound (head 9aadb2b, 32/32 pass).
    Fixed: shadow fix text names Worktree Hooks > Advanced > Command source.
    The operator's global CLAUDE.md "New lane" text now names it too (edited
    by coord@main on the operator's answer, 2026-11-17).
    severity: P3
    owner: unassigned
    `orca-lane.sh` H1 and its three shadow refusals, lane-stack §5 and
    autonomy §12b rule 2 say only "the fix is in Orca's Settings". Name the
    control from L76's correction: Worktree Hooks > Advanced > Command
    source = "orca.yaml only", then empty the local box. Confirmed
    2026-11-04: the operator set it on all Node repos, and `repo list`
    reads shared-only with an empty local setup on kcprimetime and
    artist360-docs (no repo reads local-only). Both told:
    msg_bcdcc7c62dd2, msg_646c462bcf39.

L81. **cepa refuses Linux Orca: `ORCA_CLI_COMMAND` ends in `/orca`.**
    status: completed
    CLOSED 2026-11-05 — PR #135 merged (1.55.6) on the operator's
    AskUserQuestion "Merge #135". tab3@matrix done (head 2e34e26 = Handoff;
    24/24 green on updated head 537774a). Item 1: Orca's absolute `orca`
    path passes at all nine cli sites; a path test plus a first-line test
    keeps the screen reader out. Item 3: rule 3 states it; confirmed from
    Orca's installed code only. Item 2 not resolved: shard item 1 says an
    `orca serve` coordinator with no named Run would see
    orca-unreadable:run-current (read from the script, unverified). No run
    on a real Linux Orca host: the first real session runs §12a and reports
    `ORCA: present`. Residuals: shard
    2026-11-05-fix-matrix-orca-cli-path-stale-alerts.md. Plugin 1.55.6,
    matrix parked, worker tab closed.
    severity: P2
    owner: matrix (tab3@matrix)
    orca-lab handoff 2026-11-05 (outbox 20261105T093839Z-9JNErQ53.md, Orca
    1.4.249, cepa 1.55.5; evidence named: orca-lab
    docs/upgrades/2026-11-05-1.4.246-to-1.4.249.md, not read here). It sat
    pending ("no live coord@main could take it"); cause unknown.
    1. When Orca runs on Linux, the cli is an absolute path with basename
       `orca`: Linux desktop app in WSL ~/.config/orca/linux-orca-cli-shim/orca,
       `orca serve` ~/.config/orca/cli/bin/orca. cepa's check refuses both,
       "bare orca on Linux is the screen reader", rc=4. Read by coord@main
       2026-11-05: `grep -n 'screen reader' plugins/cepa/scripts/*.sh` hits
       7 scripts; the check tests the basename. Also in autonomy §12a and
       rule 6's title block (reported). The sender reports the Linux app is
       the first WSL route with native chat and images, and that the
       scripts passed with ORCA_CLI_COMMAND=orca-ide set by hand. Fix idea,
       untested by the sender: accept an absolute path equal to
       ORCA_CLI_COMMAND when its basename is orca.
    2. Not resolved: on `orca serve`, run-show returned
       `coordinator_handle: null` (Windows baseline: a string).
    3. Not in cepa's docs (reported): Orca resumes a finished worker that
       has unread mail (settled-worker-follow-through.ts). A worker that
       only peeks gets a follow-up dispatch: a second worker_done and a
       live terminal in the lane.

L82. **Stale-worker alerts ask the operator for every long worker turn.**
    status: completed
    CLOSED 2026-11-05 — PR #135 merged (1.55.6), same approval. Stale alerts
    count terminal output and a commit on the worker's branch as life; a
    failed read is no life. Live comparison at 45 minutes with no heartbeat:
    main alerted on a working session, the branch did not. Limit: a worker
    hung in a turn whose timer redraws reads as live until the 180-minute
    bound. The no-question ack shape was not built. A false alert on
    tab3@matrix itself on 2026-11-05 (129 minutes, commit 6 minutes old)
    showed the defect while it was being fixed.
    severity: P2
    owner: matrix (tab3@matrix)
    dpc-pro coord 2026-11-05 (msg_c153682cd3e5, Run run_11d22a5bc5fc):
    every worker raised `stale:ctx_…` after 30 minutes while its screen
    showed live work (a 26-minute suite, a 200-repeat run), because a
    worker sends no heartbeat during a long shell job. Rule 8 made each one
    an AskUserQuestion. The operator answered 4 in one night, all "Ignore",
    and asked why they have to press 1. Rule read by coord@main:
    orca-health.sh HB_STALE=30. Proposal: count recent terminal output or a
    commit as life; or a coordinator ack with no question after it reads
    live work on the screen. Worker told to build the first shape.

L83. **Cite lane-stack's Setup-tab wait from §12b rule 2 and `orca-lane.sh`.**
    status: completed
    CLOSED 2026-11-17 — PR #139 merged `a87f427` (1.57.0). tab39@matrix
    (head b8f39d2); tab40@matrix split the nudge controls into 12 CI
    shards after 3 of 4 hit the 10-minute bound (head 9aadb2b, 32/32 pass).
    Fixed: rule 2 and the `create` line cite lane-stack's "Reading the
    `Setup` tab". Global CLAUDE.md "New lane" text updated the same way.
    severity: P3
    owner: unassigned
    #136 left these sites as they were because tab3@matrix held the files:
    rule 2 and the `create` success line say "read the Setup tab" with no
    wait. Both should cite lane-stack's "Reading the `Setup` tab". Probe:
    `git grep -n -i 'setup. tab' -- plugins/cepa/skills/autonomy/SKILL.md
    plugins/cepa/scripts/orca-lane.sh`. Same words in the operator's global
    CLAUDE.md "New lane" text (operator's file). Could ride with L80.

L84. **An Orca CLI failure after the request was sent is no result, for every write verb.**
    status: completed
    CLOSED 2026-11-16 — PR #138 merged `ac48315` (1.56.0), tab38@matrix
    (head b65cf97 = Handoff, 24/24 CI pass). Fixed: a failure after the request was sent is no longer read as no result. Verbs left without a read-back: shard item 8.
    Residuals: memory/tasks.d/2026-11-16-fix-matrix-orca-reliability-set.md.
    severity: P2
    owner: unassigned (reliability set with L60 + L74)
    Drafted by tab2@matrix in #134 (shard
    2026-11-04-fix-matrix-orca-lane-create-timeout-rm-defects.md, learning
    3): "read Orca's state before reporting a failure". L79 was `create`;
    #134's review found the same class in `rm`; both are fixed there only.
    Find every other Orca write verb cepa calls (send, worker-start,
    run-use, terminal rename/close, ack) and apply the rule or state why
    not. Same class as the 2026-11-05 orca-lab handoff that stayed pending
    while this Run was bound (cause unknown; L81 header).

L85. **An offline paired Orca host blocks every "complete read" guard (lane rm, re-bind).**
    status: completed
    CLOSED 2026-11-16 — PR #138 merged `ac48315` (1.56.0), tab38@matrix
    (head b65cf97 = Handoff, 24/24 CI pass). Fixed for re-bind and the other complete-read guards; the omitted host is named in the refusal. `orca-lane.sh rm` stays STRICT while a WSL host is added (operator's AskUserQuestion 2026-11-16, "Keep strict"; review P2: a WSL agent can sit in the lane's directory with no local row). Relaxing waits for shard item 3. The operator removed the WSL host 2026-11-16, which cleared the live block.
    Residuals: memory/tasks.d/2026-11-16-fix-matrix-orca-reliability-set.md.
    severity: P2
    owner: unassigned (fits the reliability set: L84's class)
    orca-lab coord@main handoff 2026-11-08 08:03 UTC (outbox
    20261108T080317Z-VFn8iBg0.md; evidence orca-lab
    docs/upgrades/2026-11-07-1.4.249-to-1.4.253.md, orca-lab PRs #7, #8;
    operator approved filing 2026-11-08):
    1. `orca-lane.sh rm` refuses ("worktree ps was not a complete read")
       while any paired server is offline: unscoped `worktree ps` returns
       `hostScope.omittedHostIds: ["runtime:<id>"]`. `environment rm` does
       not clear it (Orca's known hosts include saved workspace sessions'
       host ids). Questions: scope the read to the repo's own host (a lane
       on `local` cannot have an agent elsewhere)? Name the omitted host in
       the refusal text?
    2. Measured here by coord@main 2026-11-08: `orca-rebind.sh` with
       `confirm:` refused the same way ("terminal list returned a partial
       or unknown shape"): `terminal list --json` had
       `omittedHostIds: ["runtime:f68aea96-2486-4a4a-956a-4da5fcc3136f"]`,
       truncated false, 15 terminals, and the Run's holder term_53ee620c
       absent. So the re-bind of run_ce7a15d01f88 is blocked until that
       host is online or removed. Same fix question as item 1.
    3. Also in the message (orca-lab L10, seen on 1.4.249 and 1.4.253): a
       worker that only peeks gets a follow-up dispatch and a second
       worker_done. §12b rule 3 already documents it (L81 item 3); check
       that worker specs tell workers to drain before worker_done, and
       that coordinators ack the follow-up.
    2026-11-09: host cleared by the operator's Orca restart (orca-lab L16;
    msg_de93b1aec954). Measured: `terminal list` omittedHostIds [], and
    the re-bind of run_ce7a15d01f88 then printed `done`. The defect stays
    open: one offline host still blocks every complete-read guard.
    2026-11-16: second trigger, no offline host needed. orca-lab
    coord@main handoff 2026-11-16 03:14 UTC (outbox
    20261116T031458Z-THES7DSP.md; evidence orca-lab
    docs/research/2026-11-15-wsl-host-test.md; operator approved filing
    2026-11-16). On Orca 1.4.259 an added experimental WSL host is omitted
    from unscoped reads BY DEFAULT (`hostScope.omittedHostIds:
    ["runtime:wsl%3Aubuntu-24.04"]`, selector `--environment
    'Ubuntu-24.04 (WSL)'`). So `orca-lane.sh` complete() (line 462) and
    `orca-rebind.sh` (line 298) refuse in EVERY repo while the host is
    added. Sender reports, not measured here. Extra question: should
    `orca-lane.sh` take an optional environment for a repo added on a
    host? `repo list` without `--environment` returns only the local
    \\wsl.localhost row, so `create` made the lane on the local
    registration. Workaround: remove the WSL host.

L86. **A resumed coordinator re-asks a question that a session end cut off.**
    status: completed
    CLOSED 2026-11-17 — PR #140 merged `171cb25` (1.58.0). tab41@matrix (head
    8da8f62 = Handoff; update-branch → 6cd13c5, 32/32 CI pass). Rule 7: an
    interrupted AskUserQuestion is never an answer or a decline; a resumed
    session re-asks it unchanged with a `Re-ask: ` prefix. /cepa:handoff
    lists open questions (incl. an unanswered `ask`) in `## Unsettled`.
    Item 3, tab41 read Orca 1.4.259's app.asar: a waiting/blocked row is kept
    only while its state is <= 1800000 ms (30 min) old (confirmed in code);
    the name AGENT_STATUS_STALE_AFTER_MS was not found (minified) and the
    live dashboard effect was not measured. No behavior change. Item 4:
    paths untouched. Open: the live re-ask probe (end a session mid-question,
    resume) — run it once on 1.58.0. Review: 1 finding deferred in
    todos/review-2026-11-17-145958-fix-matrix-reask-interrupted-question.md.
    severity: P2
    owner: unassigned
    orca-lab coord@main handoff 2026-11-09 13:56 UTC (outbox
    20261109T135615Z-YAyesqm7.md, orca-lab L17; operator approved filing
    2026-11-09). When a session ends during an AskUserQuestion, Claude Code
    records "[Tool call interrupted: the session ended before this call's
    result was recorded …]", and the resumed session carries on as if
    the question was declined. The decision is lost. Sender's evidence:
    artist360 coord@main 2026-11-08 19:49Z (open about 17 h); cepa
    coord@main 19:52Z. Seen here too: this session's offline-host question
    on 2026-11-08 was interrupted the same way (moot after the host fix).
    1. Rule: on its first turn after a resume, a coordinator whose last
       AskUserQuestion result is an interruption asks it again, unchanged,
       and labels it a re-ask (§12b rule 7, The operator kind).
    2. `/cepa:handoff` names any question open when it ran, so the next
       session asks it.
    3. Sender reports, not measured here: Orca's NEEDS YOU state goes stale
       30 minutes after the last hook event (AGENT_STATUS_STALE_AFTER_MS,
       Orca 1.4.253), so the attention flag (L57) is the only lasting sign.
    4. Outside reader: orca-lab's "needs you" panel reads
       ~/.local/state/cepa/orca-alerts and ~/.local/state/cepa/outbox
       read-only. A PR that moves or renames either one tells orca-lab
       coord@main (via `coord:orca-lab`).
L87. **The 7-day outbox prune alerts on a file that already has an ack marker.**
    status: completed
    CLOSED 2026-11-17 — PR #139 merged `a87f427` (1.57.0). tab39@matrix
    (head b8f39d2); tab40@matrix split the nudge controls into 12 CI
    shards after 3 of 4 hit the 10-minute bound (head 9aadb2b, 32/32 pass).
    Fixed: the prune skips the alert when the ack marker exists. Kept as shipped
    (operator 2026-11-17): an ack of the newest outbox file covers older ones,
    and a main-checkout ack covers a lane's file. orca-lab told (outbox
    orca-lab/20261117T142656Z-dwnwdJi1.md, pending its next turn).
    severity: P3
    owner: unassigned
    orca-lab coord@main status 2026-11-12 23:18 UTC (outbox
    20261112T231808Z-EsdAX9Ua.md; operator approved filing 2026-11-16).
    `cepa_send_obox_prune` (orca-send.sh, around line 432) writes an
    `outbox_pruned` alert for every pending or refused file it prunes. It
    does not check `<alert dir>/acked/<worktree>/outbox:<repo>:<name>`,
    so a message the operator already answered alerts a second time.
    Measured here 2026-11-16 (`orca-health.sh orca-ide`): 3 such alerts
    (1794437499-4Ahzi9eB, 1794524641-GYKOl2wK, 1794524641-HjzQroI9), and
    all 3 files had ack markers (`ls .../acked/compound-engineering/ |
    grep -E 'Ki3nkqJ0|1mnKE8pv|hgf4XopN'` printed 3). Fix: when the marker
    exists, prune with no alert. Add a control. orca-lab's Needs You panel
    reads these alerts (L86 item 4), so the duplicates show there too.
L88. **orca-send.sh cannot message a worker on an Orca WSL host, and reports a delivered dispatch: send as failed.**
    status: completed
    CLOSED 2026-11-16 — PR #138 merged `ac48315` (1.56.0), tab38@matrix
    (head b65cf97 = Handoff, 24/24 CI pass). Fixed: optional host target for sends. Not measured on a live host (shard items 1 and 2: the false exit 5 cause, and `on:`).
    Residuals: memory/tasks.d/2026-11-16-fix-matrix-orca-reliability-set.md.
    severity: P2
    owner: unassigned (fits the reliability set with L85)
    orca-lab coord@main handoff 2026-11-16 01:32 UTC (outbox
    20261116T013254Z-ZHPbvYKe.md; evidence orca-lab
    docs/research/2026-11-15-wsl-host-test.md, orca-lab PRs #26-#28;
    operator approved filing 2026-11-16). Orca 1.4.259, experimental WSL
    host. Sender reports, not measured here:
    1. A `term_` handle of a host worker: rc 5 `terminal_not_found`. The
       handle belongs to the host's server, so the send needs `--on
       <server>` and the terminal reads need `--environment <selector>`.
       The script has no field for either.
    2. Target `dispatch:ctx_…` (a done, `--keep-open` host worker): rc 5
       "the reply has no result.message.id" (orca-send.sh line 829), but
       the worker got it as a follow-up dispatch and answered. A raw
       `orchestration send --json --full` printed `result.message.id` with
       the target rewritten to the new follow-up dispatch. Cause not
       found. The false exit 5 also writes a send-failed alert.
    Production repos stay on \\wsl.localhost until this is fixed.
L89. **Orca WSL host support is still unproven: the open residuals of L85 and L88.**
    status: completed
    severity: P2
    owner: unassigned (after #142; waits on orca-lab re-measure, below)
    2026-11-17: measurement request a–e sent to coord:orca-lab; no live
    coord@main there, so it waits in outbox orca-lab/20261117T210051Z-nXBfXT3O.md.
    Re-raised 2026-11-17 by orca-lab coord@main through the operator's
    start prompt for this session: the same two hand-offs as L85's second
    trigger and L88 (outbox 20261116T031458Z-THES7DSP and
    20261116T013254Z-ZHPbvYKe, both drained 2026-11-16). #138 closed both
    items without a live host, so the WSL part is not proven. The work is
    shard items 1, 2, 3, 3b and 5 in
    memory/tasks.d/2026-11-16-fix-matrix-orca-reliability-set.md:
    1. orca-send.sh `dispatch:` send to a host worker: cause of the false
       exit 5 (shard item 1).
    2. orca-send.sh `on:` to a host `term_` handle: not measured live
       (shard item 2).
    3. `orca-lane.sh rm` stays strict while a WSL host is added (operator
       chose "Keep strict", 2026-11-16); lift it only with a measured
       `worktree ps --environment` read matched by path (shard item 3).
    4. `orca-lane.sh create` has no host target (shard item 3b).
    5. orca-rebind.sh: does a WSL host have an `environment list` row
       (shard item 5)?
    Workaround today: remove the WSL host in Orca. The operator did so
    2026-11-16. Every item needs a measurement on a live host first, so
    the next step is an orca-lab measurement, then a cepa worker.
    2026-11-17 MEASURED by orca-lab coord@main on Orca 1.4.262, live WSL
    host (msg_d1cfc739cb31; table in orca-lab
    docs/research/2026-11-15-wsl-host-test.md "cepa L89 measurements", its
    PR #36; sender-reported, not re-run here). Owner now: a cepa worker.
    perm: a new WSL host no longer blocks workers (Orca #43116).
    a (item 2): `on:` send delivers (msg_ id returned) but exit 5 — the
      row is only in the HOST inbox (`orchestration inbox --environment
      <host>`, to_handle = host term_, run_id run_unbound). Fix: re-read
      with `--environment <on value>`.
    b (item 1): `dispatch:` send to a done --keep-open host worker starts
      a follow-up dispatch; reply has no result.message (keys: delivery,
      dispatchId, followUpOf, state "ready", …), so exit 5.
    c (item 3): `worktree ps --json --environment <host>` gives a Linux
      path, hostId "local", environment.id wsl:ubuntu-24.04; agent rows
      have no cwd; local `worktree ps` has no row; omittedHostIds [].
    d (item 5): `environment list --json` has a row: id wsl:ubuntu-24.04,
      runtimeId (new each re-add), orcadDeployment.kind wsl, no
      connectionDependency.
    e (item 3b): `repo list --environment <host>`: connectionId and
      hostId null.
    f NEW: every host worker_done is rejected ("unknown dispatch ctx_… /
      unknown task task_…"): the host Orca does not know the local Run.
    g NEW: orca-health.sh alerts `orca-unreadable:worker-list` for a Run
      holding a host dispatch: those rows have `projection: null`, and
      the parser needs projection.outcome (sys.exit(1)); recurs hourly.
    2026-11-17 later: the operator keeps the WSL host connected from now
    on (orca-lab msg, same day). With it added, `terminal list` and
    `worktree ps` still omit it by default, and rebind returns ok, so
    `orca-lane.sh rm` is the block in every repo. orca-lab offers to
    re-measure fixes live; f goes upstream via orca-lab. Owner:
    tab43@matrix (with L92), dispatched 2026-11-17.
    f cause (orca-lab, v1.4.262 source): home Orca's check-mail
    reconciliation (Orca PR #39256) looks the dispatch up in local
    dispatch_contexts only; an --on worker's is in remote_dispatches.
    Filed upstream as stablyai/orca#43869; no cepa workaround. A coord in
    a terminal on the host, starting workers there without --on, gets a
    clean worker_done.
    PARTLY CLOSED 2026-11-17 — PR #142 (`9de699a`), v1.60.0, tab43@matrix:
    a, b, c, d, g fixed in the four Orca scripts; f documented in §12b rule
    3 (stablyai/orca#43869). tab43 re-measured the reads live; g's rows
    have NO projection key (not `null` as relayed) and a server object.
    The 2026-11-16 shard items 1, 2, 3, 3b, 5 now point at shard
    memory/tasks.d/2026-11-17-fix-matrix-orca-wsl-host-and-retired-run.md
    (items 1-12: live a/b sends, host create/name, host-worker alerts while
    #43869 is open, 6 deferred review findings). Next: orca-lab re-measures
    a, b, c, g on the live host with 1.60.0 (request sent 2026-11-17).
    owner now: unassigned.
    RE-MEASURED 2026-11-17 by orca-lab on 1.60.0, live host (msg_6a0b36ef91b6;
    sender-reported). g OK; c OK for a local lane with the host added.
    Gaps, the next worker's scope:
    a: stored `on:` send exits 1 with "tell term_… to check its inbox", but
       Orca prompted the host worker itself. Fix: exit 0, no operator ask.
    b: followUpOf is bare `ctx_…` naming the LATEST dispatch in the chain,
       so a 2nd send to the same `dispatch:` is a false exit 5. Fix: accept
       any dispatch in the target's follow-up chain.
    c: a host-side lane (created with `--environment`) is refused "no lane
       of this repo has that name"; say host lanes are not supported (e).
    release: `worker-release` of the original dispatch after follow-ups
       says retained/ownership_transferred; release the newest follow-up.
    f also hits follow-up worker_done (#43869).
    Owner: tab44@matrix (dispatched 2026-11-18, operator's choice).
    FIXED 2026-11-18 — PR #143 (`1bd0e2d`), v1.60.1 (tab44, then tab45 split
    the orca-lane controls into 24 shards): a exits 0; b accepts a
    followUpOf in the target's chain (worker-show links, at most 8 hops;
    operator kept 8 and the `on:` exit 0); c names host-side lanes as not
    supported; release-by-newest documented in §12b rule 3. Residuals in
    the 2026-11-17 shard (new section). L89 stays open for the shard's
    live re-measures; host coordinator gaps are L93.
    RE-MEASURED 2026-11-18 by orca-lab on 1.60.1 (msg_201730c8762e,
    sender-reported): a PASS (rc 0, no ask); b PASS twice (second send
    found the chain); release-by-newest closed the terminal. c not
    reachable: the scratch repo is now a host-only project, so rm stops
    earlier; that new advice gap is L93 item 3.
    **CLOSED 2026-11-18** — #142 (1.60.0), #143 (1.60.1), #144 (1.60.2).
    orca-lab re-measured live on the WSL host: a, b, g pass; release by
    newest closes the terminal; host-only repo lane advice passes
    (msg_201730c8762e, msg_b834ec17e82b). f is upstream (orca#43869).
    orca-lab has nothing open with cepa. Residuals stay in the shards
    memory/tasks.d/2026-11-17-fix-matrix-orca-wsl-host-and-retired-run.md
    and memory/tasks.d/2026-11-18-fix-matrix-orca-host-dispatch-timeout.md.
L90. **`/cepa:setup` lane check leaves out farmtender by a hardcoded directory name.**
    status: completed
    severity: P2
    owner: optimization (tab47@optimization, with L91; operator 2026-11-19)
    PR #141 review finding #26 (deferred; operator 2026-11-17 chose to file
    it). `lane_scheme.py` skips farmtender by its directory name. Fix: a
    `cepa.local.md` opt-out key (tab42's pick), or read the lane-stack
    skill's "Which repos need what" table. Review file:
    todos/review-2026-11-17-154632-feat-optimization-setup-lane-stack-check.md.
    **CLOSED 2026-11-19** — PR #145 (`7e454c8`), v1.60.3, tab47@optimization.
    A `- lanes: none` line under `## Conventions` in a repo's own
    cepa.local.md opts it out (honored only while it has no orca.yaml);
    documented in CONFIGURATION.md, cited by lane-stack and setup.md check
    8. No repo name is hardcoded. Hand-off to farmtender's coord@main sent
    2026-11-19. Review: todos/review-2026-11-19-060756-fix-optimization-setup-lane-opt-out.md.
L91. **Lane contract item 7 passes `timeout --foreground` without `-k` or `</dev/null`.**
    status: completed
    severity: P3
    owner: optimization (tab47@optimization, with L90)
    PR #141 review finding #30 (deferred; operator 2026-11-17). Tighten the
    check only if the lane-stack skill makes `-k` a hard rule. Same review
    file as L90.
    **CLOSED 2026-11-19** — PR #145 (`7e454c8`), no check change: item 7's
    rule is `--foreground`; the lane-stack skill now marks `-k` and
    `</dev/null` as advised, not checked.
L92. **`orca-rebind.sh` does not name a Run that Orca 1.4.262 retired.**
    status: completed
    severity: P2
    owner: matrix (tab43@matrix, with L89)
    From orca-lab coord@main (outbox, 2026-11-17; evidence: orca-lab
    docs/upgrades/2026-11-17-1.4.259-to-1.4.262.md, stablyai/orca #43322
    and #43550; sender-reported, not measured here). From 1.4.262 Orca's
    hourly maintenance deletes a Run with no open Task/Dispatch/question,
    no live or unreleased worker terminal, no row in 24 h, and no live
    coordinator pane that bound it. A reboot keeps the pane, so it is safe;
    a coordinator tab closed for more than a day loses its Run. Then
    rebind with that `run:` fails at `run-show` with "an Orca read failed"
    (exit 3). Fix: measure run-show's error for a deleted Run first; then
    rebind says "Run retired; create a new one", and §12b rule 2 covers
    that path (prompts carry the old `Orca Run:` id).
    **CLOSED 2026-11-17** — PR #142 (`9de699a`), v1.60.0. Rebind keys on
    `run_not_found` (measured for a never-existing id; a Run that maintenance
    deleted is not measured, Orca has no delete verb). Residuals: shard
    memory/tasks.d/2026-11-17-fix-matrix-orca-wsl-host-and-retired-run.md
    items 3 and 8.
L93. **A coordinator on the WSL host: `dispatch:` sends time out, and the host cannot reach Windows Orca.**
    status: completed
    severity: P2
    owner: matrix (tab46@matrix, items 1-3; item 3 added 2026-11-18 by the operator)
    From orca-lab coord@main (msg_9dce386e6069, 2026-11-18; sender-reported).
    The operator plans to move every repo to WSL-host projects only. A
    coord@main on the host (Orca 1.4.262, cepa 1.60.0) ran health, lane
    create/rm, worker-start, `term_` send + nudge and release: all ok, and
    worker_done was accepted (no #43869 on one server).
    1. `dispatch:` send to a done --keep-open worker on the host: rc 5,
       "the send exited 124 and printed nothing", twice; both were
       delivered (each started a follow-up, worker replied). Fix: a longer
       timeout for `dispatch:` targets, or on 124 re-read `worker-list`
       for a new dispatch whose follow-up chain starts at the target.
    2. The host's `environment list` is empty, so host → Windows Orca
       sends fail (terminal_not_found). Windows → host works. One line in
       §12b: a mixed setup needs the Windows side to poll or the operator
       to relay; it ends when every repo is on the host.
    3. (msg_201730c8762e) For a host-only repo (no Windows project), a
       Windows-side `orca-lane.sh` says "Orca has no repo at <path>" and
       advises `orca repo add`, which re-creates the double registration
       the operator removed. Fix: when the local `repo list` has no row
       but `repo list --environment <host>` has the path, say it is a
       WSL-host project and lane commands run from a session on that host.
    **CLOSED 2026-11-18** — PR #144 (`b7ae23d`), v1.60.2, tab46@matrix.
    1: a plain `dispatch:` send has a 60 s bound; on a failed call an
    owner-snapshot re-read (terminal owner before/after; new owner's
    followUpOf is the old owner, chained to the target) exits 0 only on
    proof, else exit 5 "do not resend". 2: §12b documents the one-way
    host→Windows route. 3: orca-lane.sh names a WSL-host-only repo and
    never advises `orca repo add` for it. Residuals: shard
    memory/tasks.d/2026-11-18-fix-matrix-orca-host-dispatch-timeout.md
    (orca-lab live re-measure asked 2026-11-18; 2 deferred review
    findings).
    RE-MEASURED 2026-11-18 by orca-lab on 1.60.2 (msg_b834ec17e82b): two
    host `dispatch:` sends rc 0 in 2.3 s and 2.5 s by the direct path;
    the 124 re-read path did not run live (the slow sends did not recur;
    they followed a lane create). Windows rm of a host-only lane gives
    the WSL-host message, no `orca repo add`: PASS.
L94. **`orca-health.sh` worker-cap alert fires every hour on a Run with more than 100 dispatch rows.**
    status: completed
    severity: P2
    owner: matrix (tab48@matrix; operator 2026-11-19)
    From orca-lab coord@main (msg_d8ae581e7f1c, 2026-11-19; sender-reported;
    the operator sees it often and asked to stop it). Orca 1.4.262, Run
    run_9239ee3a4180: `worker-list --run … --json --full` returns 100 rows
    (0 in_progress) and page {limit 100, total 113, hasMore true,
    nextCursor}. orca-health.sh (~line 437) writes `capped` on hasMore, so
    it raises `orca-unreadable:worker-cap:<UTC hour>`; each ack silences
    one hour. Only finished workers fill the pages. Fix: follow
    `nextCursor` (`--cursor`) until hasMore is false and cap only on >20
    in_progress rows, or read only rows that can be live
    (`--terminal-state active|release_pending|release_unknown`). Failed
    rows on later pages are not read today either: keep L60 complete.
    Reply to coord:orca-lab when it ships; it re-measures on that Run.
    **CLOSED 2026-11-19** — PR #146 (`1314148`), v1.60.4 (re-bumped by
    coord@main after #145 took 1.60.3). tab48: health reads every
    worker-list page (--cursor, --limit 100, at most 10 pages) and raises
    worker-cap only on >20 in_progress; a failed row on any page still
    alerts (L60). Failed rows sit at terminalState retained, so a
    --terminal-state filter would lose them (measured). tab49 split the
    nudge controls into 32 shards (3m00s-5m10s of 10). Residuals: shard
    memory/tasks.d/2026-11-19-fix-matrix-health-worker-cap-pages.md (a Run
    past 1000 rows raises worker-pages hourly; 2 P3 test gaps). orca-lab
    told 2026-11-19. Note: each shard is now mostly fixed baseline (~2 min).
    Re-measure NOT DONE (orca-lab msg_d423aff712df, 2026-11-21,
    sender-reported): run_9239ee3a4180 was a Windows Run, and the WSL host
    cannot read it. On host Run run_7f3bdcea1a3b (0 workers), 1.60.4 printed
    no worker-cap alert, which proves nothing above 100 rows. orca-lab
    re-checks when one of its host Runs passes 100 worker rows, and reports
    only if it alerts.

L95. **Handoff before compact: a two-strike PreCompact plugin hook.**
    status: completed
    Closed 2026-11-24: cancelled by the operator in coord@main's own
    conversation (orca-lab's cancel, outbox 20261123T185105Z-5y6D7LLN, was
    relayed data; the operator confirmed it). Not built: no PreCompact hook.
    severity: P2
    owner: unassigned
    From orca-lab coord@main (msg_b56ad51ef3e5, 2026-11-21; orca-lab L21;
    sender-reported; the operator has not chosen it in this session). Research: orca-lab
    `docs/research/2026-11-19-handoff-before-compact.md` (read with
    `gh api repos/evanemerson/orca-lab/contents/docs/research/2026-11-19-handoff-before-compact.md`).
    Proposed design: first `auto` compact in a session is blocked and a
    per-session flag file is written; a PostToolUse/UserPromptSubmit hook
    sees the flag and adds context telling the session to finish its step,
    make state durable, and end with `Needed from you: run /cepa:handoff`.
    Second `auto` compact is allowed, with handoff-shaped summary
    instructions (role and name, branch, PR, Run and dispatch ids, open
    items, next step). Risk: between strikes the context can hit the hard
    limit and the request fails instead of compacting. Constraints (sender
    measured): no PreCompact hook exists in `~/.claude/settings.json` or the
    Orca profile settings; the hook must sit beside Orca's own hook entries,
    never replace them; PreCompact cannot start `/cepa:handoff` itself
    (disable-model-invocation).

L96. **Leftover `agent-*` subagent worktrees and `worktree-agent-*` branches after cepa runs.**
    status: completed
    severity: P2
    owner: formulation (tab51@formulation)
    Closed 2026-11-28: PR #147 merged b9baa09 (1.60.5; loaded, freshness
    rc=0). Proven leak: an isolated agent that only moves HEAD has its
    worktree removed by the harness but keeps `worktree-agent-<id>`; §11b
    now deletes that branch under snapshot/holder/tip/reflog guards. Not
    proven (tab51 shard U1–U3,
    memory/tasks.d/2026-11-27-fix-formulation-agent-worktree-leftovers.md):
    why dpc-pro's 20 folders were kept — dpc-pro's coord@main can read that
    run's KEPT/UNCLAIMED lines. Review findings #14–#18 deferred there.
    From orca-lab coord@main (msg_b56ad51ef3e5, 2026-11-21; orca-lab L23;
    sender-reported). dpc-pro had 20 `.claude/worktrees/agent-*` folders
    (made 2026-11-05 and 2026-11-11 under cepa runs) and 59
    `worktree-agent-*` branches; the operator deleted the folders
    2026-11-20 and dpc-pro's coord@main deleted the branches (all tips on
    origin). Ask: find which dispatch path leaves Agent-tool worktrees
    behind (an isolated dispatch that ends changed, a reader dispatched
    with isolation, or a command whose §11b cleanup block does not run)
    and close it. Not yet checked here: whether §11b's KEPT guards (e.g.
    "has status lines", "existed before") explain them, and whether other
    repos hold the same leftovers (a read-only check per repo goes to that
    repo's coord@main).

L97. **`orca-send.sh` reply proof fails on a reply deeper than one level: Orca threads on the root.**
    status: completed
    severity: P2
    owner: optimization (tab50@optimization, with L98 and L103 C1–C2)
    Closed 2026-11-28: PR #149 merged a9d400d (1.61.0; loaded, freshness
    rc=0), with L97, L98 and L103 C1-C2. Residuals:
    memory/tasks.d/2026-11-27-fix-optimization-send-bot-addressing.md.
    From orca-lab coord@main (msg_304b19dbda9c, 2026-11-23; sender-reported,
    Orca 1.4.264, cepa 1.60.4). Alert 1795389024-4JM95YWl (send_unproven,
    reply to msg_a3c163427775, 23:10 UTC 2026-11-22): the reply
    msg_8c3c1d725bce WAS stored, with thread_id msg_2d7d0932caa4 (the
    thread root), because msg_a3c163427775 was itself a reply. Checked
    here: `orca-send.sh:1131` and `:1201` compare `thread_id` to the
    target. So every reply to a reply exits 5 and writes an alert although
    it stored. Fix options (sender's): accept thread_id equal to the target
    OR to the target's own thread_id (read the target row first), or match
    a reply-to/parent field if Orca returns one. The sender of that reply
    was an `orca_session_id:` address, so the alert's sender read "unknown"
    (see L98).

L98. **`orca-send.sh` cannot reply to, or send to, an `orca_session_id:` address (Chat and bot sessions).**
    status: completed
    severity: P2
    owner: optimization (tab50@optimization)
    Closed 2026-11-28: PR #149 merged a9d400d (1.61.0; loaded, freshness
    rc=0), with L97, L98 and L103 C1-C2. Residuals:
    memory/tasks.d/2026-11-27-fix-optimization-send-bot-addressing.md.
    From orca-lab coord@main (msg_0aba81bb605b, 2026-11-23; sender-reported).
    evan-skills (term_df1c30ed) replying to an ai-lab Chat session that
    sends as `orca_session_id:34fefe5b-…` failed "the reply names no valid
    recipient" (alert 1795407661-YzWoMsSw, target msg_4e91e2044470); the
    block was pasted by hand. Checked here: `orca-send.sh:1141` holds that
    refusal. Matters for an Orca bot as coord@main: bot and Chat sessions
    are addressed by session id, so no cepa mail can reach one. orca-lab
    will measure a bot pilot (Windows app 1.4.269 has `bot` commands; the
    WSL host is still 1.4.264) and send results; wait for them before
    designing the send side.

L99. **`orca-rebind.sh` reads a Run with no holder (`coordinator_handle: null`) as an unknown shape.**
    status: completed
    severity: P1
    owner: matrix (tab49@matrix)
    Closed 2026-11-28: PR #148 merged 6a667f6 (1.60.6 after coord re-bump;
    loaded, freshness rc=0). A null holder now reads as "holder unknown":
    no confirm: → ask, change nothing; run: + confirm: → run-use with the
    same re-read and generation +1 proof. Residuals (orca-health.sh has the
    same null gap → C4; C2 resolver check; no liveness proof for a confirmed
    null takeover; removedWork meaning unmeasured):
    memory/tasks.d/2026-11-27-rebind-null-holder.md.
    From dpc-pro coord@main (outbox 20261123T184816Z-ZzkhPnO8, 2026-11-23;
    sender-reported) and measured here 2026-11-24 on Orca 1.4.272:
    `orchestration run-show --id run_2010992e1390 --json --full` returned
    `result.run.coordinator_handle: null`, `consumer_generation: 2`, and a new
    `result.removedWork` key. `orca-rebind.sh` with `run:` and `confirm:`
    printed "ORCA rebind failed: run-show returned a shape this reader does
    not know". Sender's cause: `cepa_rb_read_run` requires the handle to match
    `term_[0-9a-f-]{36}`, so null exits 1 (not checked here). A Run with no
    holder is the simplest re-bind case. Workaround used by dpc-pro and here:
    `run-create` a new Run (this repo: run_eea6896207ea).
    Raised to P1 on 2026-11-27 (operator's choice): a third repo hit it.
    artist360-docs' run_e22ec5eef1f5 (outbox 20261124T135518Z-ODlMZKs6, via
    orca-lab L26; sender-reported): run-show ok, coordinator_handle null,
    consumer_generation 2, legacy 0; with run: and confirm: the same
    "unknown shape" failure. Sender context: after the 2026-11-23 WSL server
    restart (1.4.264 -> 1.4.272) old Runs survive with dead or null holders,
    so this case is now common. Expected: null holder = free Run; with
    confirm:, take it with run-use and prove consumer_generation + 1.
    REFRAMED 2026-11-27 by orca-lab (outbox 20261127T143049Z-XWjIEHec and
    20261127T234154Z-sgFeoj80 item C3; sender-measured on Orca 1.4.272): a
    chat or bot that runs `run-create` owns a Run whose run-show shows
    `coordinator_handle: null`. So null does NOT mean free, and the
    "Expected" line above is wrong as written. Required: null = holder
    unknown; take it only with the operator's `confirm:` line, and never
    take it on run-current's word alone. Part of L103 (C3).
    owner: matrix (tab49@matrix, 2026-11-28).

L100. ~~**A repo-less alert file (`repo=unknown`) shows in every coordinator, and each must ack it.**~~
    status: completed
    severity: P3
    owner: optimization (tab54@optimization, with L103 C4)
    From orca-lab coord@main (outbox 20261123T221226Z-V1IMzqej, 2026-11-23;
    sender-reported). Seen 2026-11-21/22: send-failed:1795220283-wtiMVv6g,
    1795220286-tsqnxFHs and 1795389024-4JM95YWl appeared in several
    coordinators' health checks; the operator was asked about the same alerts
    in several tabs. Sender's options: fill repo/worktree from the dispatch or
    target when the writer knows them; let one ack of a repo-less alert count
    for all; or show it only to the coordinator whose Run or terminal it
    names. Related: L98 (`orca_session_id:` senders give "unknown").
    DONE 2026-11-28: PR #153 merged `82e7b1c` (1.63.0). A repo-less alert
    shows to the session it names, and one ack clears it everywhere. The
    one-hour wait before other tabs see it is kept (coord@main); the
    alternatives are item 13 of
    `memory/tasks.d/2026-11-27-feat-optimization-bot-coordinator-mode.md`.
    Wait removed by L119 (1.63.8).

L101. ~~**A merge approval relayed by Orca message does not pass the worker's auto-mode classifier.**~~
    status: completed
    severity: P3
    owner: unassigned
    Note only, no fix asked. From orca-lab coord@main (same outbox file as
    L100; sender-reported): on 2026-11-23 an evan-skills worker could not
    merge its PR #3, because the approval came as an Orca message relayed from
    another session, not typed in that tab. The worker stopped and asked. This
    matters for a bot coord@main (L98): an approval given in a bot's chat may
    not count in a worker's terminal. Wait for orca-lab's bot pilot results.
    CLOSED 2026-11-28, not needed for bots: orca-lab (msg_702eb5116aae,
    sender-measured, pilot M8, orca-lab PR #67, 2026-11-27): Evan pressed
    "Merge it" on an item card and the bot ran the 3 checks and the merge
    under auto mode with no prompt. No worker needs a relayed approval;
    workers still never merge.

L102. **A coord@main in an Orca structured session (no `ORCA_TERMINAL_HANDLE`) cannot re-bind, receive `coord:` mail, or know to drain its outbox.**
    status: pending
    severity: P2
    owner: unassigned
    Two reports, both sender-reported, not measured here:
    (a) artist360-docs via orca-lab (outbox 20261124T135518Z-ODlMZKs6): a
    coordinator prompt with an `Orca Run:` line started in an Orca structured
    chat (ORCA_STRUCTURED_SESSION and ORCA_CHAT_SCRATCH_DIR set,
    ORCA_TERMINAL_HANDLE empty) failed at the re-bind: "ORCA rebind refused:
    ORCA_TERMINAL_HANDLE is not a term_ handle". It worked after a restart in
    a terminal tab. Their question: should a coordinator refuse, or warn on
    its first line, when it starts with no terminal handle?
    (b) artist360 coord@main (Claude cross-session message, 2026-11-27):
    `coord:<repo>` never resolves to a structured-session coord@main.
    orca-send.sh's resolver needs a live `term_` handle in `terminal list`,
    and `run-use` leaves the Run's `coordinator_handle` null for that session.
    So every `coord:artist360` send since 2026-11-24 sat pending in
    ~/.local/state/cepa/outbox/artist360/ (3 files), and nothing told the
    structured coordinator to run rule 8's outbox drain each turn. Their asks:
    resolve `coord:<repo>` to a structured coordinator (for example by
    ORCA_AGENT_SESSION_ID or the Run's agent session, or fall back to Claude
    cross-session messaging), and/or make that coordinator's turn start show
    pending outbox files. Related: L98 (`orca_session_id:` addresses), L99.
    2026-11-28: (a) DONE in PR #153 `82e7b1c` (1.63.0): a chat is no longer
    refused by the re-bind and never calls run-use. (b) DONE for a repo
    bot: coord:<repo> resolves to bot:<repo>-bot (#149), and a bot drains
    its repo's outbox (#153). Still open: a plain chat coord@main that is
    not a repo bot has no coord:<repo> address. owner: unassigned; waits
    for orca-lab's chat probes (items 4-7 of the #153 shard).
    2026-11-28: probes 5-7 measured by orca-lab (msg_702eb5116aae): run-use
    from a chat moves run-current but sets no coordinator_handle (so the
    coord:<repo> resolver still has nothing to find); inbox from a chat is
    the whole store; run-current is per chat. Probe 4 measured too
    (msg_fd2c13181236; see L114). orca-lab's part is done. Still open and
    unassigned: the plain-chat coord@main's coord:<repo> address.

L103. ~~**Bot and chat coordinator mode (orca-lab L27 + L29 R2: C1–C6).**~~
    status: completed
    severity: P1
    owner: split — C1+C2 DONE (#149); C3 DONE (#148, = L99); C4+C6
      optimization (tab54@optimization, with L100, L102, and tab49's
      orca-health.sh null-holder residual).
    From orca-lab coord@main (outbox 20261127T143049Z-XWjIEHec and
    20261127T234154Z-sgFeoj80, 2026-11-27; sender-measured on Orca 1.4.272
    and 1.4.280; evidence in evanemerson/orca-lab
    docs/research/2026-11-27-chat-coordinator-probes.md,
    docs/research/2026-11-23-bot-coordinator-pilot.md and
    docs/plans/2026-11-27-fleet-bots-design.md). Goal (handoff Goals: "an
    Orca bot as coord@main"): each repo's coord@main can live in an Orca bot
    `<repo>-bot` (or a Chat UI session) with the same authority. Measured
    facts (sender's): a chat has no ORCA_TERMINAL_HANDLE; its identity is
    ORCA_AGENT_SESSION_ID with ORCA_STRUCTURED_SESSION=1; run-create from a
    chat binds a Run with coordinator_handle null; its mail has from_handle
    `orca_session_id:<id>`; a reply to it is stored to the chat's Run; Orca
    wakes an idle chat when mail reaches its Run (no nudge needed); a bot
    should answer with `orchestration reply --id <msg>`.
    C1 orca-send.sh accepts a `bot:<name>` target and a sender with no
    terminal handle. C2 `coord:<repo>` resolves to `bot:<repo>-bot` when
    `bot list` has it, else the terminal coord@main. C3 null-holder Run is
    not free (L99). C4 §12b "bot mode": orca-health.sh from a bot (cwd
    ~/.orca/bots/<name>, not a git checkout) shows every repo's alerts, alerts
    orca-unreadable:run-current with no Run argument, and turns off the
    own-question check; orca-outbox.sh refuses outside a git checkout; rule 6
    (no tab title) and rule 7 (asks as `bot item set --status needs-you`
    cards) need a bot form. C5 worker rules unchanged (worker_done reaches
    the starting bot's Run, measured). C6 outbox drain keeps running for
    repos with a terminal coord@main during the transition.
    orca-lab re-measures after each cepa release (C1 send to
    bot:orca-lab-bot stores; C2 coord:orca-lab resolves to the bot; C3
    rebind refuses a null Run it does not own; C4 health and outbox from a
    bot).
    2026-11-28 orca-lab re-measure (msg_e1b7d7860b11, orca-lab PR #83,
    sender-measured, Orca 1.4.280, cepa 1.61.0): C3 PASS both ways (no
    confirm: -> ask, Run unchanged; run: + confirm: -> done, generation
    3 -> 4). New facts, forwarded to tab54 (msg_b5bbc6c0603b): run-create
    from a structured session records a `structworker_` holder, not null;
    null appears when a Run's terminal is closed; a structworker_ holder
    still reads as an unknown shape in orca-rebind.sh — C4/L102 must cover
    it.
    tab54 done 2026-11-28 (msg_0ba522f7bc7b): PR #153, head 66d794c =
    Handoff. C4 target corrected: health from a bot shows only the named
    repo (repo: argument or ~/.orca/bots/<repo>-bot home), else one
    orca-unreadable:repo alert; never every repo's alerts. structworker_
    shape measured by tab54 as structworker_[0-9a-f-]{36} (a bot's worker
    terminal handle); the "run-create gives structworker_" fact did not
    reproduce there (bot Run run_cf8f7c0d2b33 reads null), and it is read
    as a null holder either way. L100 one-hour wait kept as shipped
    (coord@main; shard item 13 stays the alternative). coord re-bumped to
    1.63.0 (d11ae7e) after #151 took 1.62.0; pending CI.
    C4+C6 DONE 2026-11-28: PR #153 merged `82e7b1c` (1.63.0), CI 70/70
    green, optimization lane parked, branch deleted, tab54's terminal
    gone from terminal list, loaded plugin 1.63.0 (freshness rc=0). Every
    part C1-C6 is now merged. L103 stays open for orca-lab's C4 re-measure
    (bot health and outbox; probe list items 1-3 of the #153 shard).
    CLOSED 2026-11-28 on orca-lab's re-measure of 1.63.2 (msg_f934602b75f4,
    sender-measured from orca-lab-bot's Home chat, Orca 1.4.280): C4 health
    from a bot home PASS (scoped to orca-lab + repo-less, no
    orca-unreadable:run-current); outbox PASS (was exit 4); re-bind from the
    chat with run: run_cf8f7c0d2b33 PASS, no run-use. Not measured, kept in
    the #153 shard: probes 4-7 (restart, run-use from a chat, chat inbox,
    run-current of another chat). Sender's clarification: the structworker_
    holder was a Run made inside a structured worker session; a Run made
    from a chat reads null. Self-send refusal filed as L107.

L104. ~~**`orca-send.sh` false-fails a stored `bot:` send: Orca addresses it to the bot's Run, not an `orca_session_id:`.**~~
    status: completed
    severity: P1
    owner: matrix (tab55@matrix)
    DECIDED 2026-11-28 (coord@main, tab55's question msg_48f32c0ce9ff):
    option A — a bot: send counts with to_handle run:<id> only when the
    re-read finds our msg id stored for that run:, its payload carries
    Orca's botRequest, run-show <id> is ok with coordinator_handle null,
    and `bot chats` lists an open Home chat; the header states run<->bot is
    Orca's routing, not independently proven. No Orca field ties a run to a
    bot (tab55 measured bot list, bot chats, run-show, bot.json).
    Live confirmation 2026-11-28 06:01Z: a status to bot:orca-lab-bot
    stored as msg_37bdf3448873, to_handle run:run_cf8f7c0d2b33,
    delivered_at set, payload has botRequest — option A's fields; 1.61.0
    still printed the false "not proven stored" (alert 1795845717-pJ1MDygM).
    Also measured: a terminal's `orchestration reply` to a message a BOT sent
    (msg_ceda090dbc42) is refused by Orca with `bot_reply_not_yours`; a
    terminal answers a bot with a plain send to bot:<name>. orca-send.sh's
    reply type should say so instead of a generic refusal (tab55: in scope
    if cheap, else a residual).
    Measured here 2026-11-28 on Orca 1.4.280, cepa 1.61.0 (#149): coord@main
    sent a status to `coord:orca-lab`; orca-send.sh printed "Orca send
    resolved: coord:orca-lab is bot:orca-lab-bot", then "Orca send failed:
    not proven stored — the reply names no valid recipient", kept outbox
    copy orca-lab/20261128T043420Z-nNqTGeyx.md as pending, and wrote alert
    1795840460-hEHPRYn7. But Orca stored it: `orchestration inbox --limit 30
    --full --json` row msg_ede2e13a5255, type status, to_handle
    `run:run_cf8f7c0d2b33`, run_id run_cf8f7c0d2b33, thread_id null,
    delivered_at 04:34:20Z, read 1; and `bot chats --bot orca-lab-bot
    --json` shows the Home chat (id 2fe95de0-…, home true, closed false)
    with lastAsked = that message. So the read-back's bot: leg (it requires
    to_handle `orca_session_id:`) is wrong for a send TO a bot; #149's own
    stated gap ("a bot send's own to_handle, not measured"). `bot list`
    gives no run id (fields: id, name, agent, paused, linked, specialty,
    chats). Fix: accept to_handle `run:<id>` for a bot: target when the
    run is provably the bot's (find what proves it — e.g. the bot Home
    chat's lastAsked, or a bot/run field), and keep every other proof.
    Side effect: the pending outbox copy will be shown again to orca-lab as
    a duplicate of msg_ede2e13a5255 (orca-lab told).
    DONE 2026-11-28: PR #155 merged `2138f9e` (1.63.1). tab55 done
    (msg_70f3e1d7a580), head d079609 = Handoff; coord@main merged origin/main
    in the lane (manifest conflict only) and re-bumped to 1.63.1 (b17507d),
    CI 70/70 green. Option A shipped, plus a bot_reply_not_yours hint. The
    squash subject lost its "(#155)" (coord@main error: a title read ran the
    merge); main's history is not rewritten, so the PR link is only on
    GitHub's PR page. matrix parked, branch deleted, tab55's terminal gone
    from terminal list, loaded plugin 1.63.1 (freshness rc=0). Residuals:
    `memory/tasks.d/2026-11-28-fix-matrix-bot-send-proof.md` (items 12-16).
    Item 1 of `2026-11-27-fix-optimization-send-bot-addressing.md` is
    answered: a bot send's to_handle is run:<id> (flipped there).
    Live on 1.63.2 2026-11-28: coord@main's release note to bot:orca-lab-bot
    printed "Orca send stored: msg_c23ce4f68ac3 for run:run_cf8f7c0d2b33",
    exit 0 (1.61.0 false-failed the same send). orca-lab asked to re-measure
    C4, L104 and L105.
    orca-lab re-measure (msg_f934602b75f4): L104 PASS to bot:fleet, stored
    for the bot's chat (orca_session_id:), exit 0 — both stored forms now
    count. L105 not measured (orca-lab has no term_ worker).


L105. ~~**`orca-send.sh` reports a send re-routed to the target worker's own Dispatch as undelivered.**~~
    status: completed
    severity: P2
    owner: formulation (tab57@formulation; re-route branch only, beside tab55)
    From orca-lab (msg_ceda090dbc42, 2026-11-28, sent by orca-lab-bot from a
    bot chat with orca-send.sh — which itself re-measures 1.61.0 C1/C2 bot ->
    terminal coord@main as working; orca-lab L30; evidence orca-lab
    docs/research/2026-11-28-worker-mail-not-seen.md; sender-measured on
    Orca 1.4.280, not measured here). A `term_` send to a worker-start
    worker was stored for `dispatch:<ctx>` (that worker's Dispatch); the
    re-route branch (orca-send.sh ~1675-1683 in 1.61.0) counts only a
    `run:` re-route as delivered, so it printed "Orca nudge skipped … not the
    target", exit 1, and asked the operator to tell the worker to check its
    inbox — 2.7 min after Orca had prompted the worker (~1 s) and it had read
    the mail (59 s). Sender's requested change: D1 a stored `dispatch:<ctx>`
    whose Dispatch terminal equals the term_ target prints "Orca nudge not
    needed …", exit 0; D2 prove it with one bounded `orchestration
    worker-show --dispatch <ctx> --json` (`result.terminal == target`); any
    other answer keeps today's skip + exit 1; D3 header/comment name the
    dispatch: re-route beside run:; D4 tests for own Dispatch, another
    terminal's Dispatch, and worker-show failing. orca-lab re-measures on
    the next release.
    DONE 2026-11-28: PR #154 merged `8739986` (1.63.2). tab57 done
    (msg_4afabac741c5), head e8f1034 = Handoff. coord@main merged origin/main
    in the lane: manifests plus the EXACT kill sets of send-send-short and
    send-inbox-short in check-orca-nudge-controls.sh conflicted; resolved as
    the union of both sides minus the case #155 renamed, controls 541/541
    on the merged tree, CI 70/70 green on dcb1e68. Measured by tab57: Orca's
    worker-show result.terminal is an object, so D2 reads terminal.handle.
    formulation parked, branch deleted, tab57's terminal gone from terminal
    list, loaded plugin 1.63.2 (freshness rc=0). Residuals:
    `memory/tasks.d/2026-11-28-fix-formulation-dispatch-reroute-delivered.md`;
    its P2 is filed as L106.

L106. ~~**A re-route, chat or downgraded nudge skip in `orca-send.sh` writes no `nudge_skipped` alert.**~~
    status: completed
    severity: P2
    owner: optimization (tab60@optimization, with L107)
    From tab57's review of #154 (finding 1; older than #154). The header says
    every nudge skip but one on the target's own row writes an alert, but
    the `stored for another handle` skip, the chat skip and the downgraded
    skip write none, so a session that drops its ending line leaves mail
    unread with no orca-health.sh trace. Fix: add the alert and its reason in
    orca-health.sh's REASONS together, or change the header to name these
    skips as alert-free. Source:
    `memory/tasks.d/2026-11-28-fix-formulation-dispatch-reroute-delivered.md`
    (the P2 line).
    DONE 2026-11-28: PR #158 merged `8133832` (1.63.4). tab60 done
    (msg_f97801c0aeda), head e6a0037 = Handoff; update-branch to 4fd283c, CI
    70/70 green. optimization parked, branch deleted, tab60's terminal gone
    from terminal list, loaded plugin 1.63.4 (freshness rc=0). Residuals:
    `memory/tasks.d/2026-11-28-fix-optimization-skip-alerts-self-send.md`
    Choice: write the alert for all three skips. (4 deferred review P3s, open).

L107. ~~**`orca-send.sh` to the sender's own bot reads as a failed store and asks to paste.**~~
    status: completed
    severity: P3
    owner: optimization (tab60@optimization, with L106)
    From orca-lab re-measure of 1.63.2 (msg_f934602b75f4, sender-measured,
    Orca 1.4.280): a send to bot:orca-lab-bot from orca-lab-bot's own Home
    chat is refused by Orca (runtime_error "You are already in that chat;
    nothing was sent…"); orca-send.sh prints "Orca send failed: no message
    stored … (runtime_error)", exit 5, with a paste ask. Sender's ask:
    detect a self-target (the sender's ORCA_AGENT_SESSION_ID is an open chat
    of the target bot) and refuse early with a plain message.
    DONE 2026-11-28: PR #158 merged `8133832` (1.63.4). tab60 done
    (msg_f97801c0aeda), head e6a0037 = Handoff; update-branch to 4fd283c, CI
    70/70 green. optimization parked, branch deleted, tab60's terminal gone
    from terminal list, loaded plugin 1.63.4 (freshness rc=0). Residuals:
    `memory/tasks.d/2026-11-28-fix-optimization-skip-alerts-self-send.md`
    Refuses before the send with exit 4, only from the bot's Home chat.
    LIVE 2026-11-28: orca-lab re-measured 1.63.4 from its Home chat
    (msg_e2741d6c36a3): refused, exit 4, no paste ask, no alert file. (4 deferred review P3s, open).

L108. ~~**The weekly mutation sweep fails on its shard time budget (issue #137).**~~
    status: completed
    severity: P1
    owner: formulation (tab61@formulation)
    Found 2026-11-28 by coord@main's P2 triage (`gh issue list`). Scheduled
    runs 43900385679 (2026-11-16) and 45235490370 (2026-11-23) on main both
    failed; 2026-11-09 and earlier passed. Both runs classified 98 of 98
    mutants, so no mutant escaped: the red is BUDGET only. 2026-11-23: shard
    2/8 5216s and 8/8 4917s, against 4320s (60% of SHARD_STEP_MINUTES=120).
    Probe: `gh issue view 137 --json comments --jq '.comments[-1].body' |
    grep 'finished'`. The workflow header says growth lands on SHARD_COUNT
    (with its literal matrix list). Fix there, prove it with one
    workflow_dispatch sweep on the branch, then close #137.
    DONE 2026-11-28: PR #159 merged `c0be2e4`. tab61 done (msg_464f3bc0b60e),
    head 772be6b = Handoff; commits after the proof run were comment-only
    (checked: `git diff c76b44f 772be6b`). Updated twice (the second for
    #160's code drift), CI 70/70 green on c0049e8. SHARD_COUNT 8 -> 16;
    proof run 46189189358: 98 of 98 classified, worst shard 2541s (59% of
    4320s). Issue #137 closed. formulation parked, branch deleted, tab61's
    terminal gone. Residuals:
    `memory/tasks.d/2026-11-28-fix-formulation-sweep-shard-budget.md` (3 P3s).
    First scheduled run on 16 shards: Monday 2026-11-30.

L109. ~~**The runtime detector's escalation clock never resets (model-pins.yml).**~~
    status: completed
    severity: P2
    owner: matrix (tab62@matrix)
    From `memory/tasks.d/2026-08-06-feat-runner-runtime-detector.md` (PR #44
    adversarial review). Re-measured 2026-11-28 on 9da643b: the clean path
    (`no runtime deprecation warnings`, ~line 417) exits 0 with no issue
    check, and nothing closes the tracking issue (`grep -rn 'issue close'
    .github/ scripts/` = 0). So the next runtime cycle finds the old open
    issue, reads its age as hundreds of days, and `exit 1` (~line 444) fires
    on the first detection, above the event guard, so it reddens PRs too.
    No such issue is open today (`gh issue list --state all`).
    DONE 2026-11-28: PR #160 merged `a75a941`. tab62 done (msg_0154fe218b90),
    head 3653170 = Handoff; update-branch to e257e37, CI 70/70 green; main
    drift after it was memory-only (fa11053), no second update. A clean pass
    on a push to main closes the tracking issue only when every workflow that
    last hit was read again; QUALIFIED, UNVERIFIED and non-push never close;
    the escalation goes red only on a push to main (a warning on a PR). New
    test: scripts/check-runtime-deprecation.sh (29 cases, 14 mutants). Not yet
    run live: the issue-writing path has never run on GitHub. matrix parked,
    branch deleted, tab62's terminal gone. Residuals:
    `memory/tasks.d/2026-11-28-fix-matrix-runtime-issue-reset.md` (3 P3s).

L110. ~~**The REBIND leg has no case with a hanging Orca call.**~~
    status: completed
    severity: P2
    owner: optimization (tab63@optimization)
    From `memory/tasks.d/2026-11-01-fix-roles-rename-rebind-hardening.md`
    (finding 21). Re-measured 2026-11-28: orca-rebind.sh:358 runs
    `timeout -k 2 15`, and no REBIND case in check-orca-nudge.sh hangs, so the
    bound and the 225 s total are not pinned. Copy the TITLE leg's hang
    pattern.
    DONE 2026-11-28: PR #161 merged `3afce0d` (1.63.5). tab63 done
    (msg_748b8454cf49), head 57956f9 = Handoff; updated twice (the second
    for #159's code drift), CI 70/70 green on f9b50b5. Found: the stated
    worst case was wrong. The longest re-bind path is 16 reads + run-use =
    561 s, not ~394 s, and rule 2's 8 minutes was too short; header and
    autonomy §12b rule 2 now say 10 minutes, and a REBIND case checks the
    sum. 7 new mutants, each killed only by the L110 cases. optimization
    parked, branch deleted, tab63's terminal gone, loaded plugin 1.63.5
    (freshness rc=0). Residuals:
    `memory/tasks.d/2026-11-28-test-optimization-rebind-hang-case.md`
    (P3: 10 minutes is the Bash tool maximum, under a minute of headroom).

L111. ~~**check-model-pins.sh leg 4's zero-coverage floor is met by its own source.**~~
    status: completed
    severity: P2
    owner: formulation (tab67@formulation)
    From `memory/tasks.d/2026-08-03-fix-hang-path-executable-guard.md:139`.
    Re-measured 2026-11-28: CITE_ROOTS (line 484) still holds `scripts`, where
    the checker's own comments carry section tokens, so the `checked -eq 0`
    floor (line 763) can fire only if the file is gone.
    DONE 2026-11-29: PR #166 merged `65ff818`. tab67 done (msg_e8f45940476d),
    head 58db5d7 = Handoff; updated twice (the second for #164's code), CI
    16/16 green on 2aeb081. Measured: the checker's own file alone gave 27
    pairs, 0 MISS; review then found the sibling files in scripts/ met it
    too (57 pairs), so the floor now skips the whole scripts/ root
    (CITE_FLOOR_SKIP); citations there are still resolved. New control 29b
    expects exactly 1 MISS; sweep registry updated (scripts/mutants/
    registry.sh; first scheduled 16-shard sweep 2026-11-30 exercises it).
    formulation parked, branch deleted, tab67's terminal gone. Residuals:
    `memory/tasks.d/2026-11-29-fix-formulation-pins-floor-own-source.md`.

L112. ~~**check-dispatch-isolation.sh: a `--points-at` mutant on the gone path survives.**~~
    status: completed
    severity: P2
    owner: optimization (tab68@optimization)
    From `memory/tasks.d/2026-11-27-fix-formulation-agent-worktree-leftovers.md`
    (#15). Needs a fixture repo with an ancestor-only commit.
    DONE 2026-11-29: PR #164 merged `554e698`. tab68 done (msg_6391d7e72da5),
    head 61722fe = Handoff; updated twice (the second for #165's workflow
    drift), CI 16/16 green on f6445c5. Re-measured: --points-at mutants on
    all three --contains tip tests in §11b survived (87/90); all three fixed
    with ancestor-only fixtures and one mutant each, each killed only by its
    fixture. Checker 93/93. optimization parked, branch deleted, tab68's
    terminal gone. Residuals:
    `memory/tasks.d/2026-11-29-test-optimization-isolation-ancestor-tip.md`;
    #16 and #17 of the source shard stay open (other fixture work).

L113. **P2 design backlog: nine open decisions from the 2026-07 to 2026-10 shards.**
    status: deferred
    severity: P2
    owner: unassigned — each needs a design choice before a worker can start
    Triaged 2026-11-28; each was re-checked as still true on 9da643b.
    (a) `dispatch_models` Run Metadata field (2026-07-29 shard; autonomy
        SKILL.md:905 still names it deferred).
    (b) A `refuse` expectation mode for the sweep (2026-08-03 shard :228).
    (c) compound.md has no step that routes an out-of-scope live defect to a
        sink (2026-07-30 shard :14).
    (d) CONCEPTS.md `## Flagged ambiguities` is an unsharded multi-writer
        sink (2026-07-30 shard :27; CLAUDE.md still names it).
    (e) Pin the runtime match to a historical fixture? (2026-08-06 :208).
    (f) Nothing re-reads the two Dependabot repo settings (2026-08-09
        adopt-dependabot :77).
    (g) setup fix mode cannot repair an installed workflow (2026-08-09
        ci-template-runtime :15).
    (h) Nothing sees a shipped template fall behind the runner runtime
        (same shard :29).
    (i) A title with ` · file: x` stands in for a missing file row
        (2026-10-22 required-fields :14).
    Two more P2 lines were duplicates: macOS `timeout` is L22, and the idle
    coordinator wake path is L102's open part.
    2026-11-29: Evan chose "Leave them deferred" (AskUserQuestion). Do not
    start work on L113 until Evan asks.

L114. ~~**After a restart a bot has no Run, and the re-bind block makes a new one instead of taking the old one back.**~~
    status: completed
    severity: P2
    owner: optimization (tab65@optimization)
    From orca-lab probe 4 (msg_fd2c13181236, sender-measured, Orca 1.4.280,
    2026-11-28): after `bot new-chat`, run-current reads null in the new and
    the old chat; the Run and its record survive; one
    `run-use --id <run>` from the chat takes it back (probe 5: it sets no
    coordinator_handle and bumps the generation of the Run left). Today
    orca-rebind.sh (THE CHAT) asks, naming the old Run, and the bot creates a
    new Run, so worker reports to the old Run have no live holder. Fix: from
    a chat whose prompt or bot item names a Run that run-show finds, call
    run-use once and confirm run-current; keep the ask for every other
    answer. Source: item 4 of
    `memory/tasks.d/2026-11-27-feat-optimization-bot-coordinator-mode.md`.
    DONE 2026-11-28: PR #163 merged `e74ae01` (1.63.6). tab65 done
    (msg_fc76944455ca), head 03c9be9 = Handoff; branch already current with
    main, CI 70/70 green. Chat mode takes a named Run back with one bounded
    run-use and a run-current re-read only when run-current reports no Run
    and run-show reads a null holder; a term_ or structworker_ holder or
    another current Run still asks. NOT measured live here: orca-lab asked to
    re-measure. optimization parked, branch deleted, tab65's terminal gone,
    loaded plugin 1.63.6. Residuals:
    `memory/tasks.d/2026-11-28-fix-optimization-chat-retakes-run.md`.
    LIVE 2026-11-29 (orca-lab outbox 20261129T181103Z-AU1Cb5pV, sender-
    measured, Orca 1.4.282, cepa 1.63.6, after a machine reboot): the Home
    Chat's run-current read null; the rule 2 re-bind block printed "ORCA
    rebind: ok — took run_cf8f7c0d2b33 back …", rc 0; run-current then
    reported run_cf8f7c0d2b33. No ask, no manual run-use. orca-lab closed L34.

L115. ~~**cepa's CI fills GitHub's hosted-job queue: cut the waste, keep every check.**~~
    status: completed
    severity: P1
    owner: matrix (tab64@matrix)
    Evan's choice, relayed by fleet (msg_31d8532fd122, 2026-11-28): no
    self-hosted runner for cepa (WSL capacity stays for other repos). Measured
    by fleet with gh: the free plan runs ~20 hosted jobs at once; one
    residual-integrity run is 65 jobs (~5 min each); it and anchor-counts,
    model-pins, writeback-gap run on pull_request AND on push to main; no
    PR/push workflow has a concurrency group. Example run 46205768626: created
    00:18 UTC, jobs started ~01:20, finished 02:20. coord@main saw the same
    today: PRs #159-#161 each waited 30-60 min with all 70 checks QUEUED.
    Asks: (1) concurrency with cancel-in-progress per workflow+ref (keep main
    runs uncancelled where changelog or a push-only job needs them); (2) do
    not run the full residual-integrity matrix twice per commit; (3) fold the
    65 jobs into ~4-6; (4) keep every check that guards a real failure, and
    record any dropped one. Done: a PR shows the same checks, a typical run
    starts within minutes, at most ~6 concurrent jobs. Report before/after job
    count and queue wait here.
    Known limits (coord@main, from the workflow headers): residual-integrity
    and model-pins are deliberately NOT path-filtered (a skipped required
    check reads as a pass); model-pins' runtime detector files and closes its
    tracking issue only on push (L109); writeback-gap's push run reads every
    first-parent commit of the push.
    DONE 2026-11-29: PR #162 merged `a4d33ae`. tab64 done (msg_fe10b1f8226d),
    head 5957306 = Handoff; update-branch to 66b61b0 (took in #163 cleanly),
    CI 16/16 green, every job started within ~2 min of the update.
    BEFORE -> AFTER (probe: `gh run view <id> --json jobs,createdAt`; queue
    wait = job startedAt - run createdAt; tab64's numbers):
      residual-integrity jobs per run: 65 -> 11
      peak concurrent jobs: 13-14 -> 11
      job-minutes per run: 345-376 -> 279 (-26%)
      queue wait first/last job: 0-75 / 28-118 min -> 0.5 / 8.2 min
        (run 46227926059)
      longest job: ~20 -> 39.9 min (`check`, bound 90)
      PR checks shown: 70 -> 16 (folded, none dropped; renames listed in the
        shard)
    Live on main (coord@main): push run 46234328855 on a4d33ae ran 1 job
    (`tested-tree`) and skipped `full`, citing PR run 46231494545 of the same
    tree. A new PR push cancels the older PR run; main push runs are never
    cancelled. 11 jobs, not ~6: fewer would need wider bounds (times in the
    workflow comments). matrix parked, branch deleted, tab64's terminal gone.
    Residuals: `memory/tasks.d/2026-11-28-fix-matrix-ci-queue-waste.md`
    (the memory-only P2 is L116; 5 P3s). The `!cancelled()` rule is now in
    CLAUDE.md Conventions.

L116. ~~**A push to main that changes only `memory/` still runs the full residual-integrity set.**~~
    status: completed
    severity: P2
    owner: matrix (tab66@matrix)
    From tab64's Handoff (#162, decision 1) and the P2 line of
    `memory/tasks.d/2026-11-28-fix-matrix-ci-queue-waste.md`. About half of
    main's commits are coord@main's direct punch-list pushes; each changes the
    tree, so `tested-tree` finds no green PR run and `full` runs ~279
    job-minutes. Fix: on a push to main whose diff from the parent touches
    only `memory/`, run only the checks that read memory (residual-integrity,
    findings-file, fenced-block-state), and say so in the job log. Keep the
    rule that a skipped required check never reads as a pass.
    DONE 2026-11-29: PR #165 merged `04a4adf`. tab66 done (msg_20e73512df96),
    head fa1dec9 = Handoff; update-branch to 8903786, CI 16/16 green. Measured
    by tab66: 34 of 52 first-parent main commits since 2026-11-22 were
    memory-only. New jobs in residual-integrity-main.yml: `scope` (every
    first-parent commit of the push touches only memory/), `parent` (the
    parent commit's push run concluded success; review P2), `light`
    (check-residual-integrity + controls only; by measurement no other check
    reads memory/). Anything not cleared runs the full path. matrix parked,
    branch deleted, tab66's terminal gone. Residuals:
    `memory/tasks.d/2026-11-29-fix-matrix-memory-only-main-push.md` (3 P3s,
    one is the shard jobs' remaining always()). Live check: this close commit
    is the first memory-only push. LIVE 2026-11-29: run 46239919368 on
    96dd97d: scope said memory-only (1 commit, 1 path), parent found its run
    concluded success, light ran residual-integrity + controls, full skipped;
    07:52:19 -> 07:54:24 UTC, about 2 minutes, against ~40 before.

L117. ~~**A cancelled PR run's shard jobs keep running, because their step uses `if: always()`.**~~
    status: completed
    severity: P2
    owner: matrix (tab69@matrix)
    Found live by coord@main 2026-11-29 after #162 (L115). PR #166's update
    to 86f7b1b cancelled residual-integrity run 46242226341 (58db5d7): its
    `check` and `orca-outbox` jobs ended cancelled, but orca-lane-1..3 and
    orca-nudge-1..6 stayed in_progress, and the new run sat `pending` in the
    same concurrency group behind them. So a cancel costs the full shard time
    AND delays the newer run. Cause: each shard job's one check step has
    `if: always()` (residual-integrity.yml ~405-503), which stays true after
    a cancel; the header (~74-77) says the shard controls require that form
    (check-orca-nudge-controls.sh ~1019-1096, check-orca-lane-controls.sh
    ~552-625 pin it). Same class as the CLAUDE.md `!cancelled()` rule.
    DONE 2026-11-29: PR #167 merged `f198ed9`. tab69 done (msg_f0ed5f84bc94),
    head 9d15fed = Handoff; update-branch to 34df472 (for #166), CI 16/16.
    Every shard step now uses `if: ${{ !cancelled() }}`, and both controls
    refuse always(); anchor-counts (1), model-pins (3) and writeback-gap (1)
    steps changed the same way; mutation-sweep keeps its two always()
    (schedule/dispatch only, never cancelled). Live proof (coord@main
    re-read): run 46247304325 ended with 11/11 jobs cancelled within ~37 s
    of push b530783; the newer run 46247351746 started ~53 s after the push.
    matrix parked, branch deleted, tab69's terminal gone. Residuals:
    `memory/tasks.d/2026-11-29-fix-matrix-shard-cancel.md` (no control pins
    !cancelled() on the three other workflows).

L118. **A sender's first orca-send.sh try often fails on the message-file path rule.**
    status: pending
    severity: P3
    owner: unassigned (not started; Evan to choose)
    Seen 3 times on 2026-11-28/29, each a first try that the sender fixed on
    its second: fleet (02:28 UTC, handoff to coord@main), tab66 (07:06,
    worker_done) and tab71 (23:18, worker_done). Each wrote a send-failed
    alert "the message file is not an absolute path to a cepa-send-<name>.txt
    file", which coord@main had to check and ack. coord@main's own first sends
    failed twice on a different rule (a one-line file has an empty body,
    because line 1 is the subject). Probe: `ls ~/.local/state/cepa/orca-alerts/`
    send-failed files from those senders, or orca-health.sh's alert lines.
    Options: make the refusal print the exact accepted form with an example
    path, or accept any absolute path to a regular file, or have §12b rule 3
    show the full file-writing step. Measure which rule each sender broke
    before picking.

L119. ~~**Repo-less health alerts reach every coordinator; route them to one place.**~~
    status: done
    severity: P2
    owner: optimization (tab72, tab73)
    DONE 2026-12-02: PR #169 merged `f5114e8` (1.63.8, loaded, freshness
    rc=0). A send records its repo from the checkout, ORCA_WORKTREE_ID or
    the <repo>-bot home; a repo-less alert shows only to the sessions it
    names (the one-hour wait is gone); an outbox alert or file for repo X
    shows only in X's coordinator. tab72 wrote it; tab73 fixed one residual
    WARN (closure word) that failed CI. Residuals:
    `memory/tasks.d/2026-12-02-fix-optimization-repoless-alert-routing.md`.
    The fleet part of ask 2 (fleet runs no health check) goes to orca-lab
    with the release note. The outbox-loss review P2 is L120.
    Source: orca-lab-bot handoff msg_3f11fb1e29b4 (orca-lab L37, item 132),
    at Evan's request, 2026-12-02. On 2026-12-01 farmtender-laravel's
    coord@main asked Evan about 13 alerts, most from other repos: 8 old
    refused worker_done sends from ended workers, 1 unthreaded reply, an
    artist360 outbox message sent from a bot chat (repo=unknown), and an old
    fleet note. Cause: orca-health.sh's L100 rule shows a repo-less alert to
    every coordinator after one hour. Live instance on cepa, 2026-12-02:
    `outbox:artist360:20261201T200657Z-uwMUuDcm.md` (fleet to coord:artist360,
    repo=unknown) shown to coord@main here; not acked, because one ack of a
    repo-less file clears it for artist360 too.
    Asked: (1) record the repo on every send where it can be known (a bot
    chat's own repo; a worker's worktree repo); (2) route a still-repo-less
    alert to ONE place (fleet, else only the session it names), never to
    every coordinator; (3) an outbox message for repo X is shown only to X's
    coordinator, whatever its sender's repo. Reply to orca-lab with L119 and
    the shipping release.

L120. **An outbox alert for repo X reaches no one when X has no live coordinator.**
    status: pending
    severity: P2
    owner: unassigned (waits for Evan's choice)
    From PR #169's review (adversarial and silent-failure, both reproduced
    in a temp HOME). After L119, `outbox_mismatch` (the live claimant is in
    a lane), and a pending message to a repo with no coordinator or a
    typo'd repo, whose 7-day `outbox_pruned` alert follows it, show to no
    one. Up to 1.63.7 the sender's repo saw them. Options: (a) also show
    `outbox_mismatch`, `outbox_unreadable` and `outbox_pruned` to the
    sender; (b) keep X-only and accept the loss. Detail: residual shard
    `memory/tasks.d/2026-12-02-fix-optimization-repoless-alert-routing.md`.

L121. ~~**Removing a lane also removes its Docker images.**~~ (item 314)
    status: completed
    owner: tools-bot (repo bot)
    Asked by orca-lab-bot (its item 310, orca-lab L44; Evan 2026-12-05):
    about 84 GB of orphan lane images (`~/.claude/docs/maintenance/2026-12-05_disk-space-audit.md`
    step 4). Done in PR #170 (`19c11bd`), cepa 1.64.0: `orca-lane.sh rm`
    removes images of the lane's own compose project after the removal is
    proved; the lane-stack contract and autonomy §12b rule 2 require
    `docker compose down -v --rmi local` in each Docker repo's archive.
    Release note sent to orca-lab-bot. Deferred P3s:
    `memory/tasks.d/2026-12-05-fix-formulation-lane-rm-images.md`.

L122. ~~**Lane teardown leaves images (--remove-orphans, image: key), and root-owned dirs block lane rm.**~~ (item 342)
    status: completed
    owner: tools-bot (repo bot)
    From orca-lab-bot (its item 310): farmtender's teardown test
    (Halyard-Digital/farmtender-laravel#273) and artist360's
    (evanemerson/artist-360#1369). Done in PR #172 (`d5af438`), cepa 1.65.0:
    archive teardown is `docker compose down -v --rmi local --remove-orphans`
    plus a labeled, never-forced `docker image rm`; `orca-lane.sh rm` refuses a
    lane whose directories block a delete and names the chown fix. Release
    note sent to orca-lab-bot. Deferred P3s:
    `memory/tasks.d/2026-12-05-fix-matrix-lane-teardown-orphans.md`.

L63 OPERATOR LANE NAMES 2026-11-02 (all coord@main sessions restarted on
1.55.1 by the operator): dpc-pro apgar bath cori levi taussig wright
(rebuild same names); artist360 cake lucero sonvolt (rebuild) + ozomatli
porch neko (new), remove jolene lambchop waxahatchee; helm keel cleat bow,
remove lane1-3; contexthub navigator curator translator, remove cassidy
lorena; kcprimetime sprinter suburban, remove lane-a lane-b; dpc-pro-docs
dossier chronicle manifest, remove billing comms patients setup;
artist360-docs no change; compound-engineering matrix optimization
formulation, remove roles integrity gain (after L72). Old lanes are removed
only AFTER the new ones pass setup, each one asked per lane. Sends go via
`coord:<repo>` after L72 even where no coord@main is live (outbox holds).
L63 SENT 2026-11-03 ~04:16 UTC (cepa 1.55.2, after L72): filled first
prompt + per-repo notes (lane names, old lanes to remove after setup,
`check --full`) via `coord:<repo>`: contexthub delivered msg_8441e2479a42;
artist360 delivered msg_e6addc839f98; dpc-pro, kcprimetime, helm,
dpc-pro-docs PENDING in their outboxes (no live coord@main resolved).
All four pending prompts were drained once the operator poked the tabs.
DONE: kcprimetime (msg_19eaeeb2a578; Run run_c169a95a45dd; sprinter,
suburban; lane-a, lane-b removed; verified in Orca's worktree list).
helm (msg_8809354c315e; Run run_cef0840e0fe1; PR helm#203 merged adb8c81;
keel, cleat, bow; lane1-3 removed; verified). dpc-pro-docs
(msg_973360628a62; PR dpc-pro-docs#28 merged 77e1b84 adds orca.yaml;
dossier, chronicle, manifest; billing, comms, patients, setup removed;
verified). dpc-pro DONE (msg_63a0545fc0de; PR dpc-pro#308 merged 51336e16,
deployed; apgar bath cori levi taussig wright rebuilt under
~/orca/workspaces/dpc-pro/, each Setup tab gate ok + stopped; verified in
Orca's list). artist360 DONE (msg_452caa830403; PRs artist360#851, #852,
#853; prod = main = 1e6c1643; cake lucero sonvolt rebuilt, ozomatli porch
neko new, all under ~/orca/workspaces/artist360/, setup gate ok + stopped;
jolene lambchop waxahatchee removed; verified in Orca's worktree list
2026-11-03, 6 lanes detached). Open: contexthub (2026-11-03: PRs contexthub#102, #103 merged;
navigator parked 8446b0d, setup passed; curator listed in Orca; translator
next; cassidy, lorena still present; L79 filed from its report).
AUDIT 2026-11-03 14:35 UTC (Orca 1.4.246, cepa 1.55.4, main CI green):
the coord resolver, dry-run on live reads, resolves 7/8 repos to their live
coord@main (artist360, dpc-pro, helm, kcprimetime, contexthub,
dpc-pro-docs, compound-engineering). artist360-docs is PENDING: its Runs are
named `artist360-docs Wave N: ...`, with no `coord@main`; Orca has no
rename, so it must `run-create --objective "artist360-docs coord@main"`
(sent to term_154d488c, msg_57834872b936; DONE msg_c791643497fd: new Run
run_6ff162481104, resolver now SENDs, 8/8). Live round trip to
coord:compound-engineering: send stored msg_279ec2587061, `check --full`
gave delivery_e9e22fa86b6c, ack emptied the inbox. All outboxes: 0 pending.
contexthub now shows lane navigator in Orca (no report yet). Orca's own
prompt text still says `check --run <run>` without `--full` (Orca-side;
CLAUDE.md overrides it).
cepa itself: matrix, optimization, formulation created (parked 9c12f56);
gain, integrity, roles removed via `orca-lane.sh rm` on the operator's
answer. roles first refused on reflog c3273f0 (PR #87's pre-squash commit,
landed as c5b0932): its HEAD reflog was expired and re-parked, then removed.

---

## How this list is used

When the user asks "where am I" or opens a new session, read this file first.
Report the open items by their original numbers with the closed ones struck
through. Recommend the next item by number.

The user's stated constraint: they lose track across many tabs, and want to be
reminded when it is time to start the next item.
