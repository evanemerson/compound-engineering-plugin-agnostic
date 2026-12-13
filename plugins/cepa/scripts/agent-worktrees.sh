#!/usr/bin/env bash
# agent-worktrees.sh — find (and, with --remove, remove) the agent-* worktrees
# and worktree-agent-* branches that isolated subagents left in this repo, from
# ANY session. It is the repo-wide net behind cepa:autonomy §11b, which cleans
# only one run's own dispatches and only when the run executes its block.
#
# Usage, from any checkout of the repo (main or a linked worktree):
#   bash agent-worktrees.sh                 # report only; changes nothing
#   bash agent-worktrees.sh --remove        # coord@main, a repo bot, or solo
#   bash agent-worktrees.sh --min-age 120   # minutes; default 60
#
# WHY (L123, 2026-12-13). Claude Code keeps an isolated agent's worktree when
# the agent moves HEAD to a commit its base does not contain — a reviewer that
# runs `git checkout --detach <PR head>` is the common case. Measured on 2.1.346
# with foreground and background agents: the worktree stays, detached, clean
# and unlocked; its branch stays at the base. §11 has the table. One repo held
# 27 such worktrees and 80 branches two weeks after the L96 fix.
#
# WHO MAY PASS --remove: §11b's "repo-wide net" paragraph says. The guards
# below that it shares with §11b's cleanup block are §11b's ("What each guard
# refuses"); this header owns only its own: the id shape, the age, the lock
# as the liveness signal in place of ids and a snapshot.
#
# Guards — an item is kept, with the reason printed, unless every one passes:
#   worktree: its path is <main>/.claude/worktrees/agent-<id>, byte for byte
#     in `git worktree list --porcelain`, and <id> is `a` plus 16 hex digits
#     (the measured shape; any other agent-* name is reported KEPT, so a
#     branch a person named worktree-agent-x is never deleted); it is not locked (Claude Code
#     locks it while the agent runs; a dead session's lock stays, and only the
#     operator removes it); it is its own git toplevel; the newest of its admin
#     dir's logs/HEAD, HEAD and index is at least --min-age old (covers the
#     moment between `worktree add` and the lock; an agent that only reads
#     moves none of them, so past that age the lock is the only liveness
#     signal); `git status --porcelain --ignored --untracked-files=all` is
#     empty; HEAD and every HEAD reflog entry are on an origin ref.
#     `git worktree remove` runs without --force.
#   branch worktree-agent-<id>: no worktree holds it; no path exists at its
#     agent worktree; its tip and every entry of its own reflog are on an
#     origin ref; its reflog is at least --min-age old.
#
# Output: one line per item — KEPT, WOULD-REMOVE / REMOVED, WOULD-DELETE /
# DELETED — then a `summary:` line. Exit 0 when it ran (KEPT is not an error),
# 1 when git could not list the worktrees or the branches (a FAILED line; no
# result is a clean result), 2 on a bad argument. `git status` runs with
# GIT_OPTIONAL_LOCKS=0, so report mode writes nothing.
#
# Stated limits: it finds only agent worktrees under the main checkout's
# .claude/worktrees/ (where Claude Code puts them, measured from a linked
# worktree, §11); the agent-<id> naming is measured, not documented. Nothing
# locks the directory between the guards and the remove. The age guard reads
# file mtimes, so a clock jump can misjudge it.
# Tested by scripts/check-agent-worktrees.sh (repo root).
set -u
set -f

mode=report
min=60
while [ $# -gt 0 ]; do
  case $1 in
    --remove) mode=remove ;;
    --min-age) [ $# -ge 2 ] || { echo "agent-worktrees: --min-age needs minutes" >&2; exit 2; }; min=$2; shift ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "agent-worktrees: unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done
case "$min" in ''|*[!0-9]*) echo "agent-worktrees: --min-age must be whole minutes" >&2; exit 2 ;; esac

nl=$'\n'
list=$(git worktree list --porcelain 2>/dev/null) || list=
if [ -z "$list" ]; then echo "FAILED: git worktree list failed"; exit 1; fi
main=${list%%$'\n'*}
main=${main#worktree }
common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || common=
now=$(date +%s)
nwt=0 nbr=0 nrm=0 ndel=0 nkept=0
would=" "  # report mode: worktrees a --remove run would remove

age_of() {  # age_of <file>...: prints the age in seconds of the NEWEST file that exists; rc 1 when none is readable
  local f m newest=
  for f in "$@"; do
    [ -e "$f" ] || continue
    m=$(stat -c %Y "$f" 2>/dev/null) || continue
    case "$m" in ''|*[!0-9]*) continue ;; esac
    if [ -z "$newest" ] || [ "$m" -gt "$newest" ]; then newest=$m; fi
  done
  [ -n "$newest" ] || return 1
  echo $((now - newest))
}
summary() { echo "summary: $nwt agent worktrees, $nbr worktree-agent branches; removed $nrm, deleted $ndel, kept $nkept (mode $mode, min-age ${min}m)"; }
# The id shape Claude Code writes: `a` and 16 hex digits (every id measured,
# §11). Anything else under the agent-* names is reported and kept.
shaped() { case "$1" in a[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]) return 0 ;; esac; return 1; }
on_origin() {  # on_origin <commit>
  local r
  r=$(git for-each-ref --contains "$1" --format='%(refname)' refs/remotes/origin/ 2>/dev/null) || return 1
  [ -n "$r" ]
}
reflog_on_origin() {  # reflog_on_origin <dir> <ref>: every reflog entry is on origin
  local refl lost
  refl=$(git -C "$1" log -g --format=%H "$2" 2>/dev/null) || return 1
  [ -n "$refl" ] || return 1
  lost=$(git -C "$1" rev-list $refl --not --remotes=origin 2>/dev/null) || return 1
  [ -z "$lost" ]
}
kept() { echo "KEPT $1"; nkept=$((nkept + 1)); }

# --- worktrees ---------------------------------------------------------------
while IFS= read -r line; do
  case "$line" in "worktree $main/.claude/worktrees/agent-"*) ;; *) continue ;; esac
  wt=${line#worktree }
  id=${wt#"$main/.claude/worktrees/agent-"}
  nwt=$((nwt + 1))
  if ! shaped "$id"; then kept "$wt: id is not the harness shape (a + 16 hex)"; continue; fi
  stz=$nl$list$nl; stz=${stz#*"${nl}worktree $wt$nl"}; stz=${stz%%"$nl$nl"*}
  case "$nl$stz$nl" in *"${nl}locked$nl"*|*"${nl}locked "*) kept "$wt: locked (an agent still runs, or its session died)"; continue ;; esac
  top=$(cd "$wt" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null) || top=
  if [ "$top" != "$wt" ]; then kept "$wt: not its own git toplevel"; continue; fi
  adm=$(git -C "$wt" rev-parse --absolute-git-dir 2>/dev/null) || adm=
  age=
  [ -z "$adm" ] || age=$(age_of "$adm/logs/HEAD" "$adm/HEAD" "$adm/index") || age=
  if [ -z "$age" ]; then kept "$wt: age unreadable"; continue; fi
  if [ "$age" -lt $((min * 60)) ]; then kept "$wt: younger than $min minutes"; continue; fi
  st=$(GIT_OPTIONAL_LOCKS=0 git -C "$wt" status --porcelain --ignored --untracked-files=all 2>/dev/null) || st='git status failed'
  if [ -n "$st" ]; then kept "$wt: has status lines (${st%%$'\n'*})"; continue; fi
  head=$(git -C "$wt" rev-parse --verify -q HEAD 2>/dev/null) || head=
  if [ -z "$head" ]; then kept "$wt: HEAD unreadable"; continue; fi
  if ! on_origin "$head"; then kept "$wt: HEAD $head is on no origin ref"; continue; fi
  if ! reflog_on_origin "$wt" HEAD; then kept "$wt: HEAD reflog holds a commit no origin ref has, or is unreadable"; continue; fi
  if [ "$mode" != remove ]; then echo "WOULD-REMOVE $wt"; would="$would$wt "; continue; fi
  if err=$(git worktree remove "$wt" 2>&1); then echo "REMOVED $wt"; nrm=$((nrm + 1)); else kept "$wt: git worktree remove refused (${err%%$'\n'*})"; fi
done <<< "$list"

# --- branches (after the removals, so a removed worktree's branch is seen) ---
list=$(git worktree list --porcelain 2>/dev/null) || list=
if [ -z "$list" ]; then summary; echo "FAILED: git worktree list failed after the worktree pass"; exit 1; fi
brs=$(git for-each-ref --format='%(refname:short)' 'refs/heads/worktree-agent-*' 2>/dev/null) || { summary; echo "FAILED: git for-each-ref failed; branches not checked"; exit 1; }
while IFS= read -r br; do
  case "$br" in worktree-agent-*) ;; *) continue ;; esac
  id=${br#worktree-agent-}
  nbr=$((nbr + 1))
  if ! shaped "$id"; then kept "branch $br: id is not the harness shape (a + 16 hex)"; continue; fi
  wt="$main/.claude/worktrees/agent-$id"
  reg= stz=
  case "$nl$list$nl" in *"${nl}worktree $wt$nl"*) reg=y; stz=$nl$list$nl; stz=${stz#*"${nl}worktree $wt$nl"}; stz=${stz%%"$nl$nl"*} ;; esac
  gone=
  case "$would" in *" $wt "*) gone=y ;; esac
  case "$nl$list$nl" in *"${nl}branch refs/heads/$br$nl"*)
    case "$nl$stz$nl" in
      *"${nl}branch refs/heads/$br$nl"*) [ -n "$gone" ] || continue ;;  # its own agent worktree: reported above
      *) kept "branch $br: a worktree holds it"; continue ;;
    esac ;;
  esac
  if [ -z "$gone" ] && { [ -e "$wt" ] || [ -L "$wt" ]; }; then
    [ -n "$reg" ] || kept "branch $br: $wt exists but is not a worktree of this repo"
    continue
  fi
  tip=$(git rev-parse --verify -q "refs/heads/$br" 2>/dev/null) || tip=
  if [ -z "$tip" ]; then kept "branch $br: tip unreadable"; continue; fi
  if ! on_origin "$tip"; then kept "branch $br: tip $tip is on no origin ref"; continue; fi
  if ! reflog_on_origin . "refs/heads/$br"; then kept "branch $br: its reflog holds a commit no origin ref has, or is unreadable"; continue; fi
  age=
  [ -z "$common" ] || age=$(age_of "$common/logs/refs/heads/$br") || age=
  if [ -z "$age" ]; then kept "branch $br: age unreadable (no reflog file)"; continue; fi
  if [ "$age" -lt $((min * 60)) ]; then kept "branch $br: younger than $min minutes"; continue; fi
  if [ "$mode" != remove ]; then echo "WOULD-DELETE branch $br"; continue; fi
  if git branch -D "$br" >/dev/null 2>&1; then echo "DELETED branch $br"; ndel=$((ndel + 1)); else kept "branch $br: git branch -D failed"; fi
done <<< "$brs"

summary
