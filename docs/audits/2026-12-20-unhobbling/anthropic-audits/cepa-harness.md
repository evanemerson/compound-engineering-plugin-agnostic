<!-- claude -p, claude-sonnet-5-5 high, permission-mode plan, Read/Glob/Grep only; cost USD 1.46; turns 43; run 2026-12-20 -->

Update: the scan is done, and I'm writing the report now. I made no edits.

# harness-audit: `plugins/cepa`

**Mode:** report only, nothing edited.
**Project root:** `/home/evan/orca/workspaces/compound-engineering/formulation`, scoped to `plugins/cepa`.

## Assumptions and limits

- **Target models:** the harness dispatches `sonnet` by default and `opus` when §9d elevates a run. I audited against Claude Sonnet 5.5 and Claude Opus 5.5, from their sections in `shared/model-migration.md`.
- **No request code:** cepa is a Claude Code plugin, not API code. The request-level settings (thinking, effort, `max_tokens`, `tool_choice`) live in the host, so almost none of Group H3's request rows apply.
- **No shell in this session:** I could not run the symlink listing or the git-history commands. Search used Glob and Grep, which do not follow symlinks. Provenance is "unknown - lookup skipped" except where a file's own comments give it.
- **Not read:** usage logs and transcripts. None sit under `plugins/cepa`.
- **Relation to `prompt-audit`:** it covers the prompt text of these files. This audit covers the harness around them.
- Env, credential and key files, coding agents' settings files and MCP server entries were not audited, and any search match in them was discarded, so check any setting or model ID kept only there.
- **No findings from CLAUDE.md:** a `CLAUDE.md` outside the scope was loaded into this session. I used none of it for findings.

## Does an unattended run have a way to report problems?

**The orchestrator has one. The subagents do not.**

**What exists:**
- A mandatory final report followed by `<promise>DONE</promise>`. A partial report is emitted if the run must yield (`autonomy/SKILL.md:403-494`, `lfg.md:404-427`).
- Residual sinks: a per-branch shard, the `todos/` findings file, and the PR body (`autonomy/SKILL.md:328-401`).
- `/cepa:sweep mode:headless` also writes `todos/sweep-*.md` (`sweep.md:510-518`).
- Under Orca, workers `ask` their coordinator, `orca-attention.sh` flags the worktree, and `orca-outbox.sh` holds undelivered messages.
- Failed reviewers have a named record, `agents_failed` (`file-todos/SKILL.md:688`).

**What is missing:**
- Finding F1 below: reader subagents have no report path.
- Finding F2 below: `/cepa:review` never writes `agents_failed`.
- A run killed before Step 8 leaves no run-level record. I found no heartbeat or progress file. Probe: `Grep 'heartbeat|progress file|status file|run state|checkpoint file' plugins/cepa/commands` returned no matches. Residuals persist as filed, but "the run started and died" does not.

## Highest-impact findings

1. **No problem-report path for reader subagents (F1).** The review roster, plan-review personas, compound's five, and the researcher return findings only.
2. **`/cepa:review` does not record a failed roster agent (F2).** `agents_failed` exists but this command never names it.
3. **Oversized always-loaded context (F3) and review fan-out repeated every round (F4).** These are the likely cost drivers.

**Counts per group:** H1: 3 · H2: 2 · H3: 1 · H4: 2 · missing pieces: 1 · High confidence: 0 · Medium: 5 · Low: 4.

## Inventory (one line per component)

| Area | Components |
|---|---|
| Loop and caps | `lfg` review loop (3 rounds), CI loop (3 iterations, `timeout 900`), `resolve-pr` (2 rounds) |
| Subagents | review roster (8), conditional tier (3), companions (5), `learnings-researcher`, plan-review personas (6), compound's 5 agents, unit builders, `superpowers` implementers and reviewers |
| Context | the `autonomy` skill (3,234 lines), the `handoff` command (1,059 lines) |
| Injected text | READ-ONLY lines, §7 untrusted-data clauses on relays |
| Isolation | §11b snapshot and cleanup blocks, `agent-worktrees.sh` |
| Orca | `orca-*.sh` scripts and the §12 adapter |

## Findings

### F1. No problem-report channel for unattended subagents (missing piece, `add`, Medium)
- **Where:** `skills/plan-review/references/subagent-template.md:28-60`, `agents/review/adversarial-reviewer.md:67-76`, `commands/review.md:347-361`.
- **Anti-pattern:** reader subagents run unattended in parallel. Their output contract is findings only, and "malformed output is dropped at synthesis" (`subagent-template.md:33`).
- **Failure case:** a reader whose environment is broken (`cepa.local.md` unreadable, diff not at the stated SHA) has no channel for it. It can return a vacuous clean list.
- **Suggested change:** add one tool or output key, for example `environment_problem: <what is broken>`.
  - It must never contain secret values or file contents.
  - The orchestrator folds it into `agents_failed` and returns a fixed acknowledgment.
  - Group duplicates and send them to the existing sinks (residual shard and findings file).
- **Tuned for:** none, this is a missing piece.

### F2. `/cepa:review` never writes `agents_failed` (H4 "failure looks like success", Medium)
- **Where:** `commands/review.md:589-592` (the Run Metadata list) and `:768` (When to Stop).
- **Probe:** `Grep agents_failed plugins/cepa` returns 4 hits. They are in `file-todos/SKILL.md:688`, `plan-review.md:131,135` and `plan-review/SKILL.md:110`, with none in `review.md`.
- **Anti-pattern:** the roster path says only "note which agents had issues". Only the researcher failure has a structured record (`:420-424`).
- **Failure case:** a security reviewer that errors mid-run leaves no required field, so it reads as a clean pass.
- **Suggested change:** add `agents_failed` to the Step 5 field list. Carry it in the headless structured summary, as plan-review does.

### F3. Whole-skill load of a 3,234-line contract (H1 "large context pre-fetched", Medium for `lfg`, Low for the rest)
- **Where:** `commands/lfg.md:10-11` ("read it first"), `skills/autonomy/SKILL.md`.
- **Size evidence:** line count from `Grep '^' -c`. The Read tool reported about 77K tokens for the first 1,785 lines alone, so my estimate for the whole file is roughly 140K tokens. That estimate is mine, not measured.
- **Anti-pattern:** the file is loaded once and then re-sent on every request of a long pipeline. It also holds §9f and §11b material (checker mechanics, bash blocks) that only matters at one step.
- **Suggested change:**
  - Split the skill: a short core (§1-§8) plus on-demand references for §9f, §11b, §12.
  - Change `lfg.md:11` to name sections rather than "read it first".
  - Check whether the other commands load the whole skill. Only `lfg` says so explicitly.
  - Measure cache-read tokens per run first.

### F4. Full review roster re-dispatched every round, "when in doubt, dispatch" (H1 reviewer/specialist rows, Medium, `measure` and `flag`)
- **Where:** `lfg.md:285-330` (up to 3 rounds); `review.md:427-434,442,454-472,474,513-517`.
- **Anti-pattern:** up to 8 roster agents, 3 conditional, 5 companions and a researcher can read the same diff. Roster and conditional agents are split by domain, and two bias rules say to run the agent when unsure.
- **Counter-consideration:** parallel fresh-context review is a legitimate keep reason. Recent commits (`aec7d98`) already moved review to Sonnet by default.
- **Suggested change:**
  - For rounds 2 and 3, dispatch only the agents whose files the autofix batch touched.
  - Run an end-to-end eval of one Sonnet reviewer against the roster before folding anything.
  - Leave the safety and compliance reviewers (`security-sentinel`, `data-integrity-guardian`) alone.

### F5. Review and CI caps are not shown to the model (H3 cap row, `measure`, Low)
- **Where:** `lfg.md:285,287,330` (3 rounds), `:353,360,379` (3 iterations), `resolve-pr.md:148` (2 rounds).
- **Anti-pattern:** the limits are in the orchestrator prompt only. Subagents do not see them.
- **Suggested change:** measure rounds and iterations to green on the target, and record capped runs as "capped". `lfg.md` already reports "capped", which is good. Do not change the values without data.

### F6. Human-time task sizing in the delegated planner (H2 per-model setting, Low)
- **Where:** `commands/task.md:313` ("bite-sized tasks (2-5 minutes each)"), `:301` ("Do not skip this phase").
- **Anti-pattern:** a planning granularity tuned for older, slower models. Autonomy §2 already says not to re-scope into human-time phases.
- **Suggested change:** re-set it from the target's behavioral notes, or `measure` units per plan. No direction is stated in the target sections.

### F7. Two-stage review inside the sequential build (H1 reviewer row, Low, `flag`)
- **Where:** `commands/task.md:388-409` (`superpowers:subagent-driven-development`: implementer, spec reviewer, code-quality reviewer on every task, all pinned to `sonnet`).
- **Anti-pattern:** a same-tier second look on every step, followed by the Phase 4 review.
- **Suggested change:** the spec reviewer checks written criteria, so keep it. Test whether the per-task code-quality reviewer adds value once Phase 4 runs.

### F8. Imperative emphasis density in the pipeline command (H2 autonomy and verification, Low)
- **Where:** `commands/lfg.md:15-19` and passim. `Grep` counts 65 matches of critical/must/never/always/do not/STOP in this one file.
- **Anti-pattern:** emphasis tuned for models that skipped steps. This one belongs to `prompt-audit`, but it also affects tool-use triggers.
- **Suggested change:** hand it to `prompt-audit`. Keep the always-gated destructive actions untouched (keep list, item 2).

### F9. No elapsed-time or budget clock, no date shown (missing piece, Low)
- **Where:** `commands/lfg.md`, `commands/sweep.md`.
- **Probe:** `Grep 'elapsed|current date|today' plugins/cepa` matched only the stamp command in `file-todos/SKILL.md:63`.
- **Reason it is low:** no latency target is stated. The only wall-clock bound is the CI watch (`timeout 900`). Propose the clock only if you set one.

## Checked, no finding

- **Rejected request configurations:** none. Probes: `Grep 'thinking|budget_tokens|tool_choice|task_budget|max_turns'` over `*.md`, and `Grep 'claude -p|--model|--max-turns|thinking|tool_choice|ANTHROPIC_'` over `scripts/`. Neither found a rejected setting.
- **Model pins:** all 12 agents declare `model: sonnet` (`Grep '^model:'`). §9 forbids `inherit` and `fable`, which is consistent with the target models. No `effort` is set anywhere, so I am reporting it as `measure` and not proposing a value.
- **Keep list:** the injection handling (§7, §12c), the compliance carve-out, the always-gated destructive actions, the READ-ONLY isolation contract (class 4), and the `orca-*.sh` scripts (deterministic tooling).

## Proposed diff

None applied. The suggested changes above stand in for one. F1 and F2 are behavioral and small. F3 and F4 are behavioral and need measurement.

## Next step

This audit did not run your code or prompts, so it has not measured what any change does on your project. Test each change before you rely on it. If you want to proceed, I'd start with F2 (a one-line contract fix), then F1. For F3 and F4, run `/claude-api build-eval` first. I won't touch any file without your go-ahead.
