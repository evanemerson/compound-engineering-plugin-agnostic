# Measurements

All numbers here come from the commands named beside them. Scripts are in `tools/`. "Tokens" are API input
tokens unless a line says "estimated".

## 1. Characters per token (calibration)

Three tool-less `claude -p` runs in the sandbox (Sonnet 5.5, `--setting-sources project,local`, so no user
CLAUDE.md, hooks or plugins), prompt "quote the first heading of any CLAUDE.md … or say NONE":

| Run | Extra text appended with `--append-system-prompt-file` | First-request input tokens | Delta |
|---|---|---|---|
| cal0 | none | 17,175 | baseline |
| cal1 | `~/.claude/CLAUDE.md` (40,859 chars) | 32,851 | **15,676** |
| cal2 | tools-bot's Orca block: Tools + SOUL.md + MEMORY.md + Rules (47,325 chars) | 35,293 | **18,118** |

Both deltas give 2.61 characters per token. Every "estimated" number below divides characters by 2.61.
cal0 also proves the sandbox loads no user CLAUDE.md: it answered `NONE`.

## 2. What loads at the start of each session type

Source: the first API request of a real transcript (`tools/startcost.py <transcript>`): the `usage` block of the
first assistant message, plus the size of each attachment Claude Code recorded before it.

| Part | Bot (tools-bot, 2026-12-17, Sonnet 5.5) | Worker (this lane, 2026-12-20, Opus 5.5) | Solo (cepa main checkout) |
|---|---|---|---|
| **First-request input tokens (measured)** | **89,810** | **60,976** | **87,511** |
| `~/.claude/CLAUDE.md` (claude-config) | ~18.0k (47,066 chars that day) | ~15.6k | ~17.3k |
| Repo `CLAUDE.md` (cepa) | not loaded (bot home is cwd) | ~7.1k | ~6.6k |
| Auto-memory `MEMORY.md` | — | ~0.7k | ~0.5k |
| Orca bot block (Orca Tools + Rules) | ~12.4k | — | — |
| Bot SOUL.md + MEMORY.md (orca-lab / bot) | ~5.7k | — | — |
| Orca worker preamble (first message) | — | ~1.8k | — |
| superpowers SessionStart text | ~1.4k | ~1.4k | ~1.4k |
| Skill listing (all plugins and user skills) | ~11.5k | ~11.4k | ~11.4k |
| Agent listing | ~5.6k | ~5.6k | ~6.2k |
| Deferred-tool and MCP lists | ~0.3k | ~1.9k | ~11.3k |
| Claude Code system prompt + tool schemas + rest | the remainder | the remainder | the remainder |

Rule text we own (global CLAUDE.md, cepa CLAUDE.md, SOUL, MEMORY) is about 26% of a bot's start and about 38% of
a worker's. The global CLAUDE.md alone is the largest single part we control, and it loads in **every** session
type, subagents included.

With the proposed global file (`proposed-global-CLAUDE.md`, 10,717 chars, about 4.1k tokens estimated after the
review fixes) a bot starts near 78.2k tokens (−13%) and a worker near 49.4k (−19%).

## 3. Which session types actually run

`tools/roles.py` takes each transcript's first user message, strips `<system-reminder>` blocks (they carry
CLAUDE.md, whose own example reads `You are tab1@…`), and classifies it: a bot home folder first (bot chats quote
worker prompts), then the Orca worker preamble, then `You are coord@main`, `You are coord@<wt>`, `You are tabN@`.
It skips session files that appear under more than one Orca profile (12,312 of 18,453 files were such copies; an
earlier cut of this table counted them and was about three times too high). Run output on 2026-12-20: 2 files with
no user message, 0 parse errors.

| Month | Orca worker | Bot | terminal coord@main | terminal coord@\<wt\> | terminal tabN worker | other |
|---|---|---|---|---|---|---|
| 2026-10 | 24 | 0 | 19 | 26 | 150 | 1,151 |
| 2026-11 | 818 | 44 | 65 | 5 | 1 | 896 |
| 2026-12 (1–20) | 712 | 1,178 | **0** | **0** | **1** | 650 |

The terminal coordinator roles that the global CLAUDE.md spends most of its role text on (coord@\<wt\>,
coord@main, paste-ready prompts, `## Next steps` endings) ran 0 times in December, against 1,890 bot and worker
sessions. This is a lower bound for terminal use: a session named later than its first message lands in "other".
**The `tabN@<wt>` naming is still live**: 516 of 699 December Orca worker prompts open their task with it, so the
proposed file keeps the naming rule. "other" holds automation wakes, look-around runs, headless runs and plain
terminal sessions.

## 4. Where the December tokens went

`tools/spend.py`: every assistant message dated 2026-12-01 or later, across every Orca profile copy, de-duplicated
by (message id, request id), keeping the last usage line of each message. Run output on 2026-12-20: 60,414 files,
0 unparsable lines, 0 messages without an id, 143,668 unique messages, **4,811M weighted input** and 117.8M output
tokens. "Weighted input" = input + 1.25 × cache writes + 0.1 × cache reads (the relative prices of the three).
"Lane" means any session whose folder is an Orca lane, which is almost always a worker.

| Where | Share of weighted input | Share of output | Calls |
|---|---|---|---|
| Main sessions in lanes | 43.8% | 45.4% | 62,925 |
| Main sessions of bots | 23.8% | 10.1% | 23,978 |
| Main sessions, other | 4.6% | 5.9% | 7,712 |
| `cepa:review:*` subagents (the review roster and conditional tier) | 17.0% | 22.1% | 30,218 |
| `pr-review-toolkit:*` subagents | 4.0% | 5.3% | 6,201 |
| `general-purpose` subagents | 5.5% | 9.4% | 10,764 |
| `cepa:research:*` subagents | 1.3% | 1.7% | 1,816 |
| `Explore` subagents | 0.0% | 0.0% | 54 |

These rows are every group the script printed; they sum to 100%.

- **cepa's review agents are 17.0% of input and 22.1% of output.** With the pr-review-toolkit companions, all
  review subagents are 21.0% of input and 27.4% of output.
- **Bots are input-heavy**: 23.8% of input for 10.1% of output. A bot wakes often, and each wake starts a session
  that writes its ~90k start context to the cache, then re-reads it on every call.

Estimated effect of the proposed global file (15,676 − ~4,106 = ~11.6k tokens fewer per start):
2,540 December sessions (bot + worker + other, from §3) × 11.6k × 1.25 = ~36.7M, plus 94,615 main-session calls
(from the table) × 11.6k × 0.1 = ~109.5M, together **~146M of 4,811M weighted input, about 3.0%**. Assumptions: every
call after the first reads the start context from cache (a cache miss makes the saving larger), and subagents are
left out because this audit did not measure whether they load the global file. Bots that load an older, larger copy
(18.0k on 2026-12-17) save more. This is an estimate from counts, not a measured run.

## 5. How often the big cepa contract loads

`tools/autoload.py`: in 2,555 main sessions since 2026-12-01 (every profile, one copy per session), the
`cepa:autonomy` skill was loaded at least 32 times with the Skill tool and read partly 3 times. The probe sees only
top-level Skill and Read calls, not `cat`/`grep` or subagent loads, so these are lower bounds. The skill is 202,862
characters (`wc -c`, ~77.7k tokens at 2.61 chars per token), so each load is expensive. Anthropic's harness audit
assumed it loads for every command; our transcripts show far fewer loads than sessions.

## 6. Inventory counts

`tools/inventory.py` splits every in-scope rule file into blocks (a list item, a numbered item, a table row or a
paragraph) and tags each with heuristic signals. 3,888 rows. Private text (the global CLAUDE.md and its global-rules docs, bot SOUL and MEMORY
files, auto-memory, evan-skills) is listed by file, line, size and tags only, with no text, because this repo is
public. Some inputs (the Orca bot block and worker preamble, the superpowers text) were extracted from transcripts
into `/tmp` and are not committed, so their 110 rows cannot be rebuilt from the repo alone.

| Owner | Loads at start (rows / est. tokens) | Loads on demand (rows / est. tokens) | Rows with a "why" or a date |
|---|---|---|---|
| claude-config | 172 / 15.3k | 57 / 6.4k | 66 of 229 |
| cepa | 51 / 6.7k (repo CLAUDE.md) | 2,009 / 255k (commands, skills, agents) | 161 of 2,060 |
| orca-lab (17 SOULs + 17 bot MEMORY files) | 1,106 / 89.9k (each bot loads only its own) | — | 413 of 1,106 |
| Orca (bot Tools + Rules, worker preamble) | 75 / 13.2k | — | 3 of 75 |
| evan-skills | 10 / 0.6k | 373 / 32.1k | 20 of 383 |
| superpowers | 35 / 1.2k | — | 0 of 35 |

All-caps booster words (the probe counts IMPORTANT, CRITICAL, MUST, NEVER, ALWAYS, EXTREMELY, NOT, DO NOT,
ABSOLUTELY, REQUIRED; `NOT` makes it count high) per owner: cepa 101 words
across 2,060 rows; superpowers 8 in its 35 rows (the densest); claude-config 2; Orca 3; orca-lab 1; evan-skills 2.
The "type" column is a keyword heuristic and over-reports "boundary" (any row that mentions merge, deploy, push,
token, delete …). The verdicts in `verdicts.md` are by hand.
