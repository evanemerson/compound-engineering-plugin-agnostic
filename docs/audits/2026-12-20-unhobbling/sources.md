# Sources and claims

## The article

- Title: "Unhobbling agent harnesses". Subtitle: "Common anti-patterns to avoid."
- Author: Lance Martin (Member of Technical Staff). Published 2026-12-08 on claude.dev (Anthropic's blog).
- Read from the markdown source `https://claude.dev/blog/unhobbling-agent-harnesses.md` on 2026-12-20
  (19,850 bytes, read in full).
- Quotes below are copied word for word from that file. Markdown link syntax, emphasis and code markers, and the `\` before
  `~` are dropped; nothing else is changed. `scripts` in this folder: `tools/check-quotes.py` re-checks every
  quoted string in the report and in this file against the article text.

## Pages it cites, and what this audit used

| Page | Fetched | Used for |
|---|---|---|
| claude.dev "Rethinking Claude Code best practices" (Lydia Hallie, 2026-12-16; asked for by Evan, newer than the article) | yes, in full | where rules should live (deny rules, hooks, CI); what to remove from CLAUDE.md |
| claude.dev "The new rules of context engineering for Claude 5 generation models" | yes | the 80% system-prompt removal; progressive disclosure; conflicting instructions |
| platform docs "Prompting Claude Opus 5" (task scope and over-verification; controlling subagent spawning) | yes | verification rituals; delegation guidance |
| platform docs "Prompting Claude Opus 5.5" (unattended runs; time signals for multi-agent harnesses) | yes | time-signal gap; stop types |
| platform docs "Prompting Claude Fable 5.2" (finish the whole task; keep caution from piling up; review prompts for earlier models) | yes | absolute "never" rules; style rules; delegation lines |
| platform docs "Prompting best practices" | yes | background only |
| claude.dev "How the Claude Code team thinks about verification" | yes | checks on finished work |
| claude.dev "Seeing like an agent" | yes | narrow tools |
| claude.dev "Safely scaling multi-agent teams with Claude Fable 5.2" | yes | background only (FLT example) |
| claude.com "Building agents: when to fold subagents into your main agent loop" | yes (HTML) | background only |
| code.claude.com `/goal` docs | yes | background only |
| anthropic.com engineering posts (effective harnesses, harness design for long-running apps, think tool, building effective agents), FLT research post, effort docs, extended-thinking docs, Opus 5.5 migration guide, workflow-runs docs, the claude-api skill on GitHub | not fetched | the article's own summary of them is enough for the claims below; no verdict rests on them |

Only the article is quoted. Other pages are paraphrased and named.

## Claims (numbered; each with an exact quote)

**Thesis**

- **C1.** "as Claude gets more capable, it’s important to get out of Claude’s way by removing structure that is no longer helpful"
- **C2.** "We’ve found these guidelines to be generally useful, but they may not apply to every harness."
- **C3.** "We planted these patterns ourselves, so treat this as illustrative."
- **C4.** "To measure the effect on your own harness, run evals before and after applying the audits’ suggested changes, and compare score and cost."

**The nine anti-patterns**

- **A1 Verification rituals.** "More advanced models, starting with the Opus 5 release, began to check their own work without being asked."
- **A2 Redundant review steps.** "With Claude Opus 4.6, we moved this evaluator from the intermediate build stages to a single work completion check of the final application."
- **A3 Reasoning scaffolds.** "instructions that ask Claude to write out its reasoning may even cause a request to be declined."
- **A4 Fixed process guidance.** "including many fixed rules, with no measurable loss on coding evaluations. The change moved judgment from the prompt to Claude." Also: "That rule was decided in advance, so it could be wrong for a codebase with detailed docstrings."
- **A5 Narrow tools.** "More capable models can make better use of general tools, which often pair a simple interface Claude understands well with a wide range of uses."
- **A6 Mis-calibrated sub-agents.** "a single agent using skills to manage its context often outperformed a pre-defined team of specialist sub-agents." Also: "The specialist ran its own lookups, and Claude often looked up the same order anyway"
- **A7 Undersized token budgets.** "When a budget is too small for the task, Claude may stop before the work is done."
- **A8 No sense of time.** "Without a clock that shows elapsed time against that limit, Claude can misjudge how long it has worked."
- **A9 Boosters.** "Boosters are now a secondary, uncalibrated effort signal."

**The guidance list (each bullet word for word)**

- **GV1** "Run checks on finished work against clear completion criteria."
- **GV2** "Send specific verification failures back to Claude, and limit retries."
- **GV3** "Avoid redundant verification instructions or intermediate quality review steps."
- **GE1** "Control how hard Claude works with effort."
- **GE2** "Avoid boosters (IMPORTANT, MUST, CRITICAL) and scripted reasoning."
- **GE3** "If work looks shallow, try higher effort before adding instructions."
- **GP1** "Give Claude the goal, the reasons behind it, and completion criteria."
- **GP2** "Avoid prescribing steps unless their order or completeness matters."
- **GP3** "Remove outdated rules."
- **GP4** "For the rules you keep, say when they apply and why."
- **GT1** "Give Claude general tools with simple interfaces (e.g., shell or SQL)."
- **GT2** "Avoid overlapping, single-purpose tools."
- **GT3** "Keep narrow tools that enforce a boundary or that testing shows are useful."
- **GM1** "Tell Claude when sub-agent delegation is worthwhile."
- **GM2** "Avoid mandatory delegation."
- **GM3** "Let Claude divide work by the context each part needs."
- **GM4** "Avoid fixed sub-agent roles (e.g., roles that mirror your org chart)."
- **GR1** "Show Claude the real time and token limits it should plan around."
- **GR2** "Say whether to finish quickly or use the resources available."
- **GR3** "If Claude stops early, name the kinds of stops to avoid, but keep required approvals."
- **GR4** "Avoid resource limits that are too small for the task, but keep hard limits as backstops."

**Unattended runs and the audit commands**

- **U1** "In unattended runs, give Claude a tool to report problems with its task or environment, such as a missing file, a credential that doesn’t work, or a tool that fails without an error."
- **U2** "If your project keeps the reports, the audit uses them as evidence."
- **U3** "To audit your Claude Code instructions, such as CLAUDE.md and skills, update in your terminal, run this in a session:" (followed by `claude update` and `/doctor prompt-audit`)

## What the newer article adds (paraphrased, not quoted)

"Rethinking Claude Code best practices" (2026-12-16) moves the hard rules out of the prompt: a rule that must
never break belongs in a deny rule, a hook or a CI check, because a never/always line in CLAUDE.md is still up to
the model. Its test for whether something needs a rule at all is whether a single mistake can be taken back. It
lists what to remove from CLAUDE.md (folder descriptions, "think hard", all-caps IMPORTANT/MUST, step lists, fixes
for old-model mistakes, anything a tool can check) and says to keep only what Claude cannot see from the code.
It also splits a PR into three jobs: a fresh agent finds problems, the working agent fixes them, and rules written
before the PR decide the merge.
