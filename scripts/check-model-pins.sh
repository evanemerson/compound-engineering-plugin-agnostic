#!/usr/bin/env bash
# cepa model-pin check — read-only. Verifies that no subagent dispatch in
# this plugin's source can fall through to the invoking session's model
# tier. Run from the repo root. Never modifies anything.
#
#   Leg 1: every agent definition declares a model: whose value is in the
#   sanctioned tier set. Presence is not enough — the point is a CEILING,
#   so an unrecognized tier is a MISS even though a key exists.
#   Leg 2: dispatch instructions in command and skill bodies carry a pin
#   nearby, or an explicit prose-suppression marker.
#   Leg 3: a dispatch declared risk-conditional (autonomy §9d) names both
#   tiers IN THE MARKER, both are sanctioned, and the default tier costs
#   less than the elevated one. Leg 2 is satisfied by any ONE
#   sanctioned tier, so deleting the default half of a pair would
#   otherwise pass clean — the silent-regression class this repo keeps
#   shipping.
#
#   Leg 3's STATED LIMIT: it checks the pair's shape and direction, never
#   whether the values match the tier §9c's ladder mandates for that
#   dispatch. `default=haiku elevated=opus` passes — both sanctioned,
#   well ordered — while every ordinary run drops below §9c's sonnet.
#   Closing that needs a path→expected-tier table in this script, which is
#   the hardcoded-coupling class CLAUDE.md documents drifting three times.
#   So it is deliberately a human review obligation, recorded here rather
#   than left to look covered.
#
#   Leg 3 reads the MARKER, never the surrounding prose. An earlier cut
#   inferred the pair by counting distinct tier literals in the marker's
#   block, which failed three ways at once: a correct declaration written as
#   a blank-line-separated list MISSed (block scoping spans one boundary, not
#   two) and its cheapest remedy was DELETING the marker — turning leg 3 off
#   at that site; `haiku`+`sonnet` passed as happily as `opus`+`sonnet`,
#   so a silent downgrade of the elevated tier was green; and a tier
#   belonging to an unrelated neighbouring block counted toward the pair.
#   Counting tokens in prose cannot express "these two, in this direction."
#
#   Leg 4: every section citation — `§N` or `§N<letter>` — resolves to a
#   heading in the skill that owns it. Scope and stated limits live in
#   autonomy §9f — read them there.
#   Leg 5: every section-NAME citation resolves to a heading in the skill it
#   names. Unlike leg 4, its form, scope and stated limits live in its own
#   block below — read them there.
#
# Every leg fails the run. A warning channel that can never fail is not
# enforcement — so leg 2's escape hatch is an explicit, diff-reviewable
# marker on the line that needs it:
#
#     <!-- model-pin: prose -->
#
# Why legs 1 and 2 differ: registered agents make an omission greppable in
# frontmatter; generic subagents (a Task call seeded from a prompt
# template, no registered agent type) have no frontmatter to fall back on,
# so their pin lives in prose and only a heuristic can find it. See
# docs/solutions/logic-errors/unpinned-subagent-dispatches-inherit-the-session-model.md
set -u

ok()   { printf 'OK   %s\n' "$1"; }
miss() { printf 'MISS %s\n' "$1"; }
warn() { printf 'WARN %s\n' "$1"; }
info() { printf 'INFO %s\n' "$1"; }

# Diagnostics in a stable language. The traversal rule below keys on stderr
# being NON-EMPTY, not on its wording, so detection does not depend on this —
# but the message we quote should read the same everywhere.
export LC_ALL=C

# --- traversal ---------------------------------------------------------------
# EVERY file discovery in this script goes through here, and the reason is a
# regression this function exists to make impossible.
#
# `find` in a process substitution — `while read < <(find ...)` — throws away
# BOTH the exit status and stderr. When find can walk only part of a tree it
# prints `Permission denied`, skips that branch, exits 1, and returns a
# TRUNCATED but non-empty list. Every caller then sees a plausible file list
# and reports full coverage. Leg 4 used to be immune by accident: it walked
# with `grep -r`, whose exit 2 the code checked. Rewriting leg 4 to use `find`
# for symmetry with legs 1-3 adopted their blind spot instead, and an
# unreadable subtree holding an unpinned agent went from `1 MISS` to
# `0 MISS, 0 WARN — 5 of 5 roots`: the exact signature of the original leg-4
# defect, reintroduced by the fix for it.
#
# So: a traversal that could not complete is never a pass. Non-empty stderr is
# the predicate, which is strictly stronger than matching diagnostic text — it
# covers permission errors, symlink cycles, ELOOP chains, and anything else
# find learns to complain about, in any locale. This replaced a probe that
# grepped find's stderr for the word "loop": it missed permission errors and
# ELOOP entirely, and reported "filesystem loop" for any unreadable path whose
# NAME contained "loop".
#
# STATED LIMIT — the two halves of the predicate are not individually pinned
# by any control, and cannot be. Measured: every failure a FIXTURE can produce
# (permission denied, cycle, missing root) sets a non-zero exit AND writes
# stderr, so a control that removes either half still passes. Both are kept
# anyway, for the failures a fixture cannot stage: death by signal sets the
# status with no diagnostic, and a future find could warn at exit 0. Recorded
# here rather than left looking covered — this is the same "a control suite
# proves only the branch it exercises" shape the controls file is about, one
# level down.
TRAVERSE_FILES=()
TRAVERSE_ERR=''
traverse() {  # traverse <find args...> -> TRAVERSE_FILES[]; 1 and TRAVERSE_ERR on failure
  local _out _err _rc _f
  TRAVERSE_FILES=()
  TRAVERSE_ERR=''
  _out=$(mktemp) || { TRAVERSE_ERR='could not create a temp file'; return 1; }
  _err=$(mktemp) || { rm -f "$_out"; TRAVERSE_ERR='could not create a temp file'; return 1; }
  find "$@" -print0 >"$_out" 2>"$_err"
  _rc=$?
  if [ "$_rc" -ne 0 ] || [ -s "$_err" ]; then
    TRAVERSE_ERR="find exit ${_rc}: $(head -1 "$_err")"
    rm -f "$_out" "$_err"
    return 1
  fi
  while IFS= read -r -d '' _f; do TRAVERSE_FILES+=("$_f"); done < "$_out"
  rm -f "$_out" "$_err"
  return 0
}

# Directory discovery deduplicates by RESOLVED path. With `-L`, a symlinked
# `agents/` makes the same definitions reachable twice, which inflated
# `agent definitions checked` — an INFO line the control suite treats as
# coverage evidence. An inflated denominator is how a real coverage drop reads
# as normal.
dedup_resolved() {  # dedup_resolved <path...> -> TRAVERSE_FILES[] unique by realpath
  local -A _seen=()
  local _p _r _uniq=()
  for _p in "$@"; do
    _r=$(readlink -f -- "$_p" 2>/dev/null) || _r="$_p"
    [ -n "${_seen[$_r]:-}" ] && continue
    _seen[$_r]=1
    _uniq+=("$_p")
  done
  TRAVERSE_FILES=("${_uniq[@]+"${_uniq[@]}"}")
}

# The sanctioned tiers. `inherit` is deliberately absent: it is a choice to
# spend at the invoking session's tier. So is `fable` — the top tier is
# reserved for work a person opted into, never for automatic dispatch.
ALLOWED_TIERS='sonnet opus haiku'
# The markdown extension set, declared ONCE, and consumed by every
# file-selection site. Round 2 widened three of four sites with `*.markdown`
# and left legs 2-3 on `*.md`, which made a `.markdown` file readable by leg 4
# and invisible to the legs that check dispatch pins: an inverted
# conditional pair in one shipped as `0 MISS, 0 WARN`. That is the
# construct-vs-instance class CLAUDE.md documents, and this script had already
# been bitten once by an unscanned-file hole (see the leg 2-3 scan roots
# comment). Declare it here so a future widening cannot land at three sites
# out of four.
#
# Every site now selects files the same way — `find -L ... -type f` — so there
# is one syntax, not two. Leg 4 used `grep --include` until it turned out that
# `grep -R` opens whatever a symlink points at with no type check; see leg 4's
# root loop for why that is a hang, not a preference. Leg 4 extends this set
# with `sh yml yaml` at its own site.
MD_EXTS='md markdown'
find_name_args=()
for _e in $MD_EXTS; do
  [ "${#find_name_args[@]}" -eq 0 ] || find_name_args+=(-o)
  find_name_args+=(-name "*.${_e}")
done
SUPPRESS_MARKER='model-pin: prose'
# A dispatch that autonomy §9d may elevate declares both tiers IN the marker:
#
#     <!-- model-pin: risk-conditional default=sonnet elevated=opus -->
#
# Self-contained and single-line on purpose: the declaration cannot drift
# with prose reflow, and leg 3 can check the identity and direction of the
# pair. ANY `<words>-conditional` marker is read, whatever its case or spacing, so
# the retired mode-conditional spelling is a MISS, not unchecked (L3h, L3j).
CONDITIONAL_RE='model-pin:[[:space:]]*[A-Za-z-]+-conditional'
# Cost order, cheapest first. Used ONLY to assert default < elevated — an
# ordinary run must cost less than the one a risk signal elevates.
# This is the invariant behind the whole risk-conditional idea; without it
# the pin could be inverted and still pass as "a branch exists".
TIER_RANK_haiku=1
TIER_RANK_sonnet=2
TIER_RANK_opus=3
tier_rank() {
  case "$1" in
    haiku) printf '%s' "$TIER_RANK_haiku" ;;
    sonnet) printf '%s' "$TIER_RANK_sonnet" ;;
    opus) printf '%s' "$TIER_RANK_opus" ;;
    *) printf '0' ;;
  esac
}
# Block scoping replaces the old fixed-line window; see block_range().

misses=0
warns=0

echo "== cepa model-pin check: $(pwd) =="

# Agent directories are discovered, not hardcoded: a plugin split or a
# rename must surface as a changed count, never as a quiet zero.
if ! traverse -L plugins -type d -name agents; then
  miss "model-pin: agent-directory discovery failed (${TRAVERSE_ERR}) — a tree that could not be walked is not a pass"
  echo "-- 1 MISS, 0 WARN --"
  exit 1
fi
dedup_resolved "${TRAVERSE_FILES[@]+"${TRAVERSE_FILES[@]}"}"
mapfile -t AGENT_DIRS < <(printf '%s\n' "${TRAVERSE_FILES[@]+"${TRAVERSE_FILES[@]}"}" | grep -v '^$' | sort)
if [ "${#AGENT_DIRS[@]}" -eq 0 ]; then
  miss "no plugins/*/agents directory found — run from the plugin source repo root"
  echo "-- 1 MISS, 0 WARN --"
  exit 1
fi
info "agent directories: ${AGENT_DIRS[*]}"

# --- Leg 1: agent frontmatter ----------------------------------------------
# -L follows symlinked definitions; a symlink silently skipped is a file
# nobody checked. Both markdown extensions are matched for the same reason.
agent_count=0
if ! traverse -L "${AGENT_DIRS[@]}" \( "${find_name_args[@]}" \) -type f; then
  miss "model-pin: leg 1 discovery failed (${TRAVERSE_ERR}) — a tree that could not be walked is not a pass"
  misses=$((misses + 1))
fi
LEG1_FILES=("${TRAVERSE_FILES[@]+"${TRAVERSE_FILES[@]}"}")
while IFS= read -r f; do
  agent_count=$((agent_count + 1))

  if [ ! -r "$f" ]; then
    miss "model-pin: ${f} — unreadable (a file that cannot be checked is not a pass)"
    misses=$((misses + 1))
    continue
  fi

  # Normalize before parsing: a CRLF first line or a UTF-8 BOM otherwise
  # reads as "no frontmatter" and reports a pinned file as unpinned.
  fm_model=$(sed $'1s/^\xEF\xBB\xBF//; s/\r$//' "$f" 2>/dev/null |
    awk 'NR==1 && $0 !~ /^---[[:space:]]*$/{exit} NR==1{next} /^---[[:space:]]*$/{exit} /^model:/{print; exit}')

  if [ -z "$fm_model" ]; then
    miss "model-pin: ${f} — no model: key in frontmatter (dispatches at the invoking session's tier)"
    misses=$((misses + 1))
    continue
  fi

  # Strip the key, an inline # comment, surrounding quotes and whitespace,
  # then lowercase. `model: Inherit  # deliberate` must not read as a pin.
  value=$(printf '%s' "$fm_model" |
    sed 's/^model:[[:space:]]*//; s/[[:space:]]*#.*$//; s/^["'"'"']//; s/["'"'"']$//; s/[[:space:]]*$//' |
    tr '[:upper:]' '[:lower:]')

  case "$value" in
    ""|"~"|null)
      miss "model-pin: ${f} — model: is empty/null (resolves to the invoking session's tier)"
      misses=$((misses + 1)) ;;
    *)
      if printf '%s\n' $ALLOWED_TIERS | grep -qx -- "$value"; then
        ok "model-pin: ${f##*/} → ${value}"
      else
        miss "model-pin: ${f} — model: ${value} is not a sanctioned tier (${ALLOWED_TIERS// /, }); \`inherit\` rides the session's tier and the top tier is never dispatched automatically"
        misses=$((misses + 1))
      fi ;;
  esac
done < <(printf '%s\n' "${LEG1_FILES[@]+"${LEG1_FILES[@]}"}" | grep -v '^$' | sort)

if [ "$agent_count" -eq 0 ]; then
  miss "model-pin: agent directories exist but hold no agent definitions — check the path and extensions before trusting this run"
  misses=$((misses + 1))
fi
info "agent definitions checked: ${agent_count}"

# --- Leg 2: dispatch instructions in prose ---------------------------------
# The trigger set is deliberately broad. A false positive costs one
# suppression marker in a diff; a false negative is the defect this check
# exists to prevent.
DISPATCH_RE='[Dd]ispatch(es|ing)? (each|every|all|the selected|a Task|it|them)|generic sub-?agent|[Ss]ub-?agents? (are |is )?(dispatch|drafted|seeded|launch|spawn)|Task tool call|subagent_type|[Ll]aunch (these|ALL|all|each|every) |[Ss]pawn .*[Ss]ub-?agent|use .*[Ss]ub-?agents'
# A pin is `model:` followed by a sanctioned tier — NOT the bare string
# `model:`, which matches prose about pins and lets a genuinely unpinned
# dispatch hide in the files densest with pin documentation.
PIN_RE='model:[[:space:]]*`?('"${ALLOWED_TIERS// /|}"')'

# Scope a dispatch instruction to its own markdown block plus the block
# immediately after it — where an author actually writes the pin. A fixed
# ±N-line window is unusable here: the files densest with pin
# DOCUMENTATION are exactly the ones where a real unpinned dispatch would
# hide behind a `model: sonnet` belonging to unrelated prose nearby.
# Blocks are blank-line delimited. A pin in a PRECEDING block does not
# count — move it or mark the line.
block_range() {
  awk -v n="$2" '
    /^[[:space:]]*$/ { blank[NR]=1 }
    { last=NR }
    END {
      lo=1; for (i=n-1; i>=1; i--) if (blank[i]) { lo=i+1; break }
      e=last; for (i=n; i<=last; i++) if (blank[i]) { e=i-1; break }
      j=e+1; while (j<=last && blank[j]) j++
      hi=e; if (j<=last) { hi=last; for (i=j; i<=last; i++) if (blank[i]) { hi=i-1; break } }
      print lo, hi
    }' "$1"
}

scan_body() {
  local f="$1" ln grc hits range
  grep -c '' "$f" >/dev/null 2>&1 || { printf 'UNREADABLE\n'; return; }

  # A single NUL byte makes GNU grep treat the file as binary: the notice
  # goes to stderr (discarded below), stdout is empty, exit is 0 — so every
  # dispatch in the file reads as "no matches" and the run passes clean. The
  # readability probe above does not catch it. `-a` on the scanning greps
  # keeps them reading, and this check still reports the file as damaged
  # rather than silently scanning a file nobody meant to ship.
  # Detected by byte count, not by grepping for the byte: a bash string
  # cannot hold a NUL, so a `$'\0'` pattern is the EMPTY pattern — it matches
  # every file and reported the whole tree unreadable.
  if [ "$(tr -d '\000' < "$f" 2>/dev/null | wc -c)" -ne "$(wc -c < "$f" 2>/dev/null)" ]; then
    printf 'UNREADABLE\n'; return
  fi

  # grep exit 1 is "no matches"; anything higher is an error we must not
  # read as a clean file.
  #
  # STATED LIMIT — neither guard on the grep below (`-a`, and the exit>1 arm)
  # is reachable by any fixture, because the two probes above run first and
  # both read the whole file. A mode-000 file is refused by the readability
  # probe; a file holding a NUL is refused by the NUL probe; and under the
  # LC_ALL=C this script exports, a NUL is the ONLY thing that makes GNU grep
  # call a file binary — measured on grep 3.11, where a file carrying
  # 0x80/0xFF/0x01/0x1B and no NUL matches identically with and without `-a`.
  # What is left for these two is a file that becomes unreadable BETWEEN a
  # probe and this line, which no fixture can stage. Both are kept anyway: the
  # guards are redundant in BOTH directions (delete the readability probe and
  # the exit>1 arm catches the same file), and a guard that is shadowed today
  # is the one that matters the day the thing shadowing it moves.
  #
  # Leg 3 has no probe of its own, so its identical exit>1 arm IS reachable —
  # control L3f covers it, and the mutation sweep kills leg 3's arm while
  # leaving this one standing. That asymmetry is the measurement behind the
  # comment in scan_conditional: leg 3 must not lean on leg 2 reaching an
  # unreadable file first.
  hits=$(grep -naE "$DISPATCH_RE" "$f" 2>/dev/null)
  grc=$?
  if [ "$grc" -gt 1 ]; then printf 'UNREADABLE\n'; return; fi
  [ -n "$hits" ] || return 0

  while IFS= read -r line; do
    ln=${line%%:*}
    range=$(block_range "$f" "$ln")
    local scope
    scope=$(sed -n "${range% *},${range#* }p" "$f")
    grep -qE "$PIN_RE" <<<"$scope" && continue
    grep -qF "$SUPPRESS_MARKER" <<<"$scope" && continue
    printf '%s\n' "$ln"
  done <<< "$hits"
}

# --- Leg 3: risk-conditional dispatches declare both tiers -----------------
# Every rejection carries what it actually read, so a failure is actionable
# without reopening the diff.
scan_conditional() {
  local f="$1" ln hits grc line marker dflt elev rd re range scope

  # Same grep discipline as leg 2: exit 1 is "no markers", anything higher is
  # an error. Leg 3 must not lean on leg 2's readability probe catching the
  # same file first — that is an accident of loop order, not a guarantee.
  hits=$(grep -naE "$CONDITIONAL_RE" "$f" 2>/dev/null)
  grc=$?
  if [ "$grc" -gt 1 ]; then printf 'UNREADABLE\n'; return; fi
  [ -n "$hits" ] || return 0

  while IFS= read -r line; do
    ln=${line%%:*}
    marker=${line#*:}

    # The prose-suppression hatch applies here too. Leg 3 without a hatch
    # made documentation of the marker syntax into load-bearing CI content
    # whose only escape was deleting the marker being documented.
    range=$(block_range "$f" "$ln")
    scope=$(sed -n "${range% *},${range#* }p" "$f")
    grep -qF "$SUPPRESS_MARKER" <<<"$scope" && continue

    dflt=$(printf '%s' "$marker" |
      sed -n 's/.*[^a-z]default=\([a-z]*\).*/\1/p' | tr '[:upper:]' '[:lower:]')
    elev=$(printf '%s' "$marker" |
      sed -n 's/.*[^a-z]elevated=\([a-z]*\).*/\1/p' | tr '[:upper:]' '[:lower:]')

    if [ -z "$dflt" ] || [ -z "$elev" ]; then
      printf '%s\tmalformed\tdefault=%s elevated=%s\n' \
        "$ln" "${dflt:-MISSING}" "${elev:-MISSING}"
      continue
    fi

    rd=$(tier_rank "$dflt"); re=$(tier_rank "$elev")
    if [ "$rd" -eq 0 ] || [ "$re" -eq 0 ]; then
      printf '%s\tunsanctioned\tdefault=%s elevated=%s\n' "$ln" "$dflt" "$elev"
      continue
    fi
    if [ "$rd" -gt "$re" ] || [ "$dflt" = "$elev" ]; then
      printf '%s\tinverted\tdefault=%s elevated=%s\n' "$ln" "$dflt" "$elev"
      continue
    fi
  done <<< "$hits"
}

# Scanned tree. Leg 1's directories are DISCOVERED so a plugin split shows
# up as a changed count; legs 2-3 hardcoded `commands` + `skills`, which left
# `agents/**`, `references/**`, and the repo's own READMEs unscanned. A
# conditional marker placed in an unscanned file was checked by nothing
# and read as full compliance — verified by dropping one into
# agents/review/adversarial-reviewer.md and getting 0 MISS, 0 WARN. Scan all
# markdown under every plugin instead, for leg 1's stated reason.
if ! traverse -L plugins -mindepth 1 -maxdepth 1 -type d; then
  miss "model-pin: legs 2-3 discovery failed (${TRAVERSE_ERR}) — a tree that could not be walked is not a pass"
  misses=$((misses + 1))
fi
dedup_resolved "${TRAVERSE_FILES[@]+"${TRAVERSE_FILES[@]}"}"
mapfile -t SCAN_DIRS < <(printf '%s\n' "${TRAVERSE_FILES[@]+"${TRAVERSE_FILES[@]}"}" | grep -v '^$' | sort)
if [ "${#SCAN_DIRS[@]}" -eq 0 ]; then
  miss "model-pin: no plugins/* directory to scan for dispatch prose"
  misses=$((misses + 1))
fi
info "prose scan roots: ${SCAN_DIRS[*]:-none}"

for d in "${SCAN_DIRS[@]+"${SCAN_DIRS[@]}"}"; do
  [ -d "$d" ] || continue
  if ! traverse -L "$d" \( "${find_name_args[@]}" \) -type f; then
    miss "model-pin: legs 2-3 discovery failed under '${d}' (${TRAVERSE_ERR}) — a tree that could not be walked is not a pass"
    misses=$((misses + 1)); continue
  fi
  DIR_FILES=("${TRAVERSE_FILES[@]+"${TRAVERSE_FILES[@]}"}")
  while IFS= read -r f; do
    while IFS= read -r hit; do
      [ -n "$hit" ] || continue
      if [ "$hit" = "UNREADABLE" ]; then
        miss "model-pin: ${f} — unreadable during leg 2 scan (not a pass)"
        misses=$((misses + 1))
        continue
      fi
      warn "model-pin: ${f}:${hit} — dispatch instruction with no pin in its block or the next (pin it, or mark the line <!-- ${SUPPRESS_MARKER} -->)"
      warns=$((warns + 1))
    done < <(scan_body "$f")

    while IFS=$'\t' read -r cln ckind cdetail; do
      [ -n "$cln" ] || continue
      if [ "$cln" = "UNREADABLE" ]; then
        miss "model-pin: ${f} — unreadable during leg 3 scan (not a pass)"
        misses=$((misses + 1))
        continue
      fi
      case "$ckind" in
        malformed)
          miss "model-pin: ${f}:${cln} — a conditional marker must name both tiers as risk-conditional default=<tier> elevated=<tier> (read: ${cdetail}); autonomy §9d" ;;
        unsanctioned)
          miss "model-pin: ${f}:${cln} — risk-conditional names a tier outside ${ALLOWED_TIERS// /, } (read: ${cdetail}); autonomy §9b" ;;
        inverted)
          miss "model-pin: ${f}:${cln} — default tier must cost LESS than elevated (read: ${cdetail}); an equal or inverted pair is no Sonnet default, autonomy §9c-9d" ;;
      esac
      misses=$((misses + 1))
    done < <(scan_conditional "$f")
  done < <(printf '%s\n' "${DIR_FILES[@]+"${DIR_FILES[@]}"}" | grep -v '^$' | sort)
done

# --- Leg 4: section citations resolve ------------------------------------
# Cross-cutting policy is cited by sub-letter from ~10 files. Nothing verified
# that a cited §9c still names the thing the citing file assumes, so a future
# reorder or insert in the owning skill would silently invalidate the
# citations that make the consolidation work — the same silent-drift shape as
# the allowed-tools and hardcoded-count classes.
#
# SCOPE and STATED LIMITS live in `cepa:autonomy` §9f's does-NOT-cover table —
# read them there, not here. The one fact that belongs at this site because it
# constrains the CODE below: leg 4 checks that a citation RESOLVES to a
# heading — nothing more. Both anchor shapes are in scope: `§N<letter>` against
# a `### N<letter>.` heading, and bare `§N` against a `## N.` heading.
#
# §7 IS CHECKED, AND DELIBERATELY SO. The residual that deferred this widening
# for six weeks framed the open question as "how is §7 excluded by NUMBER",
# on the premise that §7's relay-point clauses need protecting from the leg.
# That premise was wrong, and the mistake is worth recording because it is
# cheap to repeat: it conflates THIS leg with a DIFFERENT one that does not
# exist. §9f's does-NOT-cover table rules out a leg that would flag *prose
# restatement* near a citation, and gives the reason there — read it there.
# Resolution is not restatement. A `§7` citation resolving to `## 7.` reads no surrounding
# prose and can never ask for a clause to be removed — it makes a future
# renumber of §7 fail LOUDLY instead of silently invalidating all 57 of its
# citations. Excluding §7 here would have been the only way to weaken those
# guards, not the way to protect them.
#
# Ownership is RESOLVED, not assumed. The anchor->skill index is built from
# every skill's own headings, so a second skill introducing lettered sections
# is covered with no edit here. An earlier cut hardcoded autonomy/SKILL.md,
# which made the check a property of one file's path.
CITE_ROOTS='plugins CLAUDE.md README.md .github scripts'
# The TOOLING root. Its citations are RESOLVED like any other, but they never
# count toward the zero-coverage floor (`floor_checked`, punch-list L111). This
# checker, its controls, the mutant registry and the sibling checkers all live
# here and cite real sections in their own comments, so a floor that counted
# them was met by the tooling in every tree that still held it. The first cut
# of L111 excluded only this file; review measured the floor still met by its
# siblings (7 rows from the controls' fixture strings alone). The corpus the
# floor protects is the policy prose: plugins, CLAUDE.md, README.md, .github.
# Per-root coverage was the other fix, and it is wrong here: a root may
# legitimately cite nothing (control 18). A root, not a path, on purpose: a
# path that stopped matching would silently re-admit the tooling, while a
# renamed root is already the 'does not exist' MISS. Pinned by control 29b.
CITE_FLOOR_SKIP='scripts'

# Anchors and qualifiers are matched case-insensitively and lowercased before
# lookup. `[A-Za-z]+` not `[a-z]`: a single-letter class makes grep -o truncate
# a two-letter anchor to its first letter, so a typo'd anchor validates against
# the wrong heading.
#
# The range tail is `-[0-9]+[A-Za-z]+`, NUMBERED AND LETTERED on both sides.
# An unnumbered tail swallowed ordinary hyphenated English: an anchor followed
# by a hyphen and a plain word (as in "the ...9c-style ladder") parsed as a
# range whose second endpoint was that word, inventing an anchor that resolves
# to nothing and failing the build on innocent prose. So the convention this
# enforces is that ranges are written fully numbered AND lettered; a range
# whose tail omits either checks only its first anchor. The one real range in
# this repo is `§9c-9d`, which satisfies both.
#
# THE ANCHOR'S LETTER IS OPTIONAL — `§[0-9]+[A-Za-z]*` — which is what brings
# bare `§N` into scope. THE TAIL'S LETTER IS NOT, and the asymmetry is the
# whole guard. The first cut of the bare-`§N` widening relaxed BOTH, reasoning
# that mandatory leading digits were enough because the seven live
# hyphenated-English shapes (`§7-stripped`, `§5-defensible`, `§8-resolved`,
# `§7-guarded`, `§7-grade`) carry no digit after the hyphen. True, and
# irrelevant: it ruled out the letter-after-hyphen shape while the same edit
# opened the DIGIT-after-hyphen shape: a bare anchor, a hyphen, then a year.
# That parsed as a range and MISSed on a phantom four-digit anchor — a merge
# gate failing on ordinary prose, in a repo that dates everything `YYYY-MM-DD`
# and writes bare section 7 constantly. The error even named an anchor absent
# from the author's text. Reproduced, then closed by restoring the tail's `+`;
# pinned by control B4.
#
# The examples above are spelled in words on purpose. Writing that year shape
# with a literal section sign makes it a REAL citation — this file is under
# `scripts/`, a citation root scanned whole, and leg 4 has no prose hatch. The
# first draft of this very comment did exactly that and MISSed on the phantom
# anchor it was describing. The checker caught its own documentation.
#
# NOTE for anyone documenting this leg: it has no prose-suppression hatch (legs
# 2 and 3 do). Every root is scanned whole, so an example anchor written with a
# literal section sign becomes a real citation and MISSes. Describe such
# examples in words. Recorded in autonomy §9f.
CITE_RE='(`?[A-Za-z0-9_.:-]+`?[[:space:]]+)?§[0-9]+[A-Za-z]*(-[0-9]+[A-Za-z]+)*'
declare -A ANCHOR_OWNERS
declare -A SKILL_NAMES
skill_files=0
anchor_count=0
if ! traverse -L plugins -path '*/skills/*/SKILL.md' -type f; then
  miss "model-pin: skill-index discovery failed (${TRAVERSE_ERR}) — a tree that could not be walked is not a pass"
  misses=$((misses + 1))
fi
SKILL_FILES=("${TRAVERSE_FILES[@]+"${TRAVERSE_FILES[@]}"}")
while IFS= read -r sk; do
  [ -r "$sk" ] || continue
  skill_files=$((skill_files + 1))
  sname=$(basename "$(dirname "$sk")" | tr '[:upper:]' '[:lower:]')
  SKILL_NAMES["$sname"]=1
  while IFS= read -r a; do
    [ -n "$a" ] || continue
    [ -n "${ANCHOR_OWNERS["$a"]:-}" ] || anchor_count=$((anchor_count + 1))
    # A SECOND SKILL claiming an anchor another skill already owns is a MISS,
    # not a silently accepted co-owner. Same skill twice is fine (a duplicate
    # heading in one file owns nothing new); a DIFFERENT skill is the defect.
    #
    # Why this is a hard failure rather than a warning. Widening the index to
    # `## N.` changed what a heading has to look like to become a policy
    # anchor. `### 9c.` is a shape nobody writes by accident. `## 1.` is a
    # shape ordinary numbered-step documentation writes constantly — so any
    # skill that adds a plain procedure silently registers as an owner of
    # anchors 1, 2, 3, and a wrong-owner citation naming that skill then
    # RESOLVES instead of missing. Measured both directions on identical
    # trees: a `grounding`-qualified bare citation MISSed at 1, then passed at
    # 0 once three `## N.` step headings were added to that skill.
    #
    # The reason a warning would not do: `anchors defined` is unchanged by the
    # collision — autonomy already owns 1/2/3, so the count stays at 16 either
    # way. There is no INFO delta, nothing in the diff, and nothing in the log.
    # The coverage loss is invisible by construction, which is precisely the
    # silent-pass class this checker exists to prevent. §9f's does-NOT-cover
    # row rests on "only this file defines numbered sections at either heading
    # level"; this guard is what keeps that premise true instead of merely
    # hoped for, and it fails loudly the moment it stops being true.
    case " ${ANCHOR_OWNERS["$a"]:-} " in
      *" $sname "*) : ;;
      *)
        if [ -n "${ANCHOR_OWNERS["$a"]:-}" ]; then
          miss "model-pin: anchor ${a} is defined by more than one skill (${ANCHOR_OWNERS["$a"]# } and ${sname}) — an unqualified citation to §${a} becomes ambiguous and a wrong-owner citation naming either one resolves clean; rename the heading, or give the section a lettered anchor"
          misses=$((misses + 1))
        fi ;;
    esac
    ANCHOR_OWNERS["$a"]="${ANCHOR_OWNERS["$a"]:-} $sname"
  # BOTH heading levels, because both anchor shapes are cited. `### N<letter>.`
  # defines a lettered sub-anchor; `## N.` defines the bare section it hangs
  # under. Matching only the first is what made every bare `§N` citation in the
  # repo — 75 §5, 57 §7, 25 §4, 21 §6 at the time this was widened — resolve
  # through nothing at all.
  #
  # The TRAILING PERIOD is load-bearing on both arms, and the level-2 arm
  # additionally forbids a letter. Together they keep the index to real policy
  # sections: `file-todos/SKILL.md` numbers its example findings `### 1` and
  # `### 2` with no period, which would otherwise register that skill as a
  # second owner of anchors 1 and 2 and make a genuinely broken `§1` resolve
  # against an example.
  done < <(sed $'1s/^\xEF\xBB\xBF//; s/\r$//' "$sk" 2>/dev/null |
    grep -aoE '^(### [0-9]+[A-Za-z]+|## [0-9]+)\.' 2>/dev/null |
    sed 's/^#* //; s/\.$//' | tr '[:upper:]' '[:lower:]')
done < <(printf '%s\n' "${SKILL_FILES[@]+"${SKILL_FILES[@]}"}" | grep -v '^$' | sort)

if [ "$skill_files" -eq 0 ]; then
  miss "model-pin: no plugins/*/skills/*/SKILL.md found — section citation targets unverifiable"
  misses=$((misses + 1))
fi

# Scan PER ROOT, and account for every one. A single scan over all roots
# returns matches from the survivors and hides a missing one — renaming a root
# away left the run at 0 MISS while the INFO line still reported the
# configured count. Three distinct outcomes, none collapsible: missing root,
# read error, and a root holding no scannable file.
#
# DISCOVERY IS `find -L ... -type f`, THE SAME IDIOM LEGS 1-3 USE, and that
# symmetry is load-bearing rather than tidiness. The obvious way to make leg 4
# follow symlinks is `grep -R`, and it is wrong: `grep -R` opens whatever a
# symlink points at, with no file-type check. A tracked symlink to `/dev/zero`
# or to a FIFO with no writer makes it block forever — verified, and verified
# that plain `grep -r` and `find -L -type f` both return immediately on the
# same fixture. This workflow runs on `pull_request`, so one file in one
# branch would have pinned a runner until the job timeout. `find -type f`
# resolves the link and tests the TARGET, so a symlinked regular file is still
# read (the point of the change) while devices, FIFOs and sockets are excluded
# by construction.
#
# The file list is also the coverage probe: zero MATCHES in a root is
# legitimate (a root whose prose cites no lettered section is fine, and
# asserting otherwise turned a copy edit into a red build), but zero FILES
# means nothing was scanned there, which is the real hazard.
#
# `-a` keeps grep reading a file containing a NUL byte; without it GNU grep
# calls the file binary, prints nothing to stdout, and exits 0 — every
# citation in it reads as absent.
CITE_EXTS="$MD_EXTS sh yml yaml"
cite_find_name_args=()
for _e in $CITE_EXTS; do
  [ "${#cite_find_name_args[@]}" -eq 0 ] || cite_find_name_args+=(-o)
  cite_find_name_args+=(-name "*.${_e}")
done

cite_raw=''
floor_raw=''
roots_scanned=0
# Every file of every root this loop ACCEPTS, for leg 5. Appended only after a
# root passed every check below, so a refused root (already a MISS here) is
# never re-read and never reported twice.
CITE_FILES=()
for r in $CITE_ROOTS; do
  if [ ! -e "$r" ]; then
    miss "model-pin: leg 4 citation root '${r}' does not exist — coverage shrank silently"
    misses=$((misses + 1)); continue
  fi
  if ! traverse -L "$r" \( "${cite_find_name_args[@]}" \) -type f; then
    miss "model-pin: leg 4 discovery failed on root '${r}' (${TRAVERSE_ERR}) — a subtree that could not be walked is not a pass"
    misses=$((misses + 1)); continue
  fi
  rfilelist=("${TRAVERSE_FILES[@]+"${TRAVERSE_FILES[@]}"}")
  # A non-empty list is not the same as something to read. Zero files means a
  # renamed directory or a stale extension set; zero BYTES across all of them
  # means the same thing with extra steps. The guard is also what keeps `grep`
  # from being called with no file operands, which makes it read STDIN — under
  # CI that is /dev/null, so the root would report as scanned having scanned
  # nothing.
  rbytes=0
  for _cf in "${rfilelist[@]+"${rfilelist[@]}"}"; do
    [ -s "$_cf" ] && { rbytes=1; break; }
  done
  if [ "${#rfilelist[@]}" -eq 0 ] || [ "$rbytes" -eq 0 ]; then
    miss "model-pin: leg 4 root '${r}' holds no non-empty scannable file (${CITE_EXTS// /, }) — nothing was scanned there"
    misses=$((misses + 1)); continue
  fi
  # `--` so a file named like an option is a path. The list is bounded by the
  # repo (this checker is source-repo-only), so ARG_MAX is not in play.
  rout=$(grep -ahoE "$CITE_RE" -- "${rfilelist[@]}" 2>/dev/null)
  rrc=$?
  if [ "$rrc" -gt 1 ]; then
    miss "model-pin: leg 4 read failed on root '${r}' (exit ${rrc}) — an unreadable root is not a pass"
    misses=$((misses + 1)); continue
  fi
  roots_scanned=$((roots_scanned + 1))
  CITE_FILES+=("${rfilelist[@]}")
  cite_raw="${cite_raw}${rout}"$'\n'
  case " $CITE_FLOOR_SKIP " in
    *" $r "*) : ;;
    *) floor_raw="${floor_raw}${rout}"$'\n' ;;
  esac
done
cite_raw=$(printf '%s' "$cite_raw" | grep -v '^$' | sort -u)
floor_raw=$(printf '%s' "$floor_raw" | grep -v '^$' | sort -u)

# One preceding token is captured so a citation can NAME its owner. It counts
# as a qualifier only when it matches a real skill name (below); ordinary prose
# sits directly before an anchor constantly ("per §9a", "the §2b", "tier §9c")
# and treating those as owner claims would MISS dozens of clean citations. The
# charset is the qualifier's only bound, so it is also its sanitization: no
# spaces, no leading dash, no path separators.
#
# A FUNCTION, because the floor below needs the rows of two inputs: the floor
# roots, and the matches seen ONLY in the tooling root. Each match is parsed
# once (parsing every match twice cost about 55% of the checker's runtime).
# Two copies of this parse would drift; the body keeps its column so the loop
# reads as before. Sets the global `cite_pairs`.
cite_pairs_of() {  # cite_pairs_of <raw matches, one per line>
cite_pairs=''
while IFS= read -r m; do
  [ -n "$m" ] || continue
  qual=${m%%§*}
  rest=$(printf '%s' "${m#*§}" | tr '[:upper:]' '[:lower:]')
  qual=$(printf '%s' "$qual" | tr -d '`' |
    sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | tr '[:upper:]' '[:lower:]')
  case "$qual" in -*) qual='' ;; esac
  qual=${qual##*:}
  # Expand a hyphen-joined range (§9c-9d) into independent anchors. Without
  # this the second half of every range is verified by nothing — and one such
  # range lives in this script's own leg-3 message.
  first_num=''
  IFS='-' read -r -a parts <<< "$rest"
  for p in "${parts[@]}"; do
    [ -n "$p" ] || continue
    case "$p" in
      [0-9]*[a-z]) first_num=$(printf '%s' "$p" | sed 's/[a-z]*$//') ;;
      # All digits — a BARE anchor (`§7`, `§5`). This arm is what makes the
      # widened CITE_RE actually reach the check, and its absence is not a
      # theoretical hazard: the first cut of that widening changed only the
      # regex, and every bare anchor then fell through to `*) continue` below
      # and was DISCARDED before the lookup. The run reported `0 MISS` with an
      # INFO line claiming 34 pairs, while the checking loop received exactly
      # one — a green build that verified almost nothing. Caught only by
      # planting a broken bare anchor and watching it pass.
      *[0-9]) first_num="$p" ;;
      # STATED LIMIT — this bare-letter arm is unreachable from CITE_RE, which
      # requires digits on BOTH sides of every hyphen, so every part arriving
      # here begins with a digit. Verified by instrumenting the arm and running
      # the checker over this repo: zero firings across every citation it
      # found. It is kept because it is the correct handling the moment the
      # range tail is widened to accept a bare `-d`, and a widening that had to
      # invent this logic at the same time is precisely how the round-2
      # extension hole happened. No control can reach it until then.
      [a-z]*) p="${first_num}${p}" ;;
      *) continue ;;
    esac
    # `|` and NOT a tab: tab is IFS whitespace, so `read` collapses a leading
    # empty field and an UNQUALIFIED citation ("(§9c", line-initial "§9c")
    # arrives with the anchor in the qualifier slot and an empty anchor —
    # which the loop below then skips. That silently dropped every unqualified
    # citation in the repo, including CLAUDE.md's own §9a-§9f block. The
    # qualifier charset cannot contain `|`.
    cite_pairs="${cite_pairs}${qual}|${p}"$'\n'
  done
done <<< "$1"

cite_pairs=$(printf '%s' "$cite_pairs" | grep -v '^$' | sort -u)
}

# The floor's rows: pairs cited outside the tooling root (CITE_FLOOR_SKIP).
# Both raw sets are `sort -u` under the exported LC_ALL=C, as comm needs.
cite_pairs_of "$floor_raw"
floor_pairs=$cite_pairs
declare -A FLOOR_PAIRS=()
while IFS='|' read -r q a; do
  [ -n "${a:-}" ] && FLOOR_PAIRS["${q}|${a}"]=1
done <<< "$floor_pairs"
cite_pairs_of "$(comm -23 <(printf '%s\n' "$cite_raw") <(printf '%s\n' "$floor_raw"))"
cite_pairs=$(printf '%s\n%s\n' "$floor_pairs" "$cite_pairs" | grep -v '^$' | sort -u)

checked=0
floor_checked=0
while IFS='|' read -r q a; do
  [ -n "${a:-}" ] || continue
  checked=$((checked + 1))
  [ -n "${FLOOR_PAIRS["${q}|${a}"]:-}" ] && floor_checked=$((floor_checked + 1))
  owners="${ANCHOR_OWNERS["$a"]:-}"
  # Name the heading the author actually has to write. A bare anchor lives at
  # `## N.` and a lettered one at `### N<letter>.`, so a fixed '###' in this
  # message would hand every bare-anchor MISS the wrong remedy — and being
  # wrong in the failure path is where it costs the most, since that text is
  # the only instruction the person reading a red build gets.
  case "$a" in
    *[a-z]) want="### ${a}." ;;
    *)      want="## ${a}." ;;
  esac
  if [ -n "$q" ] && [ -n "${SKILL_NAMES["$q"]:-}" ]; then
    # Qualified: the citation names its owner, so check THAT skill.
    case " $owners " in
      *" $q "*) : ;;
      *)
        miss "model-pin: §${a} is cited as \`${q}\` §${a} but ${q}/SKILL.md has no '${want}' heading — a citation that resolves to nothing"
        misses=$((misses + 1)) ;;
    esac
  else
    # Unqualified: any skill defining the anchor resolves it (autonomy §9f
    # records the ambiguity this accepts).
    if [ -z "$owners" ]; then
      miss "model-pin: §${a} is cited but no plugins/*/skills/*/SKILL.md has a '${want}' heading — a citation that resolves to nothing"
      misses=$((misses + 1))
    fi
  fi
done <<< "$cite_pairs"

# Counted from rows that actually reached the check, never from the raw match
# set — an INFO line that counts rows nothing looked at is how a coverage hole
# reports as coverage. Two arms: nothing checked at all, and nothing checked
# outside the tooling root (see CITE_FLOOR_SKIP).
if [ "$checked" -eq 0 ] && [ "$skill_files" -gt 0 ]; then
  miss "model-pin: leg 4 checked no section citation — a scan that verifies nothing is not a pass"
  misses=$((misses + 1))
elif [ "$floor_checked" -eq 0 ] && [ "$skill_files" -gt 0 ]; then
  miss "model-pin: leg 4 checked no section citation outside the tooling root (${CITE_FLOOR_SKIP}) — the checkers citing their own comments is not coverage"
  misses=$((misses + 1))
fi

info "section citations checked: ${checked} distinct (qualifier, anchor) pairs (${floor_checked} outside ${CITE_FLOOR_SKIP}) across ${roots_scanned} of $(printf '%s\n' $CITE_ROOTS | grep -c .) roots; ${anchor_count} anchors defined by ${skill_files} skill files"

# --- Leg 5: section-NAME citations resolve ----------------------------------
# Leg 4 resolves NUMBERED anchors. A skill section cited by NAME had no check
# at all, so renaming or demoting a heading rotted every pointer to it with no
# failure anywhere. That is the known cost of citing instead of restating, and
# checking that a citation resolves is the third part of the contract in
# docs/solutions/logic-errors/cross-cutting-policy-must-be-cited-once-not-restated-at-every-site.md.
# Residual 2c in memory/tasks.d/2026-09-26-forced-phi-scrub-verification.md is
# the plan, the plan review, and the measurement behind every choice below.
#
# THE CITATION FORM — this block is its one home; cite it, never restate it.
# A section-name citation is a skill's qualified name, optionally the word
# `skill's`, then the cited heading's own `#` level and title, each in
# backticks, with nothing but whitespace between them: for example the
# `cepa:brain` skill's `## Compliance` section. The qualifier's backticks are
# optional. A line break inside a paragraph counts as whitespace, so the
# tokens may sit on separate lines.
#
# WHY A REQUIRED FORM. The same backticked heading literal also names a section
# a REPO declares in its own cepa.local.md — a condition about a repo, with no
# heading here to resolve. No heuristic separates the two senses, and a leg
# that flagged the repo sense everywhere would be turned off. The qualifier
# next to the literal is what separates them: the repo sense never has one.
#
# RESOLUTION. Only a qualifier `<plugin>:<skill>` whose plugin is a directory
# under plugins/ is matched at all. Within one, a skill with no SKILL.md is a
# MISS. The title resolves against a heading of the SAME level, outside code
# fences, whose text equals the title or begins with it followed by ` — ` or
# ` (`, so a heading may carry a subtitle that citations do not repeat. A bare
# prefix of a title does not resolve. A citation that matches more than one
# heading in its skill is a MISS: a sibling such as a "legacy" variant would
# otherwise keep it green after the real heading is renamed away.
#
# JOINING. Each file is read whole, so a citation may wrap. Leading
# indentation is dropped. A blank line ends a paragraph, and nothing joins
# across it. In .sh, .yml and .yaml, a continuation line's `#` comment marker
# is dropped too, and a marker-only `#` line also ends a paragraph. In
# markdown, a continuation line's blockquote `>` is dropped, a `>`-only line
# ends a paragraph, and a lone `#` marker is dropped (a shell comment inside a
# fenced block); `##` is a heading and is never dropped. Citations inside
# fences ARE citations, in every root: a fenced block in a command file is a
# template an agent follows, so its pointers must resolve. Only the INDEX
# leaves fences out.
#
# FENCES. A fence opens on a line whose first non-blank characters are three or
# more backticks or tildes, and closes only on a run of the SAME character at
# least as long, with nothing after it. A four-backtick fence can therefore
# wrap a three-backtick example. An unterminated fence is a MISS, because
# every heading after it would silently leave the index.
#
# THE NEAR-MISS HALF. The required form helps only if the old prose form
# cannot come back unseen. A skill name directly before the word `skill's`,
# then words that are not a heading literal, then the word `section`, is a
# MISS: it names a section nothing can resolve. Described in words on purpose:
# this file sits under `scripts/`, a scanned root, so a literal example of a
# broken or prose-form citation anywhere in it would be a real finding — the
# trap leg 4's header records for its own examples. The controls and the
# mutant registry build every such string at runtime for the same reason.
#
# SCOPE — the whole skill family, discovered from the SAME SKILL.md list leg 4
# indexes; no skill is named here. Leg 5 reads only CITE_FILES, the files leg
# 4's root loop accepted, so the two legs scan one root set by construction
# and leg 5 never walks a tree itself. A root leg 4 refused is already a MISS
# and is not reported twice.
#
# STATED LIMITS — a green leg 5 does not mean:
#   - every section reference is checked. Only the form above and the
#     near-miss shapes are seen. "The X heading" and a heading literal with no
#     qualifier are invisible. Widening the near-miss arm further was
#     deferred: a wider trigger reaches prose that names no section at all.
#     It already skips "this/that/each/every/next/own section", which names
#     the citer's own section, and stops at `,;:` and `.`.
#   - headings outside SKILL.md resolve. A skill's references/ files are not
#     indexed; a citation into one MISSes, which is loud, not silent.
#   - every heading can be cited. Only levels 2-4 are indexed, and a title
#     that contains a backtick cannot be written in the form.
#   - fences are parsed as CommonMark does. Indented code blocks, and a fence
#     inside a block quote, are not modelled.
#   - the cited section still SAYS what the citer assumes. Like leg 4, this
#     checks resolution only.
#   - every near-form shape is seen. Invisible: a bold qualifier, an
#     upper-case qualifier, plugin or skill name (leg 4 folds case; leg 5
#     does not), a possessive with no `skill's`, and "the X skill's section
#     on Y". A curly apostrophe IS accepted.
#   - a heading inside an HTML comment is retired. It is still indexed, so a
#     commented-out section keeps its citations green.
#   - the became-unreadable arm is pinned by a control. STATED LIMIT: leg 4
#     refuses any root it cannot read, so a file leg 5 receives can turn
#     unreadable only by a race no fixture can stage.
#   - its two pipeline-failure arms are pinned by any control. STATED LIMIT:
#     no fixture can make sed, awk or grep fail on a file leg 4 has just read
#     (both arms were proven on 2026-10-04 with a PATH stub that fails sed
#     for one file — each arm then MISSes), so they are recorded here rather
#     than left looking covered.
#   - leg 4 agrees with it about headings. Leg 4's anchor index is not
#     fence-aware; leg 5's is. A numbered heading inside a fence counts for
#     leg 4 and not for leg 5.
declare -A SECTION_HITS SKILL_PATH LEG5_SEEN INDEX_FAILED
# The fence-aware heading index, as one awk program (rules in FENCES above).
L5_INDEX_AWK='
    {
      line = $0; t = line; sub(/^[ \t]+/, "", t)
      if (infence) {
        if (substr(t, 1, length(fence)) == fence) {
          rest = substr(t, length(fence) + 1)
          while (substr(rest, 1, 1) == fc) rest = substr(rest, 2)
          if (rest ~ /^[ \t]*$/) infence = 0
        }
        next
      }
      if (t ~ /^(```|~~~)/) {
        fc = substr(t, 1, 1); n = 0
        while (substr(t, n + 1, 1) == fc) n++
        if (fc == "`" && index(substr(t, n + 1), "`")) next
        fence = ""; for (i = 0; i < n; i++) fence = fence fc
        infence = 1; next
      }
      if (line ~ /^(##|###|####) /) {
        sub(/[ \t]+#+[ \t]*$/, "", line); sub(/[ \t]+$/, "", line)
        print line
      }
    }
    END { if (infence) print "UNTERMINATED-FENCE" }'
# ONE key builder for both sides of the lookup, so the index and the citation
# cannot disagree about what a key is — and so the level stays part of it.
l5key() { L5KEY="${1}|${2}|${3}"; }
leg5_plugins=''
leg5_skills=''
headings_indexed=0
leg5_skill_files=0
# `while read` over a here-string, NOT a pipe: the loop body must update the
# arrays above in THIS shell.
while IFS= read -r sk; do
  [ -n "$sk" ] || continue
  if [ ! -r "$sk" ]; then
    miss "model-pin: leg 5: ${sk} is unreadable, so none of its headings can resolve a citation"
    misses=$((misses + 1)); continue
  fi
  sdir=$(dirname "$sk")
  # Validated RAW, never lowercased first: a folded name would resolve a
  # citation against a directory that does not exist under that spelling.
  sname=$(basename "$sdir")
  pname=$(basename "$(dirname "$(dirname "$sdir")")")
  case "${pname}${sname}" in
    *[!a-z0-9-]*)
      miss "model-pin: leg 5: ${sk} has a plugin or skill name outside [a-z0-9-], so no citation can name it"
      misses=$((misses + 1)); continue ;;
  esac
  q="${pname}:${sname}"
  # The index is captured with the exit status of BOTH stages, never read
  # through a bare process substitution, which discards it. A failed index
  # used to read as a skill with no headings: every citation into it then
  # blamed the CITER, and a skill nothing cites reported nothing at all.
  idx=$(sed $'1s/^\xEF\xBB\xBF//; s/\r$//' "$sk" 2>/dev/null | awk "$L5_INDEX_AWK"; printf '\n%s' "${PIPESTATUS[*]}")
  idx_rc=${idx##*$'\n'}; idx=${idx%$'\n'*}
  if [ "$idx_rc" != '0 0' ]; then
    miss "model-pin: leg 5: indexing ${sk} failed (sed/awk exit ${idx_rc}) — an index that could not be built is not a pass"
    misses=$((misses + 1)); INDEX_FAILED["$q"]=1; continue
  fi
  SKILL_PATH["$q"]="$sk"
  leg5_skill_files=$((leg5_skill_files + 1))
  sk_headings=0
  case "|${leg5_plugins}|" in *"|${pname}|"*) : ;; *) leg5_plugins="${leg5_plugins:+${leg5_plugins}|}${pname}" ;; esac
  case "|${leg5_skills}|" in *"|${sname}|"*) : ;; *) leg5_skills="${leg5_skills:+${leg5_skills}|}${sname}" ;; esac
  while IFS= read -r hl; do
    if [ "$hl" = 'UNTERMINATED-FENCE' ]; then
      miss "model-pin: leg 5: ${sk} opens a code fence it never closes — every heading after it is missing from the index"
      misses=$((misses + 1)); continue
    fi
    [ -n "$hl" ] || continue
    lvl=${hl%% *}
    title=${hl#* }
    headings_indexed=$((headings_indexed + 1))
    sk_headings=$((sk_headings + 1))
    # One heading counts once per distinct key, however many of its truncated
    # forms coincide.
    l5key "$q" "$lvl" "$title"; k_full=$L5KEY
    l5key "$q" "$lvl" "${title%% — *}"; k_dash=$L5KEY
    l5key "$q" "$lvl" "${title%% (*}"; k_paren=$L5KEY
    SECTION_HITS["$k_full"]=$(( ${SECTION_HITS["$k_full"]:-0} + 1 ))
    [ "$k_dash" = "$k_full" ] || SECTION_HITS["$k_dash"]=$(( ${SECTION_HITS["$k_dash"]:-0} + 1 ))
    [ "$k_paren" = "$k_full" ] || [ "$k_paren" = "$k_dash" ] ||
      SECTION_HITS["$k_paren"]=$(( ${SECTION_HITS["$k_paren"]:-0} + 1 ))
  done <<< "$idx"
  # Every skill has at least one heading. Zero means the index read nothing
  # from a file it was told to read — the same signal as a failed index.
  if [ "$sk_headings" -eq 0 ]; then
    miss "model-pin: leg 5: ${sk} yields no heading outside code fences — nothing in it can be cited"
    misses=$((misses + 1))
  fi
done <<< "$(printf '%s\n' "${SKILL_FILES[@]+"${SKILL_FILES[@]}"}" | grep -v '^$' | sort)"

leg5_checked=0
leg5_files=0
if [ -n "$leg5_plugins" ]; then
  # The join turns a paragraph break into this byte (JOINING, above). No class
  # below may cross it, or a match can span two paragraphs.
  L5P=$'\x01'
  # A straight or a curly apostrophe; under LC_ALL=C the curly one is matched
  # as its three UTF-8 bytes.
  L5AP="('|’)"
  LEG5_FORM_RE="\`?(${leg5_plugins}):[a-z0-9][a-z0-9-]*\`?([[:space:]]+skill${L5AP}s)?[[:space:]]+\`(##|###|####) [^\`${L5P}]+\`"
  # The near-miss arm: a word boundary before the skill name, then either plain
  # words that stop at sentence punctuation, or a backticked title with no `#`
  # (the half-converted form), then `section`.
  LEG5_NEAR_RE="(^|[^a-z0-9-])\`?((${leg5_plugins}):)?(${leg5_skills})\`?[[:space:]]+skill${L5AP}s[[:space:]]+([^\`.,;:[:space:]${L5P}][^\`.,;:${L5P}]{0,59}|\`[^\`#${L5P}][^\`${L5P}]*\`)[[:space:]]section"
  for f in "${CITE_FILES[@]+"${CITE_FILES[@]}"}"; do
    if [ ! -r "$f" ]; then
      miss "model-pin: leg 5: ${f} became unreadable after leg 4 read it — an unread file is not a pass"
      misses=$((misses + 1)); continue
    fi
    leg5_files=$((leg5_files + 1))
    # brk: what a paragraph-ending line may hold. cont: the marker dropped from
    # a continuation line. Markdown drops a blockquote's `>` and a lone `#`
    # comment marker (a fenced shell block), never `##`, which is a heading.
    case "$f" in
      *.sh|*.yml|*.yaml) brk='[ \t]*#*[ \t]*'; cont='(#+[ \t]+)?' ;;
      *) brk='[ \t]*(>[ \t]*)*'; cont='((>[ \t]?)+|#[ \t]+)?' ;;
    esac
    # Captured with every stage's exit status, for the reason the index gives.
    # grep's 1 is "no match" and is normal; anything else from any stage means
    # this file was not scanned, which leg 5's global checked==0 guard cannot
    # see while any other file still yields a citation.
    scan=$(sed $'1s/^\xEF\xBB\xBF//; s/\r$//' "$f" 2>/dev/null |
      sed -zE "s/\n(${brk}\n)+/\x01/g; s/[ \t]*\n[ \t]*${cont}/ /g" 2>/dev/null |
      grep -aoE -e "$LEG5_FORM_RE" -e "$LEG5_NEAR_RE" 2>/dev/null; printf '\n%s' "${PIPESTATUS[*]}")
    scan_rc=${scan##*$'\n'}; scan=${scan%$'\n'*}
    case "$scan_rc" in
      '0 0 0'|'0 0 1') : ;;
      *)
        miss "model-pin: leg 5: scanning ${f} failed (sed/sed/grep exit ${scan_rc}) — a file that was not scanned is not a pass"
        misses=$((misses + 1)); continue ;;
    esac
    while IFS= read -r m; do
      [ -n "$m" ] || continue
      case "$m" in
        *section)
          m=${m#[!\`a-z0-9]}
          # "this section" and its siblings name the CITER's own section.
          case "$m" in
            *[[:space:]]this\ section|*[[:space:]]that\ section|*[[:space:]]each\ section|*[[:space:]]every\ section|*[[:space:]]next\ section|*[[:space:]]own\ section) continue ;;
          esac
          [ -n "${LEG5_SEEN["near|${f}|${m}"]:-}" ] && continue
          LEG5_SEEN["near|${f}|${m}"]=1
          miss "model-pin: leg 5: ${f} names a skill section in prose (\"${m}\") — nothing can resolve it; write the qualifier and the heading's own level and title in backticks (form: leg 5's header in scripts/check-model-pins.sh)"
          misses=$((misses + 1)); continue ;;
      esac
      q=${m#\`}; q=${q%%[\`[:space:]]*}
      h=${m##*[[:space:]]\`}; h=${h%\`}
      lvl=${h%% *}; title=${h#* }
      title=$(printf '%s' "$title" | sed 's/[[:space:]]*$//')
      [ -n "${LEG5_SEEN["form|${f}|${q}|${lvl}|${title}"]:-}" ] && continue
      LEG5_SEEN["form|${f}|${q}|${lvl}|${title}"]=1
      leg5_checked=$((leg5_checked + 1))
      # Already a MISS at the index; a second one here would name the wrong
      # cause ("no SKILL.md") for a file that exists.
      [ -n "${INDEX_FAILED["$q"]:-}" ] && continue
      if [ -z "${SKILL_PATH["$q"]:-}" ]; then
        miss "model-pin: leg 5: ${f} cites \`${q}\` \`${lvl} ${title}\` but there is no plugins/${q%%:*}/skills/${q#*:}/SKILL.md — a citation that resolves to nothing"
        misses=$((misses + 1)); continue
      fi
      l5key "$q" "$lvl" "$title"
      hits=${SECTION_HITS["$L5KEY"]:-0}
      if [ "$hits" -eq 0 ]; then
        miss "model-pin: leg 5: ${f} cites \`${q}\` \`${lvl} ${title}\` but ${SKILL_PATH["$q"]} has no '${lvl} ${title}' heading outside code fences — a citation that resolves to nothing"
        misses=$((misses + 1))
      elif [ "$hits" -gt 1 ]; then
        miss "model-pin: leg 5: ${f} cites \`${q}\` \`${lvl} ${title}\`, which matches ${hits} headings in ${SKILL_PATH["$q"]} — an ambiguous citation; give one of them a distinct title"
        misses=$((misses + 1))
      fi
    done <<< "$scan"
  done
fi

# Counted from citations that reached the lookup, never from raw matches.
if [ "$leg5_checked" -eq 0 ] && [ "$leg5_skill_files" -gt 0 ]; then
  miss "model-pin: leg 5 checked no section-name citation — a scan that verifies nothing is not a pass"
  misses=$((misses + 1))
fi

info "section-name citations checked: ${leg5_checked} distinct (file, citation) pairs across ${leg5_files} files; ${headings_indexed} headings indexed from ${leg5_skill_files} skill files"

# --- verdict ---------------------------------------------------------------
echo "-- ${misses} MISS, ${warns} WARN --"
if [ "$misses" -gt 0 ] || [ "$warns" -gt 0 ]; then
  echo "FAIL: a dispatch can run at the invoking session's tier, or a check could not run."
  exit 1
fi
exit 0
