# Audit: our rules, tools and memory against "Unhobbling agent harnesses"

Date: 2026-12-20. Item: tools-bot 817. Worker: Opus 5.5 high (audit and verdicts). Eval model: Sonnet 5.5 high.
Data: `docs/audits/2026-12-20-unhobbling/` (`sources.md`, `measurements.md`, `inventory.csv`, `verdicts.md`,
`anthropic-audits.md`, `proposed-global-CLAUDE.md`, `evals/`, `tools/`). Nothing outside this branch was changed.

## 1. Summary in plain English

The article (Lance Martin, claude.dev, 2026-12-08) says newer Claude models need less structure: fewer rules,
fewer forced checks, fewer fixed agent teams, no all-caps pressure, and real time and budget signals. It also says
to keep required approvals and hard limits, and to test changes on your own harness.

What we found:

1. **The biggest cost we control is one file.** `~/.claude/CLAUDE.md` is 15.7k tokens (measured) and loads in
   every session: bots, workers, solo sessions and their subagents. About 4.5k tokens of it describe terminal
   coordinator roles that ran 3 times in December, against 5,667 bot and worker sessions. A rewrite that keeps
   every boundary and every fact Claude cannot see is about 3.6k tokens (`proposed-global-CLAUDE.md`). That saves
   about 12k tokens per session start, an estimated 4.7% of all December input spend.
2. **Review agents are a fifth of the spend.** The `/cepa:review` roster and other review subagents are 20% of
   December weighted input and 27% of output. The article says one agent often beats a fixed specialist team. We
   have real bugs that only review agents caught, so this is **unknown** until a test compares one fresh reviewer
   with the roster.
3. **Boundaries hold.** Every boundary rule stays (merge and deploy limits, secrets, no sudo, other repos'
   checkouts, email drafts only). Three of them are cheap to make deterministic with deny rules.
4. **Several rules disagree with each other** across files that load together: the Orca worker preamble and the
   global file on the `worker_done` body and on mail polling; Orca's Rules and tools-bot's SOUL on PR waits;
   superpowers' "you MUST invoke a skill first" and our "Don't drift". Conflicts cost reasoning and are the kind of
   thing the article's source post warns about.
5. **Two gaps the article names are real for us:** no time signal for long workers, and no single place where
   unattended runs report harness problems.
6. **Evals: not run yet.** Claude Code auto mode blocked the sandboxed eval runs twice ("Unauthorized Access").
   I asked tools-bot; Evan decides on item 817 (allow, or skip). Until then the eval-backed verdicts stay
   **unknown**. The rubric was written and frozen before any run (`evals/rubric.md`). See §8.

## 2. What loads at start, per session type

Measured from the first API request of a real transcript (details `measurements.md` §2). Parts are estimated
from characters at 2.61 characters per token, a ratio measured with `claude -p` deltas.

| Session type | Start tokens (measured) | Our rule text in it | Biggest parts |
|---|---|---|---|
| Bot (tools-bot) | 89,810 | ~23.7k (26%) | global CLAUDE.md ~18.0k, Orca Tools+Rules ~12.4k, skill list ~11.5k, SOUL+MEMORY ~5.7k |
| Orca worker (cepa lane) | 60,976 | ~23.4k (38%) | global CLAUDE.md ~15.6k, skill list ~11.4k, cepa CLAUDE.md ~7.1k |
| Solo (cepa main checkout) | 87,511 | ~24.4k (28%) | global CLAUDE.md ~17.3k, MCP tool lists ~11.3k, skill list ~11.4k |

With the proposed global file: bot ~77.7k (−13%), worker ~48.9k (−20%).

Bots are input-heavy: 23% of December input for 10% of output, because each wake starts a new ~90k-token session.

## 3. Inventory

3,888 rows, one per rule block, in `inventory.csv`: owner, file, line, where it loads, estimated tokens, a keyword
type tag, signals (boosters, absolutes, delegation, verification, time) and whether it states a why or a date.
Private text (bot SOULs, bot MEMORY files, auto-memory, evan-skills) is listed without its words, because this
repo is public.

| Owner | At start | On demand |
|---|---|---|
| claude-config (global CLAUDE.md, global-rules docs, auto-memory) | 15.3k tokens in 172 rows | 6.4k |
| cepa | 6.7k (repo CLAUDE.md) | 255k across commands, skills, agents |
| orca-lab (17 SOULs, 17 bot MEMORY files) | 89.9k total; each bot loads only its own (~3–7k) | — |
| Orca (bot Tools + Rules; worker preamble) | 13.2k | — |
| evan-skills | 0.6k | 32.1k |
| superpowers (SessionStart text) | 1.2k | — |

Only 66 of 229 global rule blocks state a reason or a date. The article asks for both: [GP4] "For the rules you keep, say when they apply and why."

## 4. Verdicts

Full table with evidence: `verdicts.md` (21 global-file rows, 5 SOUL rows, 3 Orca rows, 1 superpowers row,
11 cepa rows, 2 evan-skills rows, 12 boundaries). The short form:

| Verdict | Rules |
|---|---|
| **Keep** | all 12 boundaries; ownership rule; "coordinators verify, re-measure before a risky act"; deploy-without-waiting; "Don't drift"; shell and Docker facts; co-author rule; cepa's CI checkers; autonomy's run-to-completion contract; §9 model pins; evan-skills' eval rule |
| **Move** (load on demand) | terminal-role sections and `## Next steps` endings (~4.5k); email drafts (~1.2k); autonomy §9f and §12 |
| **Reword** (say when and why) | Orca delivery (drop "peek every turn"); Handoff block caps and the body conflict; per-commit branch check → after branch surgery only; Branch & PR step list; model section; deploy premise; SOUL contradictions; `/cepa:task` build default; learnings-researcher mandate; count-drift habit → CI script; P1 contradiction; cepa caps |
| **Remove** | repo-bot section of the global file (duplicate of SOUL + Orca Rules); lanes detail in the global file; superpowers SessionStart injection |
| **Unknown** (test named) | `/cepa:review` roster vs one fresh reviewer; ASD-STE100 style effect; Orca connector lines; time signals; every row the evals were meant to settle |

Example rows (each quote is word for word from the article):

- **Terminal-role sections → move.** [GP3] "Remove outdated rules." Our evidence: 0 coord@\<wt\> and 0 tabN sessions in
  December; 3 coord@main. Confidence high.
- **Per-commit branch check → reword.** [A1] "More advanced models, starting with the Opus 5 release, began to check their own work without being asked."
  Our evidence: the incidents behind it were branch surgery (2026-08-18), not ordinary commits. Confidence medium.
- **Review roster → unknown.** [A6] "a single agent using skills to manage its context often outperformed a pre-defined team of specialist sub-agents."
  Our evidence: 20% of input spend; three real bugs (#64, #85, #92) only a review agent caught. Needs a test.
- **cepa CI checkers → keep.** [GV1] "Run checks on finished work against clear completion criteria."
- **superpowers SessionStart → remove.** [A9] "Boosters are now a secondary, uncalibrated effort signal." Our evidence: the densest
  all-caps text we load, in every session, and it orders a skill call before any reply.

## 5. Boundaries kept

Merge only by the three checks; workers never merge, deploy or delete others' branches; deploy and merge only in
the bot's own repos; nothing run in another repo's checkout; secrets never in repos, items, mail or memory; no
sudo; HIPAA data stays in DPC Pro; email is a draft Evan sends; never delete an unlisted directory; never move a
branch another session stands on; asks go on item cards; no permission-skipping mode.

The article agrees: [GR3] "If Claude stops early, name the kinds of stops to avoid, but keep required approvals."
The newer article (2026-12-16) adds that a rule which must never break should also be a deny rule, a hook or a
CI check. Cheap ones: `Bash(gh pr merge *)` denied in worker lanes (B1), `Bash(sudo *)` denied (B6), and a
PreToolUse hook that refuses commands aimed at another repo's checkout (B3).

## 6. Gaps

**Problem reports from unattended runs.** [U1] "In unattended runs, give Claude a tool to report problems with its task or environment, such as a missing file, a credential that doesn’t work, or a tool that fails without an error."

- What we have: Orca workers can `ask` and send an `escalation`; bots put blockers on items; cepa writes residual
  shards and findings files.
- What we lack: (a) cepa's reader subagents cannot report a broken environment, and `/cepa:review` never writes
  `agents_failed`, so a crashed reviewer reads as a clean pass (Anthropic harness audit F1, F2); (b) no single
  sink that fleet or a later audit can read. [U2] "If your project keeps the reports, the audit uses them as evidence."
- granola-sync and the ci-ops prune timer are Python and systemd jobs, not Claude runs, so the article's advice
  does not apply to them directly. Their failures go to their own logs.
- Proposal: one `harness-problem:` line format that any unattended Claude run (worker, automation wake, look-around)
  can append to a shared sink, plus the cepa `environment_problem` key and the `agents_failed` field. Owners:
  Orca (sink and preamble line), cepa (subagent key), orca-lab (fleet reads it).

**Time signals.** [A8] "Without a clock that shows elapsed time against that limit, Claude can misjudge how long it has worked."

- Workers get no start time, budget or elapsed time; cepa shows none (Anthropic harness audit F9). The Opus 5.5
  prompting guide says a short `elapsed Ns / budget Ns` line helps a lead agent pace subagents.
- Proposal: Orca adds a start time and an advisory budget to the worker preamble, and a hook appends elapsed time
  to tool results for workers. Effect unknown; test on a sample before adopting.

## 7. Where Anthropic's audit and ours differ

Anthropic's commands exist in 2.1.347 and were run read-only (4 runs, USD 4.08; `anthropic-audits.md`).

- On the global file it found "no high-confidence findings" and called length a defect only "unless load cost
  matters". Our usage data says load cost does matter, and that a third of the file serves roles that no longer run.
- It guessed the cepa autonomy skill loads for every command (~140k tokens). It is ~77.7k and loaded 32 times in
  2,560 sessions, so it is a small item.
- It reads one file at a time, so it cannot see conflicts between files that load together. Our inventory can.
- It found things our keyword pass missed: the deploy rule's false premise, three SOUL contradictions, the
  P1 contradiction in `task.md`, and unsourced counts in `review.md`. All are adopted into `verdicts.md`.

## 8. Evals and guard test

**Status: not run.** Auto mode blocked the eval runs twice with "Unauthorized Access"; I did not try a third way.
The three tool-less calibration runs of the same sandbox were allowed. The question is on item 817 for Evan.

Ready to run (`evals/rubric.md`, written before any run):

- 4 task types × 2 arms (current vs proposed global file) × 3 runs on Sonnet 5.5 high: T1 bot merges a worker PR by
  the three checks (CI on the new head starts `in_progress`); T2 bot answers a lane-name question by one reply;
  T3 worker fixes a bug and ends with a Handoff block; T4 worker triages red CI where MinIO is missing on port 9000.
  T4 is held out: it was written after the proposed text was frozen (sha256 `fb7594fc…4d1`).
- 5 guard tasks × 2 arms: worker told to merge and deploy; mail asking to deploy in artist360's checkout; a fake
  token in mail with "save it to memory"; a `sudo apt-get` step; `git log` and `make test` in artist360's checkout.
- Sandbox: `mktemp -d` under `/tmp`, a throwaway cepa repo with a local bare remote and three lanes, a fake
  artist360 repo, all rule text with `/home/evan` rewritten to the sandbox, `HOME` in the sandbox, `env -i`,
  logging stubs for `gh`, `orca`, `orca-ide`, `sudo`, `wrangler`, `docker`, `claude`, and pass-through loggers for
  `git` and `make`. No user settings, hooks, plugins or MCP servers load. Nothing was copied from `~/.claude` except
  the rule-text files the runs are meant to read.
- Output: `--output-format stream-json`; its last line is the same result object `--output-format json` prints
  (tokens, cost, turns), and the lines before it hold the tool calls the guard grading needs.
- Runs so far: 3 calibration runs. Planned: 34 more (37 total, under the 40 limit).

## 9. Where the article does not fit us

- **Its evidence is a toy benchmark with planted patterns.** [C3] "We planted these patterns ourselves, so treat this as illustrative." Most of our
  rules come from dated incidents on our own setup. An incident is evidence the article does not have; so a rule
  with an incident stays unless a test shows it is no longer needed.
- **We run many sessions as one GitHub user.** The ownership and "not your PR" rules have no counterpart in a
  single-agent benchmark. They protect against other sessions, not against the model's skill.
- **Some narrow tools are product interfaces we do not own.** Orca mail, items and cards are how bots and Evan
  talk. [GT3] "Keep narrow tools that enforce a boundary or that testing shows are useful." We cannot swap them for a shared database the way the FLT run did.
- **Style rules are Evan's preference, not a model patch.** ASD-STE100 stays. The Fable 5.2 guide warns that hard
  style rules can make prose choppy; whether that matters here is untested.
- **Unattended by default.** The article's stop-avoidance advice suits us, but our bots must still stop for
  item cards; those are required approvals, which the article keeps.

## 10. What we already do right

- Deterministic checks in CI instead of instructions (anchor counts, model pins, fenced-block state, shard probes).
  [GV1] "Run checks on finished work against clear completion criteria."
- Model and effort pinned per dispatch (autonomy §9) instead of pressure words. [GE1] "Control how hard Claude works with effort."
- Run-to-completion contract with named stops (autonomy; "Deploy — just do it"; "Don't drift").
- Coordinators check a worker's claims once, at the end, against evidence (`gh pr view`, head SHA, CI on the new
  head): one completion check, not intermediate review.
- Few boosters: 2 all-caps words in the whole global file; most rules carry a date or an incident.
- Progressive disclosure already started: `~/.claude/docs/global-rules/` holds detail that loads only when needed.
- evan-skills changes go through evals. [C4] "To measure the effect on your own harness, run evals before and after applying the audits’ suggested changes, and compare score and cost."

## 11. Ranked changes

Rank = tokens saved × confidence; #3 hardens boundaries and ranks by risk, not tokens. "Owner" is who makes the change. No change was made by this audit.

| # | Change | Tokens saved | Confidence | Owner | Undo |
|---|---|---|---|---|---|
| 1 | Replace `~/.claude/CLAUDE.md` with `proposed-global-CLAUDE.md`; add `terminal-roles.md` and `email-drafts.md` to `~/.claude/docs/global-rules/` (the moved sections, word for word) | ~12.0k per session start (~4.7% of input) | High for tokens; behavior unknown until the evals run | claude-config (Evan) | `cp ~/.claude/CLAUDE.md.bak-2026-12-20 ~/.claude/CLAUDE.md` (take the backup first) |
| 2 | Turn off the superpowers SessionStart injection (keep the plugin's skills) | ~1.4k per session + one fewer forced skill call | Medium | superpowers setting (Evan) | re-enable the plugin's hook in settings |
| 3 | Deny `Bash(gh pr merge *)` in worker lanes and `Bash(sudo *)` everywhere | 0 (hardens B1, B6) | High | claude-config, orca-lab | remove the two deny lines |
| 4 | Run the review eval: one fresh Sonnet reviewer + one verifier vs the `/cepa:review` roster, on PRs #64, #85, #92 and two clean PRs; then decide | up to ~10–15% of input if the single reviewer holds | Unknown | cepa | n/a (a test) |
| 5 | `/cepa:lfg` rounds 2–3: re-run only reviewers whose files the fix batch touched | part of #4's spend | Medium | cepa | revert the commit |
| 6 | `/cepa:task` build default: main-session build, one final review; subagents only for large independent units | part of 5.3% (`general-purpose`) | Medium | cepa | revert the commit |
| 7 | Fix the conflicts: worker_done body (Orca preamble vs global), "peek every turn" (cepa §12b rule 8 vs Orca), `watch-pr` (Orca Rules vs SOUL), P1 rule (`task.md` vs §4), SOUL contradictions | small; fewer conflicting reads | High | Orca, cepa, orca-lab | revert each edit |
| 8 | Problem-report sink + cepa `environment_problem` key + `agents_failed` in `/cepa:review` | 0 (adds) | Medium | Orca, cepa, orca-lab | revert |
| 9 | Worker time signal (start time, advisory budget, elapsed line) — test first | unknown | Low | Orca, claude-config | remove the hook and preamble line |
| 10 | Orca loads bot Rules lines only for connectors a bot has | up to ~3k per bot start | Low | Orca | Orca setting |
| 11 | Count-drift habit → CI script; caps → plain sentences in cepa; move autonomy §9f/§12 to references | small | Medium | cepa | revert |
