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
# WHO MAY PASS --remove. A worker never does (it removes only what its own run
# created, §11c); its §11b block covers its own agents. coord@main, a repo bot
# or a solo session may: every guard below is about the data, and an agent
# that still runs holds its worktree's lock.
#
# Guards — an item is kept, with the reason printed, unless every one passes:
#   worktree: its path is <main>/.claude/worktrees/agent-<[a-z0-9]+>, byte for
#     byte in `git worktree list --porcelain`; it is not locked (Claude Code
#     locks it while the agent runs; a dead session's lock stays, and only the
#     operator removes it); it is its own git toplevel; its admin dir's HEAD log
#     is at least --min-age old (covers the moment between `worktree add` and
#     the lock); `git status --porcelain --ignored --untracked-files=all` is
#     empty; HEAD and every HEAD reflog entry are on an origin ref.
#     `git worktree remove` runs without --force.
#   branch worktree-agent-<id>: no worktree holds it; no path exists at its
#     agent worktree; its tip and every entry of its own reflog are on an
#     origin ref; its reflog is at least --min-age old.
#
# Output: one line per item — KEPT, WOULD-REMOVE / REMOVED, WOULD-DELETE /
# DELETED — then a `summary:` line. Exit 0 when it ran (KEPT is not an error),
# 1 when git could not list the worktrees, 2 on a bad argument.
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

old_enough() {  # old_enough <file>: its mtime is at least $min minutes ago
  local m
  [ -e "$1" ] || return 1
  m=$(stat -c %Y "$1" 2>/dev/null) || return 1
  [ $((now - m)) -ge $((min * 60)) ]
}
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
  case "$id" in ''|*[!a-z0-9]*) continue ;; esac
  nwt=$((nwt + 1))
  stz=$nl$list$nl; stz=${stz#*"${nl}worktree $wt$nl"}; stz=${stz%%"$nl$nl"*}
  case "$nl$stz$nl" in *"${nl}locked$nl"*|*"${nl}locked "*) kept "$wt: locked (an agent still runs, or its session died)"; continue ;; esac
  top=$(cd "$wt" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null) || top=
  if [ "$top" != "$wt" ]; then kept "$wt: not its own git toplevel"; continue; fi
  adm=$(git -C "$wt" rev-parse --absolute-git-dir 2>/dev/null) || adm=
  age="$adm/logs/HEAD"; [ -e "$age" ] || age="$adm/HEAD"
  if [ -z "$adm" ] || ! old_enough "$age"; then kept "$wt: younger than $min minutes"; continue; fi
  st=$(git -C "$wt" status --porcelain --ignored --untracked-files=all 2>/dev/null) || st='git status failed'
  if [ -n "$st" ]; then kept "$wt: has status lines (${st%%$'\n'*})"; continue; fi
  head=$(git -C "$wt" rev-parse --verify -q HEAD 2>/dev/null) || head=
  if [ -z "$head" ]; then kept "$wt: HEAD unreadable"; continue; fi
  if ! on_origin "$head"; then kept "$wt: HEAD $head is on no origin ref"; continue; fi
  if ! reflog_on_origin "$wt" HEAD; then kept "$wt: HEAD reflog holds a commit no origin ref has, or is unreadable"; continue; fi
  if [ "$mode" != remove ]; then echo "WOULD-REMOVE $wt"; would="$would$wt "; continue; fi
  if git worktree remove "$wt" 2>/dev/null; then echo "REMOVED $wt"; nrm=$((nrm + 1)); else kept "$wt: git worktree remove refused"; fi
done <<< "$list"

# --- branches (after the removals, so a removed worktree's branch is seen) ---
list=$(git worktree list --porcelain 2>/dev/null) || list=
if [ -z "$list" ]; then echo "FAILED: git worktree list failed after the worktree pass"; exit 1; fi
while IFS= read -r br; do
  case "$br" in worktree-agent-*) ;; *) continue ;; esac
  id=${br#worktree-agent-}
  case "$id" in ''|*[!a-z0-9]*) continue ;; esac
  nbr=$((nbr + 1))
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
  if [ -z "$common" ] || ! old_enough "$common/logs/refs/heads/$br"; then kept "branch $br: younger than $min minutes"; continue; fi
  if [ "$mode" != remove ]; then echo "WOULD-DELETE branch $br"; continue; fi
  if git branch -D "$br" >/dev/null 2>&1; then echo "DELETED branch $br"; ndel=$((ndel + 1)); else kept "branch $br: git branch -D failed"; fi
done < <(git for-each-ref --format='%(refname:short)' 'refs/heads/worktree-agent-*' 2>/dev/null)

echo "summary: $nwt agent worktrees, $nbr worktree-agent branches; removed $nrm, deleted $ndel, kept $nkept (mode $mode, min-age ${min}m)"
