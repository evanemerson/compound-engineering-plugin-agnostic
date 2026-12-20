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

With the proposed global file (`proposed-global-CLAUDE.md`, about 3.6k tokens estimated) a bot starts near 77.7k
tokens (−13%) and a worker near 48.9k (−20%).

## 3. Which session types actually run

`tools/roles.py` classifies every transcript by its first user message (Orca worker preamble; a `coord@`/`tabN@`
name in the first line; a bot home folder; else other):

| Month | Orca worker | Bot | terminal coord@main | terminal coord@\<wt\> | terminal tabN worker | other |
|---|---|---|---|---|---|---|
| 2026-10 | 72 | 0 | 129 | 66 | 444 | 3,408 |
| 2026-11 | 2,454 | 132 | 192 | 15 | 12 | 2,691 |
| 2026-12 (1–20) | 2,133 | 3,534 | 3 | **0** | **0** | 1,962 |

The terminal roles that about 4.5k tokens of the global CLAUDE.md describe (`Your name`, coord@\<wt\>, coord@main,
paste-ready prompts, `## Next steps` endings, tabN numbering) ran 3 times in December, against 5,667 bot and
worker sessions. "other" holds automation wakes, look-around runs, headless runs and plain terminal sessions; it
is not split further.

## 4. Where the December tokens went

`tools/spend.py`: every assistant message in transcripts modified since 2026-12-01, de-duplicated by message id.
"Weighted input" = input + 1.25 × cache writes + 0.1 × cache reads (the relative prices of the three). Shares are
the useful number; absolute totals may double-count where two Orca profiles hold copies of one session.

| Where | Share of weighted input | Share of output |
|---|---|---|
| Main sessions in lanes (workers) | 42.1% | 44.5% |
| Main sessions of bots | 23.1% | 10.0% |
| Main sessions, other | 8.3% | 8.1% |
| `cepa:review:*` subagents (the review roster) | 16.2% | 21.4% |
| `pr-review-toolkit:*` subagents | 3.8% | 5.2% |
| `general-purpose` subagents | 5.3% | 9.2% |
| `cepa:research:*` subagents | 1.2% | 1.6% |

Two things stand out:

- **Review subagents are about a fifth of all input spend** (20.0%) and a quarter of output (26.6%).
- **Bots are input-heavy**: 23% of input for 10% of output. A bot wakes often, and each wake starts a session
  that writes its ~90k start context to the cache, then re-reads it on every call.

Estimated effect of the proposed global file (saves ~12.0k tokens per start): 7,629 new sessions × 12.0k × 1.25,
plus 98,877 main-session calls × 12.0k × 0.1, is about 234M weighted tokens, or **about 4.7% of all weighted input
for December 1–20**. Subagents also load the global file, so the real saving is somewhat higher. This is an
estimate from counts, not a measured run.

## 5. How often the big cepa contract loads

`tools/autoload.py`: in 2,560 main sessions since 2026-12-01 (one profile), the `cepa:autonomy` skill was loaded
32 times with the Skill tool and read partly 3 times. The skill is 202,862 characters (~77.7k tokens estimated),
so each load is expensive, but it is rare. Anthropic's harness audit guessed it loads for every command; our
transcripts say it does not.

## 6. Inventory counts

`tools/inventory.py` splits every in-scope rule file into blocks (a list item, a numbered item, a table row or a
paragraph) and tags each with heuristic signals. 3,888 rows. Private text (bot SOUL and MEMORY files, auto-memory,
evan-skills) is listed by file, line, size and tags only, with no text, because this repo is public.

| Owner | Loads at start (rows / est. tokens) | Loads on demand (rows / est. tokens) | Rows with a "why" or a date |
|---|---|---|---|
| claude-config | 172 / 15.3k | 57 / 6.4k | 66 of 229 |
| cepa | 51 / 6.7k (repo CLAUDE.md) | 2,009 / 255k (commands, skills, agents) | 161 of 2,060 |
| orca-lab (17 SOULs + 17 bot MEMORY files) | 1,106 / 89.9k (each bot loads only its own) | — | 413 of 1,106 |
| Orca (bot Tools + Rules, worker preamble) | 75 / 13.2k | — | 3 of 75 |
| evan-skills | 10 / 0.6k | 373 / 32.1k | 20 of 383 |
| superpowers | 35 / 1.2k | — | 0 of 35 |

All-caps boosters (IMPORTANT, MUST, NEVER, ALWAYS, CRITICAL, EXTREMELY, ABSOLUTELY) per owner: cepa 101 words
across 2,060 rows; superpowers 8 in its 35 rows (the densest); claude-config 2; Orca 3; orca-lab 1; evan-skills 2.
The "type" column is a keyword heuristic and over-reports "boundary" (any row that mentions merge, deploy, push,
token, delete …). The verdicts in `verdicts.md` are by hand.
