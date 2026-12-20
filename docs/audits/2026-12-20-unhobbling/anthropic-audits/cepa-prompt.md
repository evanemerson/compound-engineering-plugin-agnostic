<!-- claude -p, claude-sonnet-5-5 high, permission-mode plan, Read/Glob/Grep only; cost USD 1.17; turns 23; run 2026-12-20 -->

# Prompt audit: `review.md`, `task.md`, `autonomy/SKILL.md`, `CLAUDE.md`

I changed nothing. Plan mode is on, and you asked for a report only, so I wrote no plan file.

**Project root:** `/home/evan/orca/workspaces/compound-engineering/formulation`. I did not read or search files outside it.

## Assumptions

- **Target model:** Sonnet 5.5 (the model running this audit). The files pin their own dispatch tiers through `cepa:autonomy` §9, and I did not audit against those pins.
- **No git history.** Bash is disabled in this session, so I ran no `blame` or `log`. Dates and PR numbers below come only from text inside the files.
- **Partly unread:** `autonomy/SKILL.md` lines 2029–3149 (§12b rules 2–8). I saw them only as headings and the rule list, so §12b findings are about scale and pattern, not line-by-line content. The other three files and the rest of the skill I read in full.
- **Scope of the audit:** The files have no tool definitions or request-building code, so Groups 3 and 4 are not applicable. Almost everything falls under Group 2 (brittle configuration files).
- **Probes:**
  - Line counts come from `Read`.
  - Section extents come from Grep `^#{2,4} ` on the skill.
  - The count-restatement check is Grep `5-agent|compound's (5|five)|five agents|5 agents|four ship|other four` over `plugins/cepa`. It found the four hits in M5 and confirmed `compound.md:46` says "5 agents".
- `.env` files, credential files, private keys, and a coding agent's settings and MCP files are outside this audit, so a prompt or model ID kept in one may not have been checked.

## Summary

The surface is mostly clean on Group 1. Emphasis is rare and almost always has a stated reason: only `MUST` at `CLAUDE.md:8` and three `NEVER`s in `review.md` (110, 377, 536). There are no "think step by step" scaffolds, no numeric output caps, and no retired model names. The bash blocks and the `model-pin` markers are exact scripts or checker anchors, so I kept them.

The three highest-impact findings:

1. **Two instructions conflict on P1 handling** (H1). `task.md` says to fix every P1 with no questions asked, while §4 says judgment-class and compliance P1s need a human.
2. **`autonomy/SKILL.md` is 3,234 lines and loads for every command.**
   - §12 (the Orca adapter) is 1,572 lines of it, about 49%, and says it "does not apply" when Orca is absent (`:1669-1670`) (M2).
   - §9f is 177 lines of maintainer-only mutation-sweep documentation, stated as "not shipped to consumers" (`:761-764`) (M1).
3. **`review.md` carries unsourced counts** ("four real repos", "zero satisfied it") that `CLAUDE.md:59-62` and `:92-98` prohibit (H2).

By group: Group 1 has 2 low findings, Group 2 has 3 high and 10 medium findings, and Group 3 has 1 finding (M10, trigger text). Group 4 is not applicable. The 1 other low finding is a permissions flag.

## Findings (highest confidence first)

### H1. P1 handling contradicts the autonomy rubric
- **Location:** `task.md:480`, `task.md:611`, against `autonomy/SKILL.md:283`, `:291-294`, and `task.md:491`
- **Evidence:** `task.md:480`: "**P1 / Critical findings:** Fix immediately. Commit, push. No questions asked." `task.md:611`: "**Auto-fix P1s** — don't ask, just fix critical issues". §4 line 283 says `judgment` findings are "Never" auto-applied, and its compliance carve-out is "absolute… These changes require a human, every time." `task.md:491` says "A `judgment`-class P1 is a blocked-stop."
- **Pattern:** Group 2, contradicting instructions (same prompt, and the file against the skill it cites)
- **Why obsolete:** 480 and 611 are unconditional, while 491 and §4 make exceptions. In gated mode, line 480 reads as permission to push a fix to a PHI, auth or payments finding without asking.
- **Confidence:** High
- **Action:** `flag`. The passage that would change is an approval and safety rule, so I am not proposing it as an edit. Suggested wording for you to confirm:

```diff
-- **P1 / Critical findings:** Fix immediately. Commit, push. No questions asked.
+- **P1 / Critical findings:** Fix `mechanical`/`corroborated` ones immediately (`cepa:autonomy` §4). A `judgment`-class P1, including any compliance-surface finding, stops for the user.
```

Line 611 would become a pointer to the same rule, or be deleted.

### H2. Unsourced counts in the weekly-review scope
- **Location:** `review.md:188-189`, `review.md:201-202`
- **Evidence:** "spot-checked across four real repos, it failed on all four"; "Spot-checked across four real repos, zero satisfied it."
- **Pattern:** Group 2, contradicts a repo rule. `CLAUDE.md:59-62` requires the probe beside any count, and `:92-98` says a relayed count is not an expectation until its probe comes with it.
- **Why obsolete:** The claims carry no command and no repo names. The reasoning does not need them: §8 (`autonomy:537-538`) already says rung 3 is unreliable, because `refs/remotes/origin/HEAD` is unset in ordinary clones.
- **Confidence:** High
- **Action:** `rewrite`

```diff
-Rung 3 is worth distrusting here specifically: spot-checked across
-four real repos, it failed on all four.
+Rung 3 is worth distrusting here specifically (§8: `refs/remotes/origin/HEAD` is unset in ordinary clones).
@@
-repo is almost never sitting clean on trunk … Spot-checked across four real
-repos, zero satisfied it.
+repo is rarely sitting clean on trunk …
```

### H3. Relative count in `CLAUDE.md`
- **Location:** `CLAUDE.md:209`
- **Evidence:** "Unlike the three rules above, this one IS enforced". Two rules above it are also enforced: anchors at `:46` (`check-anchor-counts.sh`) and model pins at `:167` (`check-model-pins.sh`).
- **Pattern:** Group 2, count claim that can drift, and probably already wrong. The same file says "Do not add new count claims" (`:17`).
- **Confidence:** Medium. Which "three" is meant is ambiguous.
- **Action:** `rewrite`: "Unlike the rules above that end 'Nothing enforces this', this one IS enforced:"

### M1. Maintainer-only mutation-sweep documentation inside a shipped skill
- **Location:** `autonomy/SKILL.md:757-933` (§9f, 177 lines)
- **Evidence:** `:761-764`: the checker "is a self-check of the cepa source repo and is not shipped to consumers". The section goes on to cover control suites, mutant tiers, sweep exit codes, a freshness detector, and a table of what the checker does not cover.
- **Pattern:** Group 2, verbose SKILL.md and a size tax paid on every load.
- **Why obsolete:** No consumer run acts on this text.
- **Confidence:** Medium
- **Action:** `move`: put the sweep mechanics in the headers of `scripts/check-model-pins.sh` and `scripts/run-mutation-sweep.sh`, and leave a short §9f (the enforcement command and the zero-MISS/zero-WARN rule).
- **Coupling:** `CLAUDE.md:162-174` cites §9f for these details. Update those pointers in the same change and re-run `bash scripts/check-model-pins.sh`, since its leg 4 resolves `§N` citations.

### M2. Orca adapter makes up about half of every skill load
- **Location:** `autonomy/SKILL.md:1663-3234` (§12), with §12b at `:1835-3212`
- **Evidence:** `:1669-1670`: "When Orca is absent, nothing in this section applies". The section runs 1,572 of 3,234 lines (about 49%).
- **Pattern:** Group 2, verbose SKILL.md; the conditional content is not progressively disclosed.
- **Confidence:** Medium
- **Action:** `move`: keep §12 intro, §12a detection, and a one-line stub per rule. Put the rule bodies in `skills/autonomy/orca.md`, read only after `ORCA: present`.
- **Coupling:** Commands and scripts cite "§12b rule N", and the pin checker indexes anchors in `SKILL.md`. Keep the headings and stubs so citations resolve, and re-run the checkers listed under CLAUDE.md's fenced-block and model-pin rules.

### M3. Incident ledger and migration-relative phrasing in the skill
- **Location:**
  - `autonomy/SKILL.md:942-948` (2026-10-04 incident)
  - `:782-785` (first cut had 26 cases, 12 mutants survived)
  - `:1246-1249`, `:1251-1273`, `:1287-1292` (measurement runs and a `git grep 0e79b30` probe)
  - `:1669-1670` ("before 1.35.0")
  - `:1783-1786` (timing runs)
  - `:1904-1907`, `:1920-1921`, `:1930-1932`, `:1951-1954`, `:1964-1984` (`punch-list L26/L33/L35/L38/L41/L47/L84/L88/L89/L93`, PR #110, "up to cepa 1.43.0", "1.60.0 re-measure")
- **Pattern:** Group 2 history narratives, plus Group 1d migration-relative phrasing ("up to 1.43.0 the message sat in the heredoc…")
- **Why obsolete:** A rule's authority is the behavior it prescribes, not the incident behind it. The text already says "the script's header owns the measurements" in several places, so each narrative is a duplicate of a header.
- **Confidence:** Medium
- **Action:** `rewrite` each to the current rule plus one clause of reason, and drop the dates, punch-list IDs and version-relative phrasing. Keep lines already labeled "relayed… unverified" (`:1249`, `:1267-1269`), which comply with the repo's rule.

### M4. Incident ledgers in `CLAUDE.md`
- **Location:** `CLAUDE.md:5-6`, `:38-44`, `:64-98`, `:141-149`, `:156-160`, `:176-181`, `:222-230`, `:256-261`, `:285-301`, `:310-315`
- **Evidence:** the PR #64 narrative, the #75–#77 measured-cost list, #85, #88, #89, #92, and the 2026-11-27 candidate counts.
- **Pattern:** Group 2 history narratives. The file loads in every session.
- **Why obsolete:** `CLAUDE.md:55-56` says `CONCEPTS.md` already owns the absence-measurement concept, so the ledger can live there.
- **Confidence:** Medium. Keep-list item 1 protects the reasons, so keep one measured example per rule and move the rest.
- **Action:** `move` the ledgers to `CONCEPTS.md` or the owning `memory/tasks.d/` shard. Leave the rule and a one-sentence why. `docs/` is gitignored, so it is not a destination.

### M5. Count restatements
- **Location:** `task.md:511`, `autonomy/SKILL.md:625`, `:1300`, `review.md:491`
- **Evidence:** "full 5-agent documentation flow"; "compound's 5 agents"; "compound's five"; "the other four ship `inherit`"
- **Pattern:** Group 2, volatile specifics. `CLAUDE.md:17` says "prefer wording that doesn't restate totals".
- **Why obsolete:** The counts are correct today. `compound.md:46` says 5, and `review.md:513-517` lists five companions. But the owner is `compound.md`, and each restatement adds a place to drift.
- **Confidence:** Medium
- **Action:** `rewrite`: "the full compound documentation flow", "compound's agents", and for `review.md:491` drop the claim about which companions pin what (§9e already requires the frontmatter check).

### M6. Dispatch-model rule restated
- **Location:** `review.md:355-361` and `:542-546`; `:487-492` for companions
- **Evidence:** the "no model override… per autonomy §9a a Task-call override beats frontmatter and would stomp that deliberate pin" text appears twice. `:361` admits it is "restated below".
- **Pattern:** Group 1c, padding by repetition, and it contradicts `CLAUDE.md:151-156` ("Cite it; do not restate it").
- **Confidence:** Medium
- **Action:** `rewrite` to citations:

```diff
-- **no model override** — every agent in this plugin pins its tier in its own frontmatter … (long)
+- **no model override** — registered agents carry their own tier (`cepa:autonomy` §9a); exceptions §9d, §9e.
@@
-Launch ALL active agents in parallel … each carrying its tier per autonomy §9: …
+Launch ALL active agents in parallel (multiple Task calls in one message), tiers per `cepa:autonomy` §9.
```

- **Caveat:** Run `bash scripts/check-model-pins.sh` after this edit. It may expect dispatch text near these sites.

### M7. Incident narrative and volatile claim in the companion-frontmatter paragraph
- **Location:** `review.md:491` and `:494-512`
- **Evidence:** "This misfired on 2026-09-25 and produced a false finding against this very paragraph"; "`code-simplifier`'s sits at line 40"; "As of pr-review-toolkit today, `code-simplifier` pins `opus`…"
- **Pattern:** Group 2, history narrative and volatile specifics
- **Confidence:** Medium
- **Action:** `rewrite`: keep the `awk` fence-parsing command and one sentence on why a line window fails. Drop the date, the line-40 detail, and the "as of today" claim.

### M8. Questions with no autonomy conversion
- **Location:** `task.md:153` ("Ready to proceed? [Y / address issues first]"), `task.md:597` ("If plan exists, ask where to resume")
- **Pattern:** Group 2, conflict with `autonomy` §1 and §5 ("the agent never stops to ask")
- **Why obsolete:** Neighbouring gates carry `[autonomy-convertible]` (`:156`, `:216`). These two do not, so a `full` run asks a question that cannot be answered.
- **Confidence:** Medium
- **Action:** `flag`. You need to decide the `full` behavior, for example resume at the first uncommitted unit, or a blocked-stop.

### M9. "Always commit the plan" conflicts with the plan-skip allowance
- **Location:** `task.md:608`, against `task.md:322-324`
- **Evidence:** 608 says "Always commit the plan before implementation starts". 322-324 allows skipping the plan document entirely for trivially atomic work.
- **Pattern:** Group 2, contradiction
- **Confidence:** Medium
- **Action:** `rewrite`: "Commit the plan before implementation starts (when one exists)." The rest of the Rules block (`:602-617`) restates phases and is working redundancy under keep-list item 8, so I left it.

### M10. Skill description enumerates every citing command
- **Location:** `autonomy/SKILL.md:3`
- **Evidence:** the description lists a feature per section (hand-offs, worktrees, Orca) plus ten citing commands.
- **Pattern:** Group 2 and Group 3, trigger-case enumeration. The text rides in every request and grows with each new section.
- **Confidence:** Medium
- **Action:** `rewrite`

```diff
-description: The cepa autonomy contract — … Referenced by /cepa:task, /cepa:lfg, … and /cepa:compound-refresh.
+description: The cepa autonomy contract — how commands resolve gated vs autonomous runs, execute plans, apply review findings, pin dispatch model tiers, act within a session's role and worktree, and route hand-offs through Orca. Cited by cepa commands, not invoked directly.
```

### L1. "When in doubt" defaults
- **Location:** `review.md:442`, `:474`
- **Pattern:** Group 1a, the "If in doubt, use [tool]" row
- **Evidence:** a stated cost reason is attached ("an unnecessary conditional agent costs one subagent run"), and skips are recorded. I lean keep.
- **Confidence:** Low
- **Action:** `flag`. The alternative is "Dispatch when the diff plausibly touches the domain."

### L2. Strategy coaching in the execution contract
- **Location:** `autonomy/SKILL.md:57-59`
- **Evidence:** "A finished feature that ships beats a perfect feature that doesn't."
- **Pattern:** Group 1c, strategy coaching. If you delete the sentence, nothing about what is legal or how success is measured changes. "Execute every task" and "record the blocker durably" stay.
- **Confidence:** Low
- **Action:** `flag`

### L3. Redundant or broad `allowed-tools` entry
- **Location:** `review.md:4`
- **Evidence:** `Bash(bash:*)` makes the later `Bash(bash "$CEPA_ROOT/scripts/…")` entries redundant, and it grants any script.
- **Pattern:** outside the prompt patterns; this is permission configuration.
- **Confidence:** Low
- **Action:** `flag`. Check intent against the CLAUDE.md "allowed-tools must match" rule.

### L4. One-off operational notes loaded every session
- **Location:** `CLAUDE.md:11` ("line ~7" for the README intro, which drifts), `:137-139` ("shard or serialize it before parallel runs bite", which is open work), `:305-315` (release-backfill notes)
- **Pattern:** Group 2, recency trap and volatile specifics
- **Confidence:** Low
- **Action:** `flag`. File the open item as a residual, and move the backfill notes to the script header that uses them, as the CHANGELOG convention already does.

## Kept deliberately

- The `<!-- model-pin: … -->` markers, which are checker anchors.
- The fenced bash blocks (§10f, §11b, §12a), which are exact scripts for fragile operations (keep-list item 3).
- The `NEVER`s at `review.md:110`, `:377`, `:536`, which carry reasons.
- The §7 untrusted-content clauses, the READ-ONLY line, and the §9d "Rejected: a true ceiling" paragraph, which are safety rules or reasoned prohibitions.

This audit did not run your code or prompts, so it has not measured what any change does on your project. Test each change before you rely on it.
