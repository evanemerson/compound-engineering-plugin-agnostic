#!/usr/bin/env bash
# cepa Orca re-bind — moves a coordinator's Run to this terminal after a
# restart, and proves it moved (punch-list L45). `cepa:autonomy` §12b rule 2
# owns WHEN a coordinator runs it (its first turn, and on rule 8's `unbound`
# alert); this script owns HOW the re-bind is done and counted.
#
# Why: a Run remembers the terminal that bound it. After the 2026-11-01
# reboot, `run-current` showed Run run_5682a0ed1455 with `coordinator_handle`
# = the dead pre-reboot terminal, so Orca's prompt for every `worker_done` and
# `ask` went to a terminal that no longer existed. `run-use --id <run>` moved
# it to the new terminal (`consumer_generation` 2 -> 3).
#
# `run-current` IS PER PANE (Orca 1.4.245, 2026-11-01, read only). From a
# worker's pane, `orca-ide orchestration run-current --json` returned
# `"run": null` (from /tmp too, and with ORCA_TERMINAL_HANDLE unset) while
# Run run_5682a0ed1455 existed, held by another pane; `run-current --from`
# with an invented handle returned `stable_pane_required`. So Orca names the
# caller by its pane, not by cwd or ORCA_TERMINAL_HANDLE, and a tab restored
# after a reboot keeps its pane: that is why L45's `run-current` showed the
# old Run with the dead handle. (An earlier probe that varied only cwd and
# the env var inside one pane read it as server-wide; it was wrong.) Still,
# a pane's Run that a dead terminal holds is never re-bound without a
# `run:` line: the operator's choice in #116 (punch-list L46).
#
# Usage: orca-rebind.sh  <stdin      (it takes no arguments)
#   stdin is FIELD lines only, inside the session's quoted heredoc
#   (`<<'CEPA_FIELDS'`), so no value is ever inside a quoted shell string:
#     cli: <cli>     §12a's printed `cli=` value, checked as orca-send.sh
#                    checks it.
#     run: <run id>  the session's named Run (`cepa:autonomy` §12b rule 2
#                    defines it), e.g. its prompt's `Orca Run:` line.
#                    `run_` then [A-Za-z0-9_] only. Without it nothing is
#                    re-bound.
#     confirm: <run id>  optional, and only beside an equal `run:`: the
#                    operator said this session coordinates that Run, after
#                    an ownership `ask`. It lifts that ask only; the
#                    live-holder check still runs.
#   A field line is `<name>: <value>`, each name at most once. An empty line
#   ends the fields; only empty lines may follow. Any other line is refused.
#
# What it does, in order:
#   1. `run-current`. With no `run:` field, it only reports: a Run bound here
#      is `ok` (it is the session's named Run), none is `ok`, and a Run bound
#      elsewhere or with no recorded holder asks. It never calls `run-use`.
#   2. With `run:`, `run-current` must report that same Run, or a
#      `confirm:` line must name it; otherwise it asks (#113 finding 12:
#      `run-show` has no repo or worktree field either, measured below).
#      From a chat, THE RESTARTED CHAT (below) is the one exception.
#   3. `run-show --id <run>` gives the holder and `consumer_generation`. A
#      Run held by this terminal is `ok`. A Run with no recorded holder
#      (THE NULL HOLDER, below) asks unless `confirm:` names it, even when
#      run-current agrees; confirmed, it skips step 4's terminal reads (there
#      is no terminal to look for) and goes on to step 4's recheck and step 5.
#      (From a chat, steps 3 to 5 do not run; THE CHAT says what does.)
#   4. The holder must be absent from `terminal list`. A Run held by a live
#      terminal is never taken: that is a live coordinator, and `run-use`
#      would take its Run away. Then `run-show` once more, right before
#      `run-use`: the holder and generation must still be step 3's, or it
#      asks. A session that re-bound the Run during the `terminal list` call
#      is then not taken (PR #116 review).
#   5. `run-use --id <run>`, then `run-show` again. It counts only when
#      `run-show` reports this terminal with `consumer_generation` exactly
#      one above step 3's. Two sessions that re-bind at once cannot both see
#      the same generation bound to themselves, so at most one prints `done`
#      (#113 finding 11). The re-read runs even when `run-use` failed, so a
#      `run-use` whose output was lost (the WSL interop error) but that took
#      effect counts.
#
# Prints one summary line, and on exit 1, 2 or 3 a second line,
# `Ending first line: Needed from you: …`. Exit codes:
#   0  `ORCA rebind: ok — …` (already bound, or nothing named; from a chat
#      also `ok — took <run> back: …`, THE RESTARTED CHAT) or
#      `ORCA rebind: done — <run> moved from <old> to this terminal`.
#   2  `ORCA rebind: retired — Run retired; create a new one: …` (punch-list
#      L92): `run-show` for the named Run answered `run_not_found`. Read in
#      step 3, and in step 2's ask branch when run-current reports no Run (a
#      Run Orca deleted is not an ownership question; one that run-current
#      contradicts may be a typo, so that still asks). §12b rule 2 says what
#      the session does next.
#   1  `ORCA rebind: ask — …`: no `run:` while run-current reports a Run
#      bound elsewhere or with no recorded holder, a `run:` Run that
#      run-current does not report and no `confirm:` names, a `run:` Run with
#      no recorded holder and no `confirm:`, a live holder, a holder that could not be checked,
#      or a Run that moved before `run-use`; from a chat, a named Run that
#      run-current does not report and that has a holder, an unread holder,
#      or another current Run beside it. Nothing was changed.
#   3  `ORCA rebind failed: …`: an Orca read failed, `run-use` did not move
#      the Run, or the generation did not rise by exactly 1. From a chat: the
#      run-current re-read after `run-use` failed, had an unknown shape, or
#      does not report the Run (THE RESTARTED CHAT). A mismatch after
#      `run-use` is reported here, never ignored.
#   4  `ORCA rebind refused: <reason>` — a field or the environment failed
#      its check (a session with neither a term_ handle nor a chat identity
#      included). No Orca call was made.
#
# ORCA 1.4.246 SHORT OUTPUT (punch-list L72). Measured on Orca 1.4.246 (WSL),
# 2026-11-02, read only, each read with and without `--full`. Without it,
# each of these `orchestration` reads prints a concise view: `run-list` rows hold only
# `id` and `objective`; `run-show` holds `runId`, `objective`, `removedWork`
# (no `run` object); `run-current` holds `runId`, `objective`; `worker-list`
# rows have no `projection`; `worker-show` has no `dispatch`, `worker` or
# `projection`; `inbox` rows name `from`/`to` (not `from_handle`/`to_handle`),
# cut the body to 200 chars, and carry no `thread_id` or `created_at`. With
# `--full` each prints the record this script reads. So every orchestration
# read here passes `--json --full`, and a reply in the short shape reads as
# a failed read (exit 3). `terminal`, `worktree` and `repo` reads have no `--full` flag
# on 1.4.246 and still print the full record. Whether an older Orca (1.4.245
# or before) accepts `--full` was not measured: none was at hand to run.
# No script here reads `check`. Its short form, message rows included, is
# measured in `cepa:autonomy` §12b rule 8 (punch-list L73).
#
# Measured on Orca 1.4.245 (WSL), 2026-11-01: `run-use --help`, `run-current
# --help`, `run-show --json` (result.run.{id, objective, coordinator_handle,
# consumer_generation, legacy, created_at, updated_at}: no repo or worktree
# field; re-measured for L46) and `terminal list --json` (result.terminals[].handle,
# totalCount, truncated, hostScope.omittedHostIds: a list with any omitted
# host reads as unknown, never as "gone"). An id Orca itself returns may also
# hold `-` (orca-health.sh accepts it too); a `run:` field may not. No throwaway Run was made to probe `run-use`:
# Orca 1.4.245 has no verb that closes a Run (`reset` clears every Run's
# state), so a probe Run could not be removed. The `run-use` result itself
# is not parsed: the re-read is the proof. `run-use --from <handle>` has no
# help text; `run-current` and `send` carry the same flag for the caller's
# own handle, so it is not read as a compare-and-swap and is not passed.
# `run-current` with a bound Run was not measurable from a worker (it
# returns `"run": null`), so the generation is read from `run-show`.
#
# THE NULL HOLDER (punch-list L99, L103 C3). Measured on Orca 1.4.272 (WSL),
# 2026-11-24, read only: `run-show --id run_2010992e1390 --json --full`
# returned `result.run.coordinator_handle: null` with `consumer_generation: 2`,
# and a `result.removedWork` key beside `result.run`; two other repos reported
# the same (sender-reported; the punch-list entry holds the outbox ids). Up to
# cepa 1.60.4 the reader required a `term_` handle, so this read as an unknown
# shape (exit 3). orca-lab measured on Orca 1.4.272 (sender report, not re-run
# here) that a chat or bot that runs `run-create` owns a Run whose run-show
# shows `coordinator_handle: null`. So null is read as "holder unknown": never
# as free and never as an unknown shape. It asks, and only the operator's
# `confirm:` line takes it (run-current's word is not enough). Extra keys such
# as `removedWork` are ignored; the reader keys only on `result.run`. What
# `removedWork` means was not measured. Messages print a null holder as
# `(no recorded holder)`.
#
# THE CHAT (punch-list L102 a, L103 C4). A Chat UI session or an Orca bot
# has no ORCA_TERMINAL_HANDLE. Up to 1.61.x this script refused it ("not a
# term_ handle") and a coordinator started there could not pass rule 2.
# orca-lab measured on Orca 1.4.272, 2026-11-27 (sender report, not re-run
# here; evanemerson/orca-lab docs/research/2026-11-27-chat-coordinator-probes.md
# P1): a chat's identity is ORCA_AGENT_SESSION_ID with
# ORCA_STRUCTURED_SESSION=1; its `run-current` reports `"run": null` until
# it runs `run-create`, then the new Run, whose `coordinator_handle` stays
# null. So with that identity and no terminal handle (orca-send.sh's rule) it
# runs in chat mode, after step 1's `run-current`:
#   - no `run:`, or `run:` equal to run-current's Run: none is `ok` (the chat
#     binds one with `run-create`), a null holder is `ok` (its own Run, as a
#     chat's reads), a `term_` holder asks;
#   - a `run:` that run-current does not report: `retired` when run-show
#     answers run_not_found; taken back (THE RESTARTED CHAT, below) when
#     run-current reports no Run and run-show finds the Run with no recorded
#     holder; else it asks. A run-current that reports a DIFFERENT Run asks
#     (a chat never leaves a Run it holds), except that a run-show answer of
#     run_not_found is still `retired`.
# It never calls `terminal list` or the recheck. `confirm:` lifts nothing in
# chat mode. THE NULL HOLDER's rule is unchanged: from a terminal, a
# null-holder Run is still taken only with `confirm:`. orca-lab measured on
# Orca 1.4.280, 2026-11-28 (sender report, not re-run here): run-current is
# per chat, and a second chat of the same bot reads `"run": null`, so a
# chat's run-current never reports another chat's Run.
#
# THE RESTARTED CHAT (punch-list L114). orca-lab measured on Orca 1.4.280,
# 2026-11-28 (sender report, not re-run here; msg_fd2c13181236 and
# msg_702eb5116aae): after `bot new-chat`, run-current reads null in the new
# chat AND the old one, while the Run and its record survive (`run-show`
# ok). From a chat, `run-use --id <run>` moves the chat's run-current to that
# Run, sets no coordinator_handle, and raises the generation of the Run LEFT,
# not the Run taken. Up to 1.63.5 this script asked there, and the bot made a
# new Run, so worker reports to the old Run had no live holder. Now, when
# run-current reports no Run and run-show finds the named Run with
# `coordinator_handle` null, it calls `run-use` once (not retried, bounded as
# every call is), then reads run-current again, and counts it only when
# run-current now reports that Run: `ok — took <run> back`. Anything else
# after the run-use is `failed` (exit 3), and the run-use result itself is
# not parsed: the re-read is the proof. It counts only when the re-read
# reports that Run with no recorded holder or a `structworker_` one (as a
# chat's own Run reads); a `term_` holder there means a terminal took the
# Run between run-show and run-use, and it fails, naming the terminal. No
# generation is checked: the measurement above names only the Run LEFT as
# raised. A run-show that answers for another Run asks, naming both. Every other answer keeps the
# ask: a `term_` or `structworker_` holder (a live structured session may
# hold it; it is not "no holder"), a run-show that fails (not
# run_not_found) or has a shape this reader does not know. Not measured
# here: the live path; the operator asks orca-lab to re-measure it.
#
# THE STRUCTURED HOLDER (coord@main, 2026-11-28, from orca-lab
# msg_e1b7d7860b11, sender report: a structured session's `run-create` can
# record a `structworker_` holder). Measured here on Orca 1.4.280,
# 2026-11-28, read only: no Run in `run-list` (22 rows) had one, and the
# bot pilot's Run `run_cf8f7c0d2b33` read null at generation 1; the
# `structworker_` handles of that bot's five dispatches
# (`worker-list --run run_cf8f7c0d2b33 --json --full`, agentTerminalHandle,
# and their inbox `from_handle`) each fullmatch `structworker_[0-9a-f-]{36}`.
# So that holder is a known shape, read as THE NULL HOLDER is: no terminal
# list shows it, so from a terminal it is never taken without `confirm:` and
# its liveness is not read (`confirm:` is the proof); from a chat it is that
# chat's own Run only when the chat's run-current reports it (THE CHAT).
#
# STATED LIMITS:
#   - A confirmed null-holder Run is taken with no liveness check: a chat or
#     bot holder has no terminal to look for, so `confirm:` is the only proof
#     of ownership. The recheck before `run-use` still asks if the Run moved.
#     When this pane's run-current names the same Run held by a `term_`
#     handle while run-show reads null, the two reads disagree and it asks
#     (PR #148 review): a holder seen live is never dropped for a null.
#   - Whether `run-use` on a null-holder Run raises `consumer_generation` by
#     exactly 1 was not measured. If not, a take prints `failed` with this
#     terminal holding the Run, and a rerun prints `ok`: that fails closed.
#     A `run-use` that leaves the Run null at the same generation prints its
#     own `failed` line (PR #148 review).
#   - The re-read after `run-use` must name this terminal. A chat or bot
#     reaches `run-use` only on THE RESTARTED CHAT's path, where the proof is
#     its own run-current, not run-show.
#   - THE RESTARTED CHAT takes a null-holder Run with no recheck between
#     run-show and `run-use`: a terminal that took the Run in that window is
#     not seen. A chat cannot tell a Run another live chat holds from one a
#     restart left (both read null; run-current is per chat), so the `run:`
#     line, from the chat's own prompt or bot item, is the claim of
#     ownership.
#   - `run-use --help`: "A worker cannot bind its own or ancestor Run". A
#     dispatched worker that runs this gets `ok — no Run` or a failed
#     `run-use`, never a stolen Run.
#   - `terminal list` lists one Orca server's terminals. A Run held by a
#     terminal on a paired server that list does not cover reads as absent
#     here. THE OMITTED HOST (punch-list L85): a host the list says it left
#     out (`hostScope.omittedHostIds`; on Orca 1.4.259 an added WSL host is
#     left out BY DEFAULT, sender report) is read on its own server, by the
#     saved environment whose `runtimeId` (or id) is the host id after
#     `runtime:`, URL-decoded: `terminal list --environment <env id>`. The
#     holder found there is live (ask); absent from every such host, each
#     read complete in its own scope (hosts named, none left out), is gone,
#     with a note line naming the hosts. A host that matches no
#     environment, or whose read fails or is partial, asks, naming the host;
#     more than 5 omitted hosts, or an id of an unknown shape, asks unnamed
#     (up to 1.55.7 every omitted host asked, unnamed, so one offline host
#     blocked every re-bind). The mapping is from `environment list --json`
#     rows measured on Orca 1.4.259, 2026-11-16 (`id`, `name`, `runtimeId`, a
#     UUID); the omitted id `runtime:f68aea96-…` of L85 item 2 is a UUID
#     after `runtime:`. `terminal list --environment <a paired id> --json`
#     returned ok, truncated false, and `hostIds: ["local"]` (that server's
#     own scope) the same day.
#     THE WSL HOST (punch-list L89 d). orca-lab measured on Orca 1.4.262 with
#     a live WSL host, 2026-11-17 (sender report, not re-run here): it has an
#     `environment list` row (`id` `wsl:ubuntu-24.04`, a `runtimeId` that
#     changes each time the host is re-added, `orcadDeployment.kind` `wsl`,
#     no `connectionDependency`), so the omitted-host mapping above finds it.
#     The same report read this machine's `worktree ps` with
#     `omittedHostIds: []` and no row for the host's lane; this run's own
#     read (Orca 1.4.262, 2026-11-17, host live) found `terminal list` and
#     `worktree ps` leaving it out as `runtime:wsl%3Aubuntu-24.04`, which
#     maps to the row by its `id`, and `terminal list --environment
#     wsl:ubuntu-24.04 --json` complete in its own scope (`hostIds:
#     ["local"]`, `omittedHostIds: []`). So a WSL host is not always named as
#     omitted. Its terminals run on this machine, so
#     after the local list, every `kind: wsl` row (at most 5) is read with
#     `terminal list --environment <id>`, as an omitted host is: the holder
#     there asks; a failed or partial read, or an `environment list` that
#     fails or has a shape this reader does not know, asks. A host the
#     omitted-host step already read is not read twice.
#   - THE RETIRED RUN (punch-list L92). From Orca 1.4.262 hourly maintenance
#     deletes a Run with no open work and no live coordinator pane for 24 h
#     (orca-lab report, stablyai/orca #43322 and #43550; not measured here).
#     `run-show --id <unknown run> --json --full` was measured on Orca 1.4.262
#     (WSL), 2026-11-17, read only: exit 1, `"ok": false`, `error.code`
#     `run_not_found` ("Run <id> was not found."). That is the code this
#     script keys on. Not measured: the answer for a Run maintenance DELETED
#     (no throwaway Run could be aged 24 h, and Orca has no verb that deletes
#     one); it is read as the same "not found". Any other failure stays
#     `failed`.
#   - Two sessions that re-bind the same Run at the same moment: at most one
#     prints `done`. `done` is a fact about the re-read, not about later: a
#     session whose `run-use` lands after it takes the Run, and prints
#     `failed`, so one session can print `done` while the other holds the
#     Run; both can also print `failed` while one holds it. The `failed`
#     line says so, and the loser's next rule 8 health check raises
#     `unbound`. The recheck before `run-use` narrows the window to one
#     call; Orca exposes no compare-and-swap, so it cannot close it.
#   - `consumer_generation` rising by exactly 1 per `run-use` was measured
#     once (2 -> 3, L45). If Orca also raises it for other events, a lone
#     re-bind prints `failed` with this terminal holding the Run; a rerun
#     then prints `ok`. That fails closed.
#   - A `run-use` the 15-second bound killed may still take effect on the
#     server after the re-read: the script prints `failed` and a rerun
#     prints `ok`.
#   - `run-current` is read first on every path, so a failed or unknown
#     `run-current` stops a re-bind even when `confirm:` names the Run. That
#     fails closed: rerun, or fix what changed in Orca.
#   - Worst case 561 seconds. Run the block with a tool timeout of at
#     least 10 minutes. Each call is bounded at 17 s (15 plus the 2-second
#     kill). A read runs twice at most: the second try follows only a vsock
#     error, so 34 s is a read's ceiling. The longest path has a recorded
#     holder that is open on no host. It makes 16 reads and run-use:
#     run-current, run-show, terminal list, environment list, up to 5
#     omitted hosts' lists, up to 5 more WSL hosts' lists, the recheck and
#     the re-read (16 x 34 + 17). check-orca-nudge.sh's REBIND leg pins the
#     bound, the two-try limit and that path's calls, and checks this number
#     and both tool-timeout minutes against their sum (punch-list L110).
#     THE RESTARTED CHAT's path is shorter: run-current, run-show, run-use
#     and the run-current re-read (3 x 34 + 17 = 119 s).
#   - It does not wait for or prove Orca's prompts reach the new terminal;
#     it proves the Run's record names it.
set -u

refuse() { echo "ORCA rebind refused: $1"; exit 4; }
ask() {
  echo "ORCA rebind: ask — $1"
  echo "Ending first line: Needed from you: $2"
  exit 1
}
# L92: Orca 1.4.262 deletes an idle Run (header, THE RETIRED RUN). Exit 2.
retired() {
  echo "ORCA rebind: retired — Run retired; create a new one: run-show reports run_not_found for $cepa_rb_run, so Orca deleted it or it never existed; nothing was changed (punch-list L92)"
  echo "Ending first line: Needed from you: nothing; this session creates a new Run (cepa:autonomy §12b rule 2)"
  exit 2
}
# True when $1 holds Orca's answer for a Run it does not have.
cepa_rb_gone_run() {
  python3 -I -c '
import json, sys
d = json.load(open(sys.argv[1]))
e = d.get("error") if isinstance(d, dict) and d.get("ok") is False else None
sys.exit(0 if isinstance(e, dict) and e.get("code") == "run_not_found" else 1)
' "$1" 2>/dev/null
}
# THE STRUCTURED HOLDER (header): a holder that no terminal list shows, null
# (`-`) or a structured session's `structworker_` handle.
cepa_rb_unlisted() { [ "$1" = - ] || [[ $1 == structworker_* ]]; }
failed() {
  echo "ORCA rebind failed: $1"
  echo "Ending first line: Needed from you: check which terminal holds the Run (orchestration run-show --id <run>), close it if it is dead, then ask this session to run the re-bind again"
  exit 3
}

[ $# -eq 0 ] || refuse "orca-rebind.sh takes no arguments; its fields go on stdin"
unset cepa_rb_f_cli cepa_rb_f_run cepa_rb_f_confirm
cepa_rb_seen=" "
while IFS= read -r cepa_rb_line || [ -n "$cepa_rb_line" ]; do
  cepa_rb_line=${cepa_rb_line%$'\r'}
  [ -n "$cepa_rb_line" ] || break
  [[ $cepa_rb_line =~ ^([a-z]+):(\ (.*))?$ ]] || refuse "a heredoc line is not a <name>: <value> field"
  cepa_rb_k=${BASH_REMATCH[1]} cepa_rb_v=${BASH_REMATCH[3]}
  cepa_rb_v=${cepa_rb_v%"${cepa_rb_v##*[![:space:]]}"}
  case "$cepa_rb_k" in cli|run|confirm) ;; *) refuse "a field name is not cli, run or confirm" ;; esac
  [[ $cepa_rb_seen != *" $cepa_rb_k "* ]] || refuse "the $cepa_rb_k field is given twice"
  cepa_rb_seen+="$cepa_rb_k "
  printf -v "cepa_rb_f_$cepa_rb_k" '%s' "$cepa_rb_v"
done
{ cepa_rb_rest=$(cat); } 2>/dev/null
[ -z "${cepa_rb_rest//[[:space:]]/}" ] || refuse "the heredoc holds a line after its fields"

[[ $cepa_rb_seen == *" cli "* ]] || refuse "the cli field is missing"
cepa_rb_cli=$cepa_rb_f_cli
case "$cepa_rb_cli" in
  ''|-*|*[!A-Za-z0-9._/-]*) refuse "the cli is not a plain command name" ;;
  /*) [ "$cepa_rb_cli" = "${ORCA_CLI_COMMAND:-}" ] || refuse "a cli path must equal ORCA_CLI_COMMAND" ;;
  */*) refuse "a cli path must be absolute and equal ORCA_CLI_COMMAND" ;;
esac
case "${cepa_rb_cli##*/}" in
  orca-ide|orca-dev) ;;
  orca) [ "$(uname -s 2>/dev/null || echo Linux)" != Linux ] || case "$cepa_rb_cli" in
    /*/linux-orca-cli-shim/orca|/*/cli/bin/orca)
      cepa_rb_l=; [ ! -f "$cepa_rb_cli" ] || { IFS= read -r cepa_rb_l <"$cepa_rb_cli"; } 2>/dev/null || :
      case "$cepa_rb_l" in
        '#!/usr/bin/env bash'|'#!/usr/bin/env sh') ;;
        *) refuse "an orca path on Linux is not an Orca launcher" ;;
      esac ;;
    /*) refuse "an orca path on Linux is not an Orca launcher" ;;
    *) refuse "bare orca on Linux is the screen reader" ;;
  esac ;;
  *) refuse "the cli does not name an Orca CLI" ;;
esac
# An empty `run:` is no Run, as an absent one is.
cepa_rb_want=${cepa_rb_f_run-}
[ -z "$cepa_rb_want" ] || [[ $cepa_rb_want =~ ^run_[A-Za-z0-9_]{1,64}$ ]] \
  || refuse "the run field is not run_ followed by [A-Za-z0-9_]"
cepa_rb_confirm=${cepa_rb_f_confirm-}
[ -z "$cepa_rb_confirm" ] || [ "$cepa_rb_confirm" = "$cepa_rb_want" ] \
  || refuse "the confirm field must equal the run field"
# THE CHAT (header): a chat or bot has no terminal handle; its identity is
# ORCA_AGENT_SESSION_ID with ORCA_STRUCTURED_SESSION=1 (orca-send.sh's rule).
cepa_rb_me=${ORCA_TERMINAL_HANDLE:-} cepa_rb_chat=
if [ -z "$cepa_rb_me" ] && [ "${ORCA_STRUCTURED_SESSION:-}" = 1 ] && [[ ${ORCA_AGENT_SESSION_ID:-} =~ ^[0-9a-f-]{36}$ ]]; then
  cepa_rb_chat=orca_session_id:$ORCA_AGENT_SESSION_ID
else
  [[ $cepa_rb_me =~ ^term_[0-9a-f-]{36}$ ]] \
    || refuse "ORCA_TERMINAL_HANDLE is not a term_ handle, and this session is no chat (ORCA_STRUCTURED_SESSION=1 with ORCA_AGENT_SESSION_ID)"
fi
command -v "$cepa_rb_cli" >/dev/null 2>&1 || refuse "$cepa_rb_cli is not on PATH"
command -v timeout >/dev/null 2>&1 || refuse "no timeout command to bound the Orca calls"
command -v python3 >/dev/null 2>&1 || refuse "no python3 to read the Orca output"
cepa_rb_tmp=$(mktemp -d 2>/dev/null) || refuse "mktemp failed"
trap 'rm -rf "$cepa_rb_tmp"' EXIT

# One Orca call, bounded at 15 seconds plus a 2-second kill. A read is retried
# once on the WSL interop error (orca-send.sh's rule); `run-use` is not
# retried, because the re-read after it is the proof either way.
cepa_rb_orca() {
  local out=$1 retry=$2 try e
  shift 2
  for try in 1 2; do
    timeout -k 2 15 "$cepa_rb_cli" "$@" </dev/null >"$out" 2>"$cepa_rb_tmp/err" && return 0
    [ "$retry" = 1 ] && [ "$try" = 1 ] || return 1
    { e=$(<"$cepa_rb_tmp/err"); } 2>/dev/null || return 1
    [[ $e == *UtilAcceptVsock* && $e == *"accept4 failed 110"* ]] || return 1
  done
  return 1
}

# Reads `{"ok": true, "result": {"run": null | {id, coordinator_handle}}}` and
# prints `<id> <handle>`, or nothing for no Run. A `coordinator_handle` of
# null is a known shape, printed as `-`: holder unknown, never free (THE
# NULL HOLDER, header). Any other shape exits 1, so a changed Orca reads as a
# failed read, never as "no Run". Keys this reader does not use (such as
# `result.removedWork`) are ignored. With a second argument `gen` it reads
# `run-show`: the Run must be there, and it prints
# `<id> <handle> <consumer_generation>`, an integer from 0 below 10^9.
cepa_rb_read_run() {
  python3 -I -c '
import json, re, sys
d = json.load(open(sys.argv[1]))
r = d["result"]["run"] if d.get("ok") is True else sys.exit(1)
gen = sys.argv[2:] == ["gen"]
if r is None:
    sys.exit(1 if gen else 0)
i, h = r["id"], r["coordinator_handle"]
if not (isinstance(i, str) and re.fullmatch(r"run_[A-Za-z0-9_-]{1,64}", i)):
    sys.exit(1)
if h is None:
    h = "-"
elif not (isinstance(h, str) and re.fullmatch(r"(term|structworker)_[0-9a-f-]{36}", h)):
    sys.exit(1)
if not gen:
    print(i, h)
    sys.exit(0)
g = r["consumer_generation"]
if type(g) is not int or not 0 <= g < 10 ** 9:
    sys.exit(1)
print(i, h, g)
' "$@" 2>/dev/null
}

cepa_rb_orca "$cepa_rb_tmp/cur.json" 1 orchestration run-current --json --full || failed "run-current failed"
cepa_rb_cur=$(cepa_rb_read_run "$cepa_rb_tmp/cur.json") || failed "run-current returned a shape this reader does not know"
cepa_rb_cur_id=${cepa_rb_cur% *} cepa_rb_cur_h=${cepa_rb_cur#* }
[ -n "$cepa_rb_cur" ] || cepa_rb_cur_id= cepa_rb_cur_h=

# THE CHAT (header): a chat's Run is the one its own run-current reports. It
# never runs terminal list or the recheck; it runs run-use only to take back
# a Run a restart left with no holder (THE RESTARTED CHAT, header).
if [ -n "$cepa_rb_chat" ]; then
  if [ -z "$cepa_rb_want" ] || [ "$cepa_rb_cur_id" = "$cepa_rb_want" ]; then
    if [ -z "$cepa_rb_cur_id" ]; then
      echo "ORCA rebind: ok — no Run named and run-current reports none; this chat binds a Run with run-create (cepa:autonomy §12b, bot mode)"
      exit 0
    fi
    if [ "$cepa_rb_cur_h" = - ]; then
      echo "ORCA rebind: ok — $cepa_rb_cur_id is this chat's Run (its run-current reports it with no recorded holder, as a chat's Run reads)"
      exit 0
    fi
    if cepa_rb_unlisted "$cepa_rb_cur_h"; then
      echo "ORCA rebind: ok — $cepa_rb_cur_id is this chat's Run (its run-current reports it held by the structured session $cepa_rb_cur_h)"
      exit 0
    fi
    ask "this chat's run-current reports $cepa_rb_cur_id held by terminal $cepa_rb_cur_h, and a chat never takes a Run from a terminal; nothing was changed" \
      "say whether terminal $cepa_rb_cur_h or this chat coordinates $cepa_rb_cur_id (if this chat, it creates a new Run with run-create)"
  fi
  # A named Run that this chat's run-current does not report: gone, a Run a
  # restart left with no holder (THE RESTARTED CHAT, header), or not this
  # chat's. confirm: lifts nothing here.
  cepa_rb_run=$cepa_rb_want cepa_rb_shown=
  if cepa_rb_orca "$cepa_rb_tmp/show.json" 1 orchestration run-show --id "$cepa_rb_run" --json --full; then
    cepa_rb_shown=$(cepa_rb_read_run "$cepa_rb_tmp/show.json" gen) || cepa_rb_shown=
  else
    ! cepa_rb_gone_run "$cepa_rb_tmp/show.json" || retired
  fi
  # L114: take back only when this chat holds no Run and run-show finds the
  # named Run with no recorded holder. One run-use, then run-current again.
  if [ -z "$cepa_rb_cur_id" ] && [ "${cepa_rb_shown% *}" = "$cepa_rb_run -" ]; then
    cepa_rb_cuse=0
    cepa_rb_orca "$cepa_rb_tmp/cuse.json" 0 orchestration run-use --id "$cepa_rb_run" --json || cepa_rb_cuse=$?
    cepa_rb_orca "$cepa_rb_tmp/cur2.json" 1 orchestration run-current --json --full \
      || failed "run-use ran (exit $cepa_rb_cuse) but the re-read of run-current failed, so whether this chat took $cepa_rb_run back is unproven"
    cepa_rb_cur2=$(cepa_rb_read_run "$cepa_rb_tmp/cur2.json") \
      || failed "run-use ran (exit $cepa_rb_cuse) but run-current then returned a shape this reader does not know"
    cepa_rb_cur2_id=${cepa_rb_cur2%% *} cepa_rb_cur2_h=${cepa_rb_cur2#* }
    if [ -n "$cepa_rb_cur2" ] && [ "$cepa_rb_cur2_id" = "$cepa_rb_run" ] && cepa_rb_unlisted "$cepa_rb_cur2_h"; then
      echo "ORCA rebind: ok — took $cepa_rb_run back: this chat's run-current reported no Run, run-show found $cepa_rb_run with no recorded holder, and after one run-use this chat's run-current reports it (punch-list L114)"
      exit 0
    fi
    if [ "$cepa_rb_cur2_id" = "$cepa_rb_run" ]; then
      echo "ORCA rebind failed: after run-use (exit $cepa_rb_cuse), this chat's run-current reports $cepa_rb_run held by terminal $cepa_rb_cur2_h, so a terminal took it before this chat did"
    else
      echo "ORCA rebind failed: after run-use (exit $cepa_rb_cuse), this chat's run-current reports ${cepa_rb_cur2_id:-no Run}, not $cepa_rb_run, so run-use did not take it back"
    fi
    echo "Ending first line: Needed from you: check in Orca which session holds $cepa_rb_run (orchestration run-show --id $cepa_rb_run), then ask this chat to run the re-bind again, or to create a new Run with run-create"
    exit 3
  fi
  read -r cepa_rb_s_id cepa_rb_old _ <<<"$cepa_rb_shown"
  if [ -n "$cepa_rb_cur_id" ]; then
    cepa_rb_why="this chat's run-current reports $cepa_rb_cur_id, not $cepa_rb_run, and a chat never leaves a Run it holds"
  elif [ -z "$cepa_rb_shown" ]; then
    cepa_rb_why="this chat's run-current reports no Run, and run-show for $cepa_rb_run failed or returned a shape this reader does not know, so its holder is unread"
  elif [ "$cepa_rb_s_id" != "$cepa_rb_run" ]; then
    cepa_rb_why="this chat's run-current reports no Run, and run-show for $cepa_rb_run returned $cepa_rb_s_id, so its holder is unread"
  else
    cepa_rb_why="this chat's run-current reports no Run, and run-show reports $cepa_rb_run held by $cepa_rb_old; a chat takes back only a Run with no recorded holder"
  fi
  ask "$cepa_rb_why; nothing was changed" \
    "say whether this chat creates a new Run with run-create (its workers then report there), or another session coordinates $cepa_rb_run"
fi

# No Run named: report only. A Run this pane's run-current shows held by
# another terminal is never re-bound without a `run:` line (L46).
if [ -z "$cepa_rb_want" ]; then
  if [ -z "$cepa_rb_cur_id" ]; then
    echo "ORCA rebind: ok — no Run named and run-current reports none"
    exit 0
  fi
  if [ "$cepa_rb_cur_h" = "$cepa_rb_me" ]; then
    echo "ORCA rebind: ok — $cepa_rb_cur_id is bound to this terminal"
    exit 0
  fi
  ! cepa_rb_unlisted "$cepa_rb_cur_h" || [ "$cepa_rb_cur_h" = - ] || ask "this session named no Run; run-current reports $cepa_rb_cur_id held by the structured session $cepa_rb_cur_h (a chat, a bot or its worker), which no terminal list shows, so it is never re-bound without run: and confirm: lines; nothing was changed" \
    "say whether this session coordinates $cepa_rb_cur_id, or a chat or bot does (if this session, it runs the re-bind again with run: $cepa_rb_cur_id and confirm: $cepa_rb_cur_id lines)"
  [ "$cepa_rb_cur_h" != - ] || ask "this session named no Run; run-current reports $cepa_rb_cur_id with no recorded holder (coordinator_handle null), and a chat or bot that ran run-create owns a Run that shows this, so it is never re-bound without run: and confirm: lines; nothing was changed" \
    "say whether this session coordinates $cepa_rb_cur_id, or a chat or bot does (if this session, it runs the re-bind again with run: $cepa_rb_cur_id and confirm: $cepa_rb_cur_id lines)"
  ask "this session named no Run; run-current reports $cepa_rb_cur_id, held by $cepa_rb_cur_h, and a Run held elsewhere is never re-bound without a run: line; nothing was changed" \
    "say whether this session coordinates $cepa_rb_cur_id (then it runs the re-bind again with run: $cepa_rb_cur_id and confirm: $cepa_rb_cur_id lines)"
fi
cepa_rb_run=$cepa_rb_want
# A named Run is taken only when run-current agrees, or the operator
# confirmed it (#113 finding 12; run-show has no repo or worktree field).
if [ "$cepa_rb_cur_id" != "$cepa_rb_run" ] && [ "$cepa_rb_confirm" != "$cepa_rb_run" ]; then
  # L92: a Run Orca deleted is not an ownership question, but only while
  # run-current reports no Run: a named Run that is gone while this pane has
  # another may be a typo, and the ask names both (PR #142 review). Any other
  # run-show result leaves the ask as it was.
  if [ -z "$cepa_rb_cur_id" ]; then
    cepa_rb_orca "$cepa_rb_tmp/show.json" 1 orchestration run-show --id "$cepa_rb_run" --json --full \
      || ! cepa_rb_gone_run "$cepa_rb_tmp/show.json" || retired
  fi
  ask "run-current reports ${cepa_rb_cur_id:-no Run}, not $cepa_rb_run, and Orca records no repo or worktree for a Run, so whether this session coordinates $cepa_rb_run is unproven; nothing was changed" \
    "say whether this session coordinates $cepa_rb_run (then it runs the re-bind again with a confirm: $cepa_rb_run line)"
fi
# The named Run's holder and generation, from run-show (exact by id).
cepa_rb_orca "$cepa_rb_tmp/show.json" 1 orchestration run-show --id "$cepa_rb_run" --json --full \
  || { ! cepa_rb_gone_run "$cepa_rb_tmp/show.json" || retired; failed "run-show for $cepa_rb_run failed"; }
cepa_rb_shown=$(cepa_rb_read_run "$cepa_rb_tmp/show.json" gen) \
  || failed "run-show returned a shape this reader does not know"
read -r cepa_rb_s_id cepa_rb_old cepa_rb_gen <<<"$cepa_rb_shown"
[ "$cepa_rb_s_id" = "$cepa_rb_run" ] || failed "run-show did not return $cepa_rb_run"
if [ "$cepa_rb_old" = "$cepa_rb_me" ]; then
  echo "ORCA rebind: ok — $cepa_rb_run is bound to this terminal"
  exit 0
fi
# L99 / L103 C3: no recorded holder is not a free Run. Only the operator's
# confirm: line takes it, never run-current's word alone (THE NULL HOLDER).
if [ "$cepa_rb_old" = - ] && [ "$cepa_rb_cur_id" = "$cepa_rb_run" ] && [ "$cepa_rb_cur_h" != - ]; then
  ask "run-current reports $cepa_rb_run held by $cepa_rb_cur_h, but run-show reports no recorded holder, so the two reads disagree and whether $cepa_rb_cur_h is still open is unchecked; nothing was changed" \
    "check whether terminal $cepa_rb_cur_h is still open, then ask this session to run the re-bind again"
fi
if [[ $cepa_rb_old == structworker_* ]] && [ "$cepa_rb_run" != "$cepa_rb_confirm" ]; then
  ask "$cepa_rb_run is held by the structured session $cepa_rb_old (a chat, a bot or its worker), which no terminal list shows, so whether it is still live and whether this session coordinates $cepa_rb_run is unproven; nothing was changed" \
    "say whether this session coordinates $cepa_rb_run, or a chat or bot does (if this session, it runs the re-bind again with a confirm: $cepa_rb_run line)"
fi
if [ "$cepa_rb_old" = - ] && [ "$cepa_rb_run" != "$cepa_rb_confirm" ]; then
  ask "$cepa_rb_run has no recorded holder (run-show reports coordinator_handle null), and a chat or bot that ran run-create owns a Run that shows this, so whether this session coordinates $cepa_rb_run is unproven; nothing was changed" \
    "say whether this session coordinates $cepa_rb_run, or a chat or bot does (if this session, it runs the re-bind again with a confirm: $cepa_rb_run line)"
fi
# The holder must be gone. Its absence from `terminal list` is the proof
# (a closed terminal is proven by its absence, never by `"ok": true`). A
# null holder (`-`, confirmed above) names no terminal, so there is none to
# look for; the recheck and the generation proof below still run.
if ! cepa_rb_unlisted "$cepa_rb_old"; then  # the liveness checks; body not indented: it holds
# inline Python, which an indent would break. Ends at "fi  # liveness".
cepa_rb_orca "$cepa_rb_tmp/terms.json" 1 terminal list --json \
  || ask "terminal list failed, so whether $cepa_rb_old is still open is unknown; nothing was changed" \
         "check whether terminal $cepa_rb_old is still open"
# Prints `live`, `gone`, or `omitted <host id>...` (THE OMITTED HOST, header).
cepa_rb_tread='
import json, re, sys
d = json.load(open(sys.argv[1]))
r = d["result"] if d.get("ok") is True else sys.exit(1)
t = r["terminals"]
if not isinstance(t, list) or r.get("truncated") is not False or r.get("totalCount") != len(t):
    sys.exit(1)
hs = [x["handle"] for x in t]
if sys.argv[2] in hs:
    print("live")
    sys.exit(0)
hs = r.get("hostScope")
if sys.argv[3] == "host":
    # A host read counts only when complete in its own scope: hosts named,
    # none left out (PR #138 review: an offline host behind the relay could
    # answer an empty list).
    if not isinstance(hs, dict) or not hs.get("hostIds") or hs.get("omittedHostIds") != []:
        sys.exit(1)
    print("gone")
    sys.exit(0)
# A host Orca left out of the list could hold the terminal (PR #113 review).
om = hs["omittedHostIds"]
if not isinstance(om, list) or not all(isinstance(x, str) and re.fullmatch(r"[A-Za-z0-9:%._-]{1,100}", x) for x in om) \
        or len(om) > 5:
    sys.exit(1)
print("omitted " + " ".join(om) if om else "gone")
'
cepa_rb_live=$(python3 -I -c "$cepa_rb_tread" "$cepa_rb_tmp/terms.json" "$cepa_rb_old" local 2>/dev/null) || cepa_rb_live=
cepa_rb_envs_read=" "
if [[ $cepa_rb_live == omitted\ * ]]; then
  # L85: read each host Orca left out, on its own server, before any ask.
  cepa_rb_hosts=${cepa_rb_live#omitted }
  cepa_rb_orca "$cepa_rb_tmp/envs.json" 1 environment list --json \
    || ask "terminal list left out host(s) $cepa_rb_hosts, and environment list failed, so whether $cepa_rb_old is still open there is unknown; nothing was changed" \
           "bring host(s) $cepa_rb_hosts online or remove them in Orca, then ask this session to run the re-bind again"
  cepa_rb_live=gone
  for cepa_rb_h in $cepa_rb_hosts; do
    cepa_rb_env=$(python3 -I -c '
import json, re, sys, urllib.parse
d = json.load(open(sys.argv[1]))
envs = d["result"]["environments"] if d.get("ok") is True else sys.exit(1)
h = sys.argv[2]
want = urllib.parse.unquote(h[len("runtime:"):]) if h.startswith("runtime:") else None
hit = [e["id"] for e in envs if isinstance(e, dict) and want is not None
       and (e.get("runtimeId") == want or e.get("id") == want)]
if len(hit) != 1 or not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._:-]{0,99}", hit[0]):
    sys.exit(1)
print(hit[0])
' "$cepa_rb_tmp/envs.json" "$cepa_rb_h" 2>/dev/null) \
      || ask "terminal list left out host $cepa_rb_h, and no saved Orca environment matches it, so whether $cepa_rb_old is still open there is unknown; nothing was changed" \
             "bring host $cepa_rb_h online or remove it in Orca, then ask this session to run the re-bind again"
    cepa_rb_orca "$cepa_rb_tmp/hterms.json" 1 terminal list --environment "$cepa_rb_env" --json \
      || ask "terminal list left out host $cepa_rb_h, and its own terminal list (--environment $cepa_rb_env) failed, so whether $cepa_rb_old is still open there is unknown; nothing was changed" \
             "bring host $cepa_rb_h online or remove it in Orca, then ask this session to run the re-bind again"
    cepa_rb_hl=$(python3 -I -c "$cepa_rb_tread" "$cepa_rb_tmp/hterms.json" "$cepa_rb_old" host 2>/dev/null) || cepa_rb_hl=
    case "$cepa_rb_hl" in
      gone) cepa_rb_envs_read+=" $cepa_rb_env " ;;
      live) cepa_rb_live=live; break ;;
      *) ask "terminal list left out host $cepa_rb_h, and its own terminal list (--environment $cepa_rb_env) returned a partial or unknown shape, so whether $cepa_rb_old is still open there is unknown; nothing was changed" \
             "bring host $cepa_rb_h online or remove it in Orca, then ask this session to run the re-bind again" ;;
    esac
  done
  [ "$cepa_rb_live" = live ] || echo "ORCA rebind: note — terminal list left out host(s) $cepa_rb_hosts; each was read on its own server and does not hold $cepa_rb_old (punch-list L85)"
fi
case "$cepa_rb_live" in
  gone) ;;
  live) ask "$cepa_rb_run is held by $cepa_rb_old, which is still open; a live coordinator's Run is never taken" \
            "say whether terminal $cepa_rb_old or this one coordinates $cepa_rb_run" ;;
  *) ask "terminal list returned a partial or unknown shape, so whether $cepa_rb_old is still open is unknown; nothing was changed" \
         "check whether terminal $cepa_rb_old is still open" ;;
esac
# THE WSL HOST (punch-list L89 d): an Orca WSL host runs on this machine, and
# its terminals need not be in this machine's list, nor in its omitted hosts
# (orca-lab measured `omittedHostIds: []` beside a live WSL host). So each
# `environment list` row with `orcadDeployment.kind` `wsl` is read on its own
# server, as an omitted host is; one read for the omitted hosts serves both.
[ -s "$cepa_rb_tmp/envs.json" ] \
  || cepa_rb_orca "$cepa_rb_tmp/envs.json" 1 environment list --json \
  || ask "environment list failed, so whether an Orca WSL host of this machine holds $cepa_rb_old is unknown; nothing was changed" \
         "check whether terminal $cepa_rb_old is still open, then ask this session to run the re-bind again"
cepa_rb_wsl=$(python3 -I -c '
import json, re, sys
d = json.load(open(sys.argv[1]))
envs = d["result"]["environments"] if d.get("ok") is True else sys.exit(1)
if not isinstance(envs, list):
    sys.exit(1)
out = []
for e in envs:
    if not isinstance(e, dict):
        sys.exit(1)
    od = e.get("orcadDeployment")
    if isinstance(od, dict) and od.get("kind") == "wsl":
        i = e.get("id")
        if not (isinstance(i, str) and re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._:-]{0,99}", i)):
            sys.exit(1)
        out.append(i)
if len(out) > 5:
    sys.exit(1)
print(" ".join(out))
' "$cepa_rb_tmp/envs.json" 2>/dev/null) \
  || ask "environment list returned a shape this reader does not know, so whether an Orca WSL host of this machine holds $cepa_rb_old is unknown; nothing was changed" \
         "check whether terminal $cepa_rb_old is still open, then ask this session to run the re-bind again"
cepa_rb_wsl_read=
for cepa_rb_env in $cepa_rb_wsl; do
  [[ $cepa_rb_envs_read != *" $cepa_rb_env "* ]] || continue
  cepa_rb_orca "$cepa_rb_tmp/wterms.json" 1 terminal list --environment "$cepa_rb_env" --json \
    || ask "the Orca WSL host $cepa_rb_env runs on this machine, and its own terminal list (--environment $cepa_rb_env) failed, so whether $cepa_rb_old is still open there is unknown; nothing was changed" \
           "bring WSL host $cepa_rb_env online or remove it in Orca, then ask this session to run the re-bind again"
  cepa_rb_hl=$(python3 -I -c "$cepa_rb_tread" "$cepa_rb_tmp/wterms.json" "$cepa_rb_old" host 2>/dev/null) || cepa_rb_hl=
  case "$cepa_rb_hl" in
    gone) cepa_rb_wsl_read+=" $cepa_rb_env" ;;
    live) ask "$cepa_rb_run is held by $cepa_rb_old, which is still open on the Orca WSL host $cepa_rb_env; a live coordinator's Run is never taken" \
              "say whether terminal $cepa_rb_old or this one coordinates $cepa_rb_run" ;;
    *) ask "the Orca WSL host $cepa_rb_env runs on this machine, and its own terminal list (--environment $cepa_rb_env) returned a partial or unknown shape, so whether $cepa_rb_old is still open there is unknown; nothing was changed" \
           "bring WSL host $cepa_rb_env online or remove it in Orca, then ask this session to run the re-bind again" ;;
  esac
done
[ -z "$cepa_rb_wsl_read" ] || echo "ORCA rebind: note — read the Orca WSL host(s)$cepa_rb_wsl_read on their own server; none holds $cepa_rb_old (punch-list L89)"
fi  # liveness
# The Run must not have moved while terminal list ran: another session that
# re-bound it in that window is live now, and is never taken.
cepa_rb_orca "$cepa_rb_tmp/recheck.json" 1 orchestration run-show --id "$cepa_rb_run" --json --full \
  || failed "run-show for $cepa_rb_run failed on the recheck before run-use; nothing was changed"
cepa_rb_recheck=$(cepa_rb_read_run "$cepa_rb_tmp/recheck.json" gen) \
  || failed "run-show returned a shape this reader does not know on the recheck before run-use; nothing was changed"
if [ "$cepa_rb_recheck" != "$cepa_rb_shown" ]; then
  ask "$cepa_rb_run moved while this session checked it (run-show now reports ${cepa_rb_recheck/ - / (no recorded holder) }, was ${cepa_rb_shown/ - / (no recorded holder) }); nothing was changed" \
    "say whether this session should still coordinate $cepa_rb_run (then it runs the re-bind again)"
fi

cepa_rb_use=0
cepa_rb_orca "$cepa_rb_tmp/use.json" 0 orchestration run-use --id "$cepa_rb_run" --json || cepa_rb_use=$?
# The proof is run-show: it reads the Run by id and names its holder and
# generation.
cepa_rb_orca "$cepa_rb_tmp/after-show.json" 1 orchestration run-show --id "$cepa_rb_run" --json --full \
  || failed "run-use ran (exit $cepa_rb_use) but the re-read of run-show failed, so whether one re-bind or two moved the Run is unproven"
cepa_rb_gen_after=$(cepa_rb_read_run "$cepa_rb_tmp/after-show.json" gen) \
  || failed "run-use ran (exit $cepa_rb_use) but run-show then returned a shape this reader does not know"
cepa_rb_gen_want="$cepa_rb_run $cepa_rb_me $((cepa_rb_gen + 1))"
if [ "$cepa_rb_gen_after" = "$cepa_rb_gen_want" ]; then
  [ "$cepa_rb_old" != - ] || cepa_rb_old="no recorded holder"
  echo "ORCA rebind: done — $cepa_rb_run moved from $cepa_rb_old to this terminal"
  exit 0
fi
read -r cepa_rb_a_id cepa_rb_a_h cepa_rb_a_gen <<<"$cepa_rb_gen_after"
if [ "$cepa_rb_a_id" = "$cepa_rb_run" ] && [ "$cepa_rb_a_h" = "$cepa_rb_me" ]; then
  failed "after run-use (exit $cepa_rb_use), this terminal holds $cepa_rb_run, but consumer_generation is $cepa_rb_a_gen, not $((cepa_rb_gen + 1)): another session may have re-bound it at the same moment (and may have printed done), or Orca raised the generation for another reason"
fi
if [ "$cepa_rb_old" = - ] && [ "$cepa_rb_gen_after" = "$cepa_rb_shown" ]; then
  echo "ORCA rebind failed: after run-use (exit $cepa_rb_use), run-show still reports $cepa_rb_run with no recorded holder at consumer_generation $cepa_rb_gen, so run-use did not take it"
  echo "Ending first line: Needed from you: check in Orca whether a chat or bot holds $cepa_rb_run; if none does, ask this session to run the re-bind again"
  exit 3
fi
failed "after run-use (exit $cepa_rb_use), run-show reports ${cepa_rb_gen_after/ - / (no recorded holder) }, not $cepa_rb_gen_want (consumer_generation one above $cepa_rb_gen): another session may have re-bound $cepa_rb_run at the same moment"
