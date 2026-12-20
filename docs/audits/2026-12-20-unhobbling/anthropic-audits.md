# Anthropic's own audit commands

## Do they exist in Claude Code 2.1.347?

`claude update` was not run (the task said not to). Probe: `grep -a` over the 2.1.347 binary.

| Command | In 2.1.347? | Evidence | Used? |
|---|---|---|---|
| `/doctor prompt-audit` | yes | the `/doctor` help string reads `[prompt-audit [<path>]]`; the bundle holds `shared/prompt-audit.md` | not directly: `/doctor` is an interactive command. The same guide file runs through `/claude-api prompt-audit`, which works under `claude -p` |
| `/claude-api prompt-audit` | yes | `prompt-audit-*.md` in the bundled claude-api skill | yes, 3 runs |
| `/claude-api harness-audit` | yes | `harness-audit-*.md` in the bundle | yes, 1 run |

Every run: `claude -p`, `claude-sonnet-5-5` at high effort, `--permission-mode plan`, tools `Read Glob Grep`
only (no Bash, no edits), `--setting-sources project,local`, `--strict-mcp-config`, `--no-session-persistence`,
from this lane. Prompts are in `anthropic-audits/` (`p1.txt` to `p4.txt`).

| Run | Target | Cost (USD) | Turns | Output |
|---|---|---|---|---|
| prompt-audit | `~/.claude/CLAUDE.md` | 0.82 | 7 | `prompt-audit-global.md` |
| prompt-audit | tools-bot `SOUL.md` | 0.63 | 3 | summary below only (private text) |
| prompt-audit | cepa `review.md`, `task.md`, `autonomy/SKILL.md`, `CLAUDE.md` | 1.17 | 23 | `cepa-prompt.md` |
| harness-audit | `plugins/cepa` | 1.46 | 43 | `cepa-harness.md` |

The approved plan asked for runs "in a tools-bot home, a worker lane and the cepa repo". These ran from the lane
and named each file by path instead, so the audit read the same files without starting a session in a bot home.

## What they found (short)

- **Global CLAUDE.md:** "no high-confidence findings". Seven medium/low findings: the deploy rule's premise ("no
  blast radius beyond himself") contradicts the Opus rule for email and payouts; the repo-bot section reads as a
  diff against an older version; pinned model names and a cepa version go stale; an incident story sits inside a
  rule; three capitalised words; brevity stated as a prohibition; role-specific text loads in every session. On
  that last one it said: length alone is not a defect, so no change "unless load cost matters to you".
- **tools-bot SOUL.md:** mostly sound; the Never list, merge steps and the `Needed from you:` format carry reasons.
  Findings: the main-checkout rule contradicts the punch-list commit rule; "one live worker per lane" vs "a busy
  lane may get its own chat"; "no lanes yet" is stale; two hand-over and ask-wording items. (Paraphrased; the
  file is private.)
- **cepa prompts:** a real safety contradiction (`task.md` "P1: fix immediately, no questions asked" vs autonomy
  §4's human gate for judgment and compliance P1s); unsourced counts in `review.md` that this repo's own
  absence-claim rule forbids; a count claim in `CLAUDE.md` that is already wrong; maintainer-only text inside the
  shipped autonomy skill; the Orca adapter is about half of the skill.
- **cepa harness:** reader subagents have no way to report a broken environment (F1); `/cepa:review` never writes
  `agents_failed`, so a crashed reviewer reads as a clean pass (F2); the 3,234-line autonomy skill (F3); the full
  review roster re-dispatched on every `/cepa:lfg` round, with "when in doubt, dispatch" (F4); per-unit code-quality
  reviewer inside the build (F7); emphasis density in `lfg.md` (F8); no clock (F9).

## Where Anthropic's audit and ours differ

| Topic | Anthropic's audit | Ours | Why they differ |
|---|---|---|---|
| Length of the global CLAUDE.md | not a defect unless load cost matters | the biggest change we propose (about −11.6k tokens per session start) | it reads one file; we measured how often each section's session type runs (0 terminal coordinator sessions in December) and how much of the spend is start context |
| The autonomy skill's size (F3) | "likely cost driver", estimated ~140k tokens, assumed to load for every command | low priority | measured ~77.7k tokens, and it loaded 32 times in 2,560 sessions |
| Review roster (F4) | measure, then fold rounds 2–3 to touched files | measure first; it is 20% of input spend | agree on the action; we add the spend share |
| Conflicts across files | not seen (one file at a time) | Orca preamble vs global file on `worker_done` body and mail polling; Orca Rules vs SOUL on `watch-pr`; superpowers vs "Don't drift" | our inventory spans every file a session loads |
| Boundaries | keeps them, flags the P1 contradiction as a safety rule it will not edit | same | — |
| Problem-report path | found the subagent gap (F1, F2) | same, plus the Orca and bot level | — |
| Things it found that we missed | the deploy premise contradiction; three SOUL contradictions; the P1 contradiction in `task.md`; unsourced counts in `review.md` | adopted into `verdicts.md` (V13, S5, C8) | a careful single-file read catches wording conflicts our keyword pass cannot |
