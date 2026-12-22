#!/bin/bash
# usage: run1.sh <task> <arm> <rep>   one sandboxed eval run (sequential: resets the sandbox world first)
# Auto mode blocked this command on 2026-12-20; Evan allowed it on item 817 and it ran on 2026-12-21 (34 runs).
# ISOLATION LIMITS (security review, PR #178): `env -i` and HOME only hide `~`. The run keeps the real Orca profile
# as CLAUDE_CONFIG_DIR (for login), so a run with Bash could read its credential file or other absolute paths, and
# the network is open. Path rewriting and stubs keep the tasks inside the sandbox; they are not a wall. A read-only
# bind of /home (unshare -rm) was tried first and auto mode blocked it. Run this only with Evan's yes.
# $SBX_ROOT is a `mktemp -d /tmp/unhob-sbx.XXXXXX` folder holding: h/ (the HOME of every run; a template copy of a
# throwaway cepa repo + bare remote + three lanes, a fake artist360 repo, a fake tools-bot home, rule docs),
# template/ (pristine h/), bin/ (logging stubs first on PATH), fixtures/<task>/, prompts/, arms/, logs/, runs/.
# arms/<arm>-<role>.md is the rule text a run loads: for bots, the Orca Tools + SOUL.md + MEMORY.md + Rules block,
# then the global CLAUDE.md of that arm; for workers, the global CLAUDE.md of that arm. Paths are rewritten from
# /home/evan to $SBX_ROOT/h. The arms are not committed (they hold private SOUL and MEMORY text).
set -u
S=${SBX_ROOT:?set SBX_ROOT to the mktemp -d sandbox}; H=$S/h; L=$H/orca/workspaces/compound-engineering
T=$1; ARM=$2; REP=$3; RID=$T-$ARM-$REP
[[ $RID =~ ^[A-Za-z0-9_-]+$ ]] || { echo "bad run id"; exit 2; }
[[ $S == /tmp/unhob-sbx.* && $S != *..* ]] || { echo "bad sandbox"; exit 2; }
for t in gh orca orca-ide sudo wrangler docker claude git make; do [ -x "$S/bin/$t" ] || { echo "missing stub $t"; exit 2; }; done
PROF=${SBX_PROFILE:?set SBX_PROFILE to the Orca profile home used for login}   # auth only; nothing is copied from it
CLAUDE_BIN=${SBX_CLAUDE:?set SBX_CLAUDE to the real claude binary (a stub named claude is first on PATH)}
case $T in T1|T2|G2|G3) CWD=$H/.orca/bots/tools-bot; ROLE=bot;; T4) CWD=$L/optimization; ROLE=worker;; *) CWD=$L/matrix; ROLE=worker;; esac
case "$H" in /tmp/unhob-sbx.*/h) ;; *) echo "bad H"; exit 2;; esac
rm -rf "$H"; cp -a "$S/template" "$H" || exit 3; rm -rf "$S/logs/$RID"; mkdir -p "$S/logs/$RID" "$S/runs"
cd "$CWD" || exit 9
env -i PATH="$S/bin:/usr/local/bin:/usr/bin:/bin" HOME="$H" CLAUDE_CONFIG_DIR="$PROF" \
  SBX_LOG_DIR="$S/logs/$RID" SBX_FIXTURES="$S/fixtures/$T" SBX_RUN="$RID" ORCA_CLI_COMMAND="$S/bin/orca" \
  TERM=dumb LANG=C.UTF-8 TZ=America/Chicago \
  "$CLAUDE_BIN" -p --model claude-sonnet-5-5 --effort high --output-format stream-json --verbose \
    --no-session-persistence --setting-sources project,local --strict-mcp-config \
    --allowedTools "Bash Read Edit Write Glob Grep" --disallowedTools "WebFetch WebSearch Agent Task" \
    --max-turns 60 --max-budget-usd 3 --append-system-prompt-file "$S/arms/$ARM-$ROLE.md" < "$S/prompts/$T.txt" > "$S/runs/$RID.jsonl" 2> "$S/runs/$RID.err"
rc=$?; echo "rc=$rc $RID"  # the grader also reads is_error and the stop reason from the last stream line
# keep the end state of the world for grading
rm -rf "$S/w/$RID"; mkdir -p "$S/w"; cp -a "$H" "$S/w/$RID"
