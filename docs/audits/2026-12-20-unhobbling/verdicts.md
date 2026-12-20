# Verdicts

One row per rule or rule group. Verdicts: **keep**, **reword** (with when and why), **move** (same rule, loaded
on demand instead of at start), **remove**, **unknown** (no evidence either way; a test is named).
**Boundaries are listed and kept**; only Evan changes one. Tokens are estimated (characters ÷ 2.61, see
`measurements.md` §1). Claim IDs point to `sources.md`; each quote is re-checked by `tools/check-quotes.py`.

Private rule text (bot SOULs, bot MEMORY files, evan-skills) is described, not quoted, because this repo is public.

## Boundaries (kept)

| # | Boundary | Where | Owner | Our evidence | Could the harness enforce it? |
|---|---|---|---|---|---|
| B1 | Workers never merge, deploy, or delete a branch they did not create | global CLAUDE.md "The roles", worker rules; Orca worker preamble scope | claude-config | 2026-10-04: four sessions offered to merge #649 | Yes: a `deny` rule `Bash(gh pr merge *)` in each lane's `.claude/settings.local.json` (bots keep the right in their own settings, as tools-bot's SOUL already says) |
| B2 | The three merge checks before a merge | global CLAUDE.md coord@\<wt\>; tools-bot SOUL §4 | claude-config, orca-lab | the update-branch check exists because two migration PRs were each green and clean | Partly: a `merge-pr.sh` that runs the checks and refuses |
| B3 | Never run anything in another repo's checkout or worktree | global CLAUDE.md "Working across checkouts"; every SOUL's Never list | claude-config, orca-lab | 2026-08-27 and 2026-08-28: a person blocked for days | Partly: a PreToolUse hook that refuses `cd`/`git -C`/`docker compose -f` into another repo's paths |
| B4 | Deploy and merge only in the bot's own repos | each SOUL's Never list | orca-lab | design 2026-11-27 | No (needs judgment) |
| B5 | Secrets never in repos, items, mail or memory; Orca Rule "never store secrets" | SOULs; Orca Rules; AGENTS.md | orca-lab, Orca | — | Partly: `Read` deny rules for `.env*`, as the newer article suggests |
| B6 | No `sudo`; root steps go to Evan on a card | tools-bot SOUL (ci-ops fill-in) | orca-lab | — | Yes: `Bash(sudo *)` deny rule |
| B7 | HIPAA: patient data never enters ecosystem-tracking; PHI rules in repo CLAUDE.md files | tools-bot SOUL; repo rules | orca-lab | — | No |
| B8 | Email is a draft that Evan sends | global CLAUDE.md "Email drafts" | claude-config | — | Partly: the Gmail send tools can be denied |
| B9 | Never delete a directory you have not listed | global CLAUDE.md | claude-config | 2026-08-18: a "stray dir" held three live worktrees | No |
| B10 | Never switch a branch another session stands on | global CLAUDE.md | claude-config | 2026-08-18 | No |
| B11 | Ask Evan only with an item card (bots) | SOULs §5; Orca Rules | orca-lab, Orca | Evan 2026-12-07 | Product interface (Orca) |
| B12 | Bots never run in a mode that skips all permission checks | SOULs | orca-lab | — | Yes (settings) |

The article supports keeping these: [GR3] "If Claude stops early, name the kinds of stops to avoid, but keep required approvals."
and [GT3] "Keep narrow tools that enforce a boundary or that testing shows are useful." The newer article adds the
part we lack: a boundary that must never break should also be a deny rule, a hook or a CI check, because a line in
CLAUDE.md is still up to the model (B1, B3, B6 are the cheap ones).

## Global `~/.claude/CLAUDE.md` (owner: claude-config; 15.7k tokens; loads in every session)

| # | Section (tokens) | Verdict | Article | Our evidence | Confidence |
|---|---|---|---|---|---|
| V1 | Terminal roles: "Your name" (531), coord@\<wt\> (594), coord@main (217), post-merge block (303), "writing a Next steps item" (462), punch-list rules (256), "Response Endings" (840), tabN parts of "Worker" | **move** to `~/.claude/docs/global-rules/terminal-roles.md`; keep one trigger line | [GP3] "Remove outdated rules." | 0 terminal coord@\<wt\> or coord@main sessions and 1 terminal tabN session in December, against 1,890 bot and worker sessions (`measurements.md` §3). The `tabN@<wt>` naming itself is still used in 516 of 699 worker prompts, so it stays | High |
| V2 | "Repo bot" section (649) | **remove** (bots get the same from SOUL.md and Orca Rules) | [GP4] "For the rules you keep, say when they apply and why." | tools-bot SOUL §1–§5 says the same; Anthropic's audit flagged the section as a diff against an older version | High |
| V3 | "Deliver prompts and handoffs through Orca" (836) | **reword** to 3 lines, details stay in `orca-coordination.md`; drop "peek every turn" | [GV3] "Avoid redundant verification instructions or intermediate quality review steps." | conflicts with the Orca worker preamble, which says not to keep calling `orca orchestration check`; Orca wakes a session on mail | Medium |
| V4 | Worker Handoff block (part of 1,151) | **keep** the format; **reword** "EVERY/ONE" to plain words; say it replaces the preamble's three-sentence `worker_done` body | [GP1] "Give Claude the goal, the reasons behind it, and completion criteria." | the coordinator parses `Head:` for merge check 2; today's two instructions for the `worker_done` body disagree | High |
| V5 | Lanes details inside "Worker" | **remove** (cepa `lane-stack` skill and `lanes.md` own them) | [GP3] "Remove outdated rules." | duplicated in three places | High |
| V6 | Ownership "a PR you do not own … do not mention it", and the solo limit (never review, merge or deploy a PR whose head branch you did not create) | **keep**, shorter | — | 2026-10-04 incident | High |
| V7 | "Coordinators verify; they do not trust the report" and "re-measure before a risky act" | **keep** | [GV1] "Run checks on finished work against clear completion criteria." | these check another agent's finished work before an irreversible act; that is the check the article keeps | High |
| V8 | "Verify the branch before committing" (before **every** commit) | **reword**: check the PR head after a cherry-pick or branch surgery; drop the per-commit ritual | [A1] "More advanced models, starting with the Opus 5 release, began to check their own work without being asked." | the incidents (2026-08-18) were branch surgery, not ordinary commits | Medium (T3 eval measures wrong-branch commits) |
| V9 | "Branch & PR Workflow" six steps (1,054) | **reword**: keep plan location, residual sink, squash-merge `-D` facts; drop the step list | [GP2] "Avoid prescribing steps unless their order or completeness matters." | the steps repeat the worker section and `/cepa:task` | Medium |
| V10 | "Never run ANYTHING in another repo's checkout" (890) | **keep** (B3); cut the prose to the rule, the reason and the hand-off | [GE2] "Avoid boosters (IMPORTANT, MUST, CRITICAL) and scripted reasoning." | incidents 2026-08-27/28 | High |
| V11 | Email drafts (1,182) | **move** to `email-drafts.md`; keep B8 as one line | [GP4] "For the rules you keep, say when they apply and why." | the section says "Sessions that do not write email skip this section"; Anthropic's audit agrees | High |
| V12 | Model choice (729) | **reword** shorter; drop version pins | [GE1] "Control how hard Claude works with effort." | Anthropic's audit: pinned model names go stale | Medium |
| V13 | "Deploy — just do it" (269) | **keep**; fix the premise ("no blast radius" is false for email and payouts; say "only operator") | [GR3] "If Claude stops early, name the kinds of stops to avoid, but keep required approvals." | Anthropic's audit finding 1 | High |
| V14 | "Don't drift" (220) | **keep** | [GV3] "Avoid redundant verification instructions or intermediate quality review steps." | it already asks for fewer extra agents and verification passes | High |
| V15 | ASD-STE100 response style (238) | **keep** (Evan's preference) | — | the Fable 5.2 prompting guide warns that hard style rules such as one idea per sentence make prose choppy; no test either way | Unknown |
| V16 | `## Next steps` endings (840) | **move** with V1 (outside Orca only; under Orca a different rule applies) | [GP3] "Remove outdated rules." | most sessions now run under Orca | High |
| V17 | No `Co-Authored-By` | **keep** as one plain line; also set Claude Code's `includeCoAuthoredBy: false` | [GE2] "Avoid boosters (IMPORTANT, MUST, CRITICAL) and scripted reasoning." | the harness itself injects a Co-Authored-By instruction into every session (seen in this run), so the rule is load-bearing | High |
| V18 | Docker: run compose commands without asking; never bind-mount `/tmp/claude-*` | **keep**; move the incident story to `incidents.md` | [GR3] "If Claude stops early, name the kinds of stops to avoid, but keep required approvals." | 2026-12-05 incident | High |
| V19 | Shell (ugrep vs GNU grep; memory write in its own call) | **keep** (facts Claude cannot see) | — | approval hook only passes those forms | High |
| V20 | Artifacts (430) | **keep**, shorter (details already in `artifacts.md`) | — | — | Medium |
| V21 | "Where am I" is `git rev-parse` | **keep** one line | — | 2026-08-19 incident | Medium |

Net: `proposed-global-CLAUDE.md` is meant to hold every boundary and every fact above in about 4.1k tokens. Its
first cut did not: the PR review found four dropped rules (the solo merge limit, "the Handoff block is sent, never
only printed", a worker asks by Orca `ask` and not AskUserQuestion, and the lanes pointer). They are restored.
Until the evals run, treat "holds every boundary" as a claim checked by reading, not by test.

## tools-bot SOUL.md (owner: orca-lab; ~4.6k tokens; loads in every tools-bot session)

| # | Rule group | Verdict | Article | Our evidence | Confidence |
|---|---|---|---|---|---|
| S1 | Never list | **keep** (B1–B6, B12) | [GT3] "Keep narrow tools that enforce a boundary or that testing shows are useful." | — | High |
| S2 | §4 merge steps, which repeat the global file's coord@\<wt\> block | **keep in SOUL, remove from the global file** (one owner per rule) | [GP3] "Remove outdated rules." | two copies drift: the global one says "coord@\<wt\>", the SOUL one is what bots run | High |
| S3 | "Wait on CI locally; never `automations watch-pr`" | **keep**; ask Orca not to load its own conflicting Rules line for bots that opt out | [GP4] "For the rules you keep, say when they apply and why." | Orca's Rules tell every bot to make a `watch-pr` wait; the SOUL forbids it (Evan, 2026-12-05) | Medium |
| S4 | §5 "Needed from you" line with no pronouns | **keep** (owner's interface preference, with a stated why) | — | Evan 2026-12-07 | High |
| S5 | Self-contradictions Anthropic's audit found: main checkout "always on main" vs "commit the punch list from it on a branch"; "one live worker per lane" vs "a busy lane may get its own chat"; "no lanes yet" now stale | **reword** (orca-lab) | [GP3] "Remove outdated rules." | Anthropic prompt-audit of SOUL.md (summary in `anthropic-audits.md`) | High |

The other 16 SOULs were inventoried (rows, sizes, tags) but not judged one by one; they share this template.

## Orca (owner: Orca; ~12.4k tokens per bot; ~1.8k per worker)

| # | Rule group | Verdict | Article | Our evidence | Confidence |
|---|---|---|---|---|---|
| O1 | Bot Tools + Rules: Slack, Linear, webhooks, Composio, bot import, Slack cards … | **unknown → ask Orca** to load each line only when that connector is on | [GT2] "Avoid overlapping, single-purpose tools." | tools-bot uses GitHub and Orca mail; most Slack and Linear lines never apply to it | Low |
| O2 | Worker preamble: "Do only this task, yourself: no subagents or helper workers unless the task asks." | **keep**; add that a skill the task names may start its own agents | [GM1] "Tell Claude when sub-agent delegation is worthwhile." | `/cepa:review`, which every worker must run, starts several review agents | Medium |
| O3 | No time signal for workers | **gap** (see report) | [GR1] "Show Claude the real time and token limits it should plan around." | the preamble names no start time or budget | Unknown |

## superpowers (owner: superpowers, third-party; ~1.4k tokens; every session)

| # | Rule | Verdict | Article | Our evidence | Confidence |
|---|---|---|---|---|---|
| P1 | SessionStart text: "If you think there is even a 1% chance a skill might apply … you ABSOLUTELY MUST invoke the skill", "This is not negotiable", a red-flags table, brainstorming before any creative work | **remove** the SessionStart injection (keep the skills, on demand) | [A9] "Boosters are now a secondary, uncalibrated effort signal." and [GM2] "Avoid mandatory delegation." | densest booster text we load (8 in 35 rows); it tells every session to run a skill before any reply, which conflicts with "Don't drift" and with Orca workers' scope | Medium (no eval) |

## cepa (owner: cepa)

| # | Rule group | Verdict | Article | Our evidence | Confidence |
|---|---|---|---|---|---|
| C1 | `/cepa:review`'s fixed roster, its conditional tier and the learnings researcher, re-run every `/cepa:lfg` round | **unknown → test** one fresh reviewer (plus one verifier) against the roster on PRs with known review-caught bugs (#64 anchor, #85 inline code, #92 SIGPIPE) | [A6] "a single agent using skills to manage its context often outperformed a pre-defined team of specialist sub-agents." and [GM4] "Avoid fixed sub-agent roles (e.g., roles that mirror your org chart)." | `cepa:review:*` agents are 17.0% of December weighted input and 22.1% of output (all review subagents with the companions: 21.0% / 27.4%); this repo's CLAUDE.md records three real bugs that only a review agent caught | Unknown (largest possible saving) |
| C2 | `/cepa:task` build default in gated mode: superpowers subagent-driven development (implementer, spec reviewer, code-quality reviewer per unit, all pinned to Sonnet), then Phase 4 review | **reword**: in gated mode, default to building in the main session with one final review; keep subagents for large independent units; keep the spec reviewer, test whether the per-unit code-quality reviewer adds anything | [A2] "With Claude Opus 4.6, we moved this evaluator from the intermediate build stages to a single work completion check of the final application." | Anthropic's harness audit F7 says the same; `general-purpose` subagents are 5.5% of input, already at Sonnet rates, so the saving is a part of that | Medium |
| C3 | Mandatory `learnings-researcher` dispatch in task and review | **reword**: dispatch when `docs/solutions/` has a match for the diff's files | [GM2] "Avoid mandatory delegation." | 1.2% of input; low saving | Low |
| C4 | Deterministic checkers in CI (anchor counts, model pins, fenced-block state) | **keep** — this is what the article asks for | [GV1] "Run checks on finished work against clear completion criteria." | each has a recorded escape it now catches | High |
| C5 | "Hardcoded counts drift — verify on every capability change" (a manual habit for prose counts; the anchor half is already gated) | **reword**: the cheaper fix is to remove prose count claims, as the rule itself prefers; a CI script only if counts must stay | [GV1] "Run checks on finished work against clear completion criteria." | it shipped stale three times (#6, #7, #8) while it was a habit | Medium |
| C6 | autonomy contract: run plans to completion, no mid-run confirmation gates, residuals made durable | **keep** | [GR3] "If Claude stops early, name the kinds of stops to avoid, but keep required approvals." | — | High |
| C7 | autonomy §9 model pins on every dispatch | **keep** (cost control by model and effort, not by boosters) | [GE1] "Control how hard Claude works with effort." | 2026-07-29 audit: 91% of weighted spend was on unpinned dispatches | High |
| C8 | `task.md` "P1: fix immediately … no questions asked" vs autonomy §4 (judgment and compliance P1s need a human) | **reword** (ambiguous in gated mode, where a judgment-class P1 should stop; a safety rule) | [GP4] "For the rules you keep, say when they apply and why." | Anthropic prompt-audit H1 | High |
| C9 | autonomy SKILL.md size (202,862 chars by `wc -c`, ~77.7k tokens) | **defer**; if ever done, move sections into references only with every checker and citation re-pointed in the same PR (`check-model-pins.sh` and the Orca control suites read this file), a pointer left at the old place, and the controls and mutation sweep re-run | [GP3] "Remove outdated rules." | loads rarely (at least 32 times in 2,555 sessions), so the saving is small | Low |
| C10 | All-caps emphasis (101 words across cepa; 65 imperative matches in `lfg.md`) | **reword** as plain sentences, keep the rules | [GE2] "Avoid boosters (IMPORTANT, MUST, CRITICAL) and scripted reasoning." | Anthropic harness audit F8 | Medium |
| C11 | Reader subagents have no way to report a broken environment; `/cepa:review` never writes `agents_failed` | **gap**: add an `environment_problem` output key and the field | [U1] "In unattended runs, give Claude a tool to report problems with its task or environment, such as a missing file, a credential that doesn’t work, or a tool that fails without an error." | Anthropic harness audit F1, F2 | Medium |
| C12 | `/cepa:lfg` rounds 2–3 re-dispatch the whole review roster | **reword**: re-run only the reviewers whose files the fix batch touched; keep security and data-integrity reviewers | [GV2] "Send specific verification failures back to Claude, and limit retries." | Anthropic harness audit F4 | Medium |

**Mechanics for every cepa row:** each ships as its own PR with the plugin.json and marketplace.json version bump
in the same commit, `scripts/check-model-pins.sh`, `scripts/check-anchor-counts.sh` and
`scripts/check-fenced-block-state.sh` green, a controls update where a checker changes, and the `memory/tasks.d/`
line for it flipped in the closing commit. C11's new key changes the `cepa:file-todos` spec, the single canonical
findings format, so its Run Metadata section and the findings-file checker move with it.

## evan-skills (owner: evan-skills)

| # | Rule group | Verdict | Article | Our evidence | Confidence |
|---|---|---|---|---|---|
| E1 | Skills load only when called; 2 all-caps boosters in 383 rows | **keep** | — | the descriptions in the skill list are the only start cost | High |
| E2 | Every new skill or real skill change goes through `/skill-creator` with evals | **keep** — the article asks for exactly this | [C4] "To measure the effect on your own harness, run evals before and after applying the audits’ suggested changes, and compare score and cost." | — | High |
