<!-- claude -p, claude-sonnet-5-5 high, permission-mode plan, Read/Glob/Grep only; cost USD 0.82; turns 7; run 2026-12-20 -->

Needed from you: nothing. This is report only, and no file was changed.

## Assumptions
- **Scope:** `/home/evan/.claude/CLAUDE.md` (677 lines), the file you named. It is user-level, so any edit to it affects every project. I read no other file.
- **Project root:** `/home/evan/.claude`. Files outside it were neither read nor searched.
- **Target model:** Claude Sonnet 5.5, the model running this audit and the file's stated default. I also checked against Opus 5.5, the file's risky-work tier.
- **Git history:** skipped, because the file is outside the working directory's repository. Provenance comes from the dates written in the file.
- **Not checked:** I did not probe paths starting with `~/.claude/docs/global-rules/` (`incidents`, `lanes`, `orca-coordination`, `orca-delivery`, `cross-repo-testing`, `artifacts`, `cepa-plugin-refresh`) or `~/.claude/hooks/approve_saved_output.py`. I also did not check `plugins/cepa/scripts/*`, `scripts/check-plugin-freshness.sh`, `memory/feedback_cherry_plus_lines_are_not_owed_work.md`, or the cepa `autonomy` §9 and §12b rule numbers. They are absolute, `~`-based or relative to another repo.
- **Unchecked claims:** I could not verify "set in settings.json" (line 531) or the claim about how memory writes are approved (lines 647–653).
- .env files, credential files, private keys, and a coding agent's settings and MCP files are outside this audit, so a prompt or model ID kept in one may not have been checked.

## Summary
The file is mostly context the model cannot get elsewhere: roles, exact commands, and reasons with dates. The signal greps found 2 capitalised boosters and 1 approval-gate hit, which is sourced. There are no high-confidence findings.

The three most useful fixes:
- **Deploy rule, lines 564–565:** it says "no blast radius beyond himself", but line 539 treats emails and payouts as risky.
- **Repo-bot section, lines 164–180:** it reads as a diff against an older version.
- **Model section, lines 531–546:** it pins model names and a cepa version that will go stale.

Counts by group:

| Group | Findings |
|---|---|
| 1 (dated prompt text) | 3 |
| 2 (config files) | 4 |
| 3 (tool descriptions) | not applicable |
| 4 (request config) | not applicable |

## Findings (highest confidence first)

**1. Premise contradicted inside the file** — lines 564–565 against line 539 — Medium — `rewrite`
- Evidence: "Evan is the only user of these apps … no blast radius beyond himself." Line 539 sends changes that email people or touch "payouts, refunds, Stripe" to Opus.
- Pattern: Group 2, instructions that contradict each other.
- Why: someone else is affected by emails and payouts, so the stated reason for "deploy without waiting" is false.
- Change: keep the "never gate a deploy" prohibition untouched. Rewrite only the premise: "Evan is the only operator of these apps, so there is no one to coordinate a deploy with and no change window."

**2. Migration-relative phrasing** — lines 164, 166–168, 172, 173, 179 — Medium — `rewrite`
- Evidence: "(replaces coord@main, one repo at a time)", "with these changes", "(until every repo has moved)", "as before", "Workers are unchanged.", "the same … rules as coord@main today".
- Pattern: Group 1d, migration-relative phrasing.
- Why: the text is a diff against a version the model never saw. It implies alternatives that no longer exist and will rot once every repo has a bot.
- Change: state the rules as current. A repo has either a bot or a terminal coord@main. Drop "as before", "unchanged", "today" and the "(until …)" clause. The diff below has the exact text.

**3. Pinned model names and version** — lines 531, 537–540, 544, 546 — Medium — `rewrite`
- Evidence: "The default model is Sonnet 5.5 at high effort (set in settings.json)", "Sonnet by default since cepa 1.67.0", `--model claude-opus-5-5`.
- Pattern: Group 2, volatile specifics and history narratives.
- Why: every model release means edits at six places. The 1.67.0 claim is true today (the session's git log shows `aec7d98 … (1.67.0)`), but a version in a rule goes stale.
- Change: say "Sonnet" and "Opus" and let `settings.json` own the version. Drop "since cepa 1.67.0". Keep the model ID in the `worker-start` command, since the command needs it, and re-check it at each model release.

**4. Incident story inline in a rule** — lines 662–667 — Medium — `rewrite` (condense)
- Evidence: "on 2026-12-05 a `docker run --rm -v $S/qa/relay.py:/relay.py` from a lucero session left a stale bind …"
- Pattern: Group 2, history narratives.
- Why: the rule and its recovery steps are what matter at run time. The file already keeps other incident stories in `incidents.md`.
- Change: keep one line of mechanism and the error text. Move the command and session detail to `incidents.md`; that file was out of scope, so you would move it yourself.

**5. Capitalised and hard-push emphasis** — lines 4 (`NEVER`), 95 (`EVERY`, `ONE`), 574 ("Bias hard") — Low — `flag`
- Pattern: Group 1a, pressure language.
- Why: the rules are real, but caps and "hard" add volume without a reason. Sonnet 5.5 follows plain wording closely.
- Change:
  - Line 4: "Write commit messages without `Co-Authored-By` lines or any other co-author tag."
  - Line 95: "End each reply with exactly one Handoff block."
  - Line 574: "Finish the task at hand."
- Keep the rules themselves. Line 4 overrides a Claude Code default, so it is load-bearing.

**6. Brevity stated as a prohibition** — lines 490 and 587 — Low — `rewrite`
- Evidence: "Don't over-explain, just execute the chosen option", "Only return what's necessary."
- Pattern: Group 1a/1f, "don't be too verbose" and cut-the-detail wording.
- Why: it states what to avoid, not the target. It is also repeated at lines 574–576 and 628–629.
- Change: line 490 becomes "Execute the chosen option." Line 587 becomes "Keep each report to what Evan needs in order to act." This is your own style preference and I have no sign it fails, so I left it out of the diff.

**7. Role-specific text loaded in every session** — lines 126–196, 493–528, 655–672 — Low — `flag` (move)
- Evidence: line 494, "Sessions that do not write email skip this section."
- Pattern: Group 2, size is a tax on every load.
- Why: coord@\<wt\>, coord@main, repo-bot, email and Docker rules load into sessions that never use them. The file already moves detail into `~/.claude/docs/global-rules/`.
- Change: consider moving those sections to on-demand rule files, with one trigger line each. Keep the role table and every worker prohibition in this file, because workers must see them. Length alone is not a defect, so I recommend no change unless load cost matters to you.

## Proposed diff (findings 1–4 only; nothing applied)
```diff
-- **Evan is the only user of these apps.** There is no other operator to
-  coordinate with, no change window, no blast radius beyond himself.
+- **Evan is the only operator of these apps.** There is no one to coordinate
+  a deploy with and no change window.

-### Repo bot (replaces coord@main, one repo at a time)
+### Repo bot
-- **A repo bot is that repo's coord@main.** Every coord@main rule applies to it, with these changes. A repo has a
-  repo bot or a terminal coord@main, never both. Terminal coord@main sessions stay valid in repos that have no bot
-  yet (until every repo has moved).
+- **A repo bot is that repo's coord@main.** Every coord@main rule applies to it, with the differences below. A repo
+  has a repo bot or a terminal coord@main, never both.
-  `worktree ps` shows no live agent there. One live worker per lane, as before.
+  `worktree ps` shows no live agent there. One live worker per lane.
-- **Workers are unchanged.** `worker-start --worktree 'id:<id>' --item <n>`; ...
+- **Workers:** `worker-start --worktree 'id:<id>' --item <n>`; ...
-- **Permissions:** the same Claude Code rules as coord@main today (auto mode, ...
+- **Permissions:** the same Claude Code rules as coord@main (auto mode, ...

-The default model is Sonnet 5.5 at high effort (set in settings.json). ...
+The default model and effort come from settings.json. ...
-above. cepa pins its own reviewers (Sonnet by default since cepa 1.67.0, with an Opus opt-in for the risky cases);
+above. cepa pins its own reviewers (Sonnet by default, with an Opus opt-in for the risky cases);

-  - Why: on 2026-12-05 a `docker run --rm -v $S/qa/relay.py:/relay.py`
-    from a lucero session left a stale bind in Docker Desktop's WSL
-    integration. At boot, `/tmp` is empty, so Docker's root proxy
-    re-created the source path as root. `/tmp/claude-1000` became
-    root-owned and every `claude` start failed with "Temp directory
-    /tmp/claude-1000 is owned by uid 0, expected 1000".
+  - Why: a stale bind makes Docker's root proxy re-create the source path as root at boot, and every `claude`
+    start then fails with "Temp directory /tmp/claude-1000 is owned by uid 0, expected 1000" (incident 2026-12-05).
```
Finding 3's table cells ("Sonnet 5.5 high" and similar) are left out of the hunk. Edit them the same way if you accept it.

## Left alone, on purpose
- The dated "Why" parentheticals (lines 13, 339, 435, 452, 460, 653) are a one-line reason plus a pointer to `incidents.md`.
- The cross-repo gate (line 376) names who set it and why.
- The post-merge block, the Handoff template and the `git` checks name exact commands for fragile operations.
- Duplicates that agree (lines 86 and 289, 488 and 628) are working redundancy.
- Line 290 ("commit the plan to `docs/plans/`") differs from the working directory's `CLAUDE.md`, which says `docs/` is gitignored. The narrower repo file overrides it, so there is no conflict.

This audit did not run your code or prompts, so it has not measured what any change does on your project. Test each change before you rely on it.
