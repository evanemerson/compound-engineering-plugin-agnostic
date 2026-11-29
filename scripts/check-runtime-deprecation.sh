#!/usr/bin/env bash
# Runs the `runtime-deprecation` job's one `run:` block from
# .github/workflows/model-pins.yml against a stubbed `gh`, case by case
# (punch-list L109). The block is extracted with yaml.safe_load, never copied,
# so a case tests the shipped text. Each case runs it under `bash -e`
# (GitHub's default shell) in its own process, with a `gh` stub first on
# PATH that serves canned API output and logs every call and every write.
#
# What the cases pin: which events may write to the tracking issue (only a
# push to the default branch), that a clean pass closes it there and nowhere
# else, that a QUALIFIED or UNVERIFIED pass never closes it, that it closes
# only when every workflow that last hit was read again, and that the
# escalation `exit 1` is reachable only on that push. The block's header
# comment owns the reasons; this file only measures them.
#
# Then each MUTANT (one substitution in a copy of the block) must turn its
# NAMED case red — not merely any case, so a mutant that crashes every case
# proves nothing about the guard it names. A mutant whose anchor is not found
# exactly once is a MISS: the block changed shape.
#
# STATED LIMITS: the stub ignores `--jq` and returns what each filter would
# have produced, so the jq programs are not executed here. The `jq-shape`
# case only asserts that the issue lookup's program matches by
# `env.ISSUE_TITLE` and the bot login and never splices the title. The
# filters were run once against the live API when written:
#
#     ISSUE_TITLE='mutation sweep is failing' gh api \
#       'repos/{owner}/{repo}/issues?state=all&creator=github-actions%5Bbot%5D&per_page=100' \
#       --jq '<find_issue filter>'          # -> 61<TAB>2026-09-21T14:34:38Z
#
# Re-run that by hand after editing any filter. Network, rate limits,
# concurrent runs and more than 100 open bot issues are not modeled.
#
# Output: a `MISS` line per failure, a `killed mutant` line per mutant, and
# two trailers, `-- N/M cases passed --` and `-- N/M mutants killed --`.
# rc 0 only when every case passes and every mutant is killed by its case.
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
wf="$here/../.github/workflows/model-pins.yml"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# --- extract the block and the step's static env --------------------------
if ! python3 -I - "$wf" "$work" <<'PY'
import sys, yaml, shlex
wf, out = sys.argv[1], sys.argv[2]
doc = yaml.safe_load(open(wf))
steps = doc["jobs"]["runtime-deprecation"]["steps"]
step = [s for s in steps if s.get("name") == "Runtime deprecation observer"]
if len(step) != 1:
    sys.exit("expected exactly one 'Runtime deprecation observer' step, found %d" % len(step))
step = step[0]
open(out + "/block.sh", "w").write(step["run"])
with open(out + "/env.sh", "w") as f:
    for k, v in step.get("env", {}).items():
        v = str(v)
        if "${{" in v:      # GH_TOKEN: an expression, stubbed below
            continue
        f.write("export %s=%s\n" % (k, shlex.quote(v)))
PY
then
  printf 'MISS  extract — could not extract the run block (is PyYAML installed?)\n'
  printf -- '-- 0/1 cases passed --\n'
  exit 1
fi
# The cases read the same bound and title the job does.
. "$work/env.sh"
case "${ESCALATE_AFTER_DAYS:-}" in ''|*[!0-9]*)
  printf 'MISS  extract — ESCALATE_AFTER_DAYS is not a number: %s\n' "${ESCALATE_AFTER_DAYS:-unset}"
  exit 1 ;;
esac
bound=$ESCALATE_AFTER_DAYS

# --- the gh stub ------------------------------------------------------------
# Scenario files in $STUB:
#   annotations / annotations_p2  messages on page 1 / page 2 (page 2 is served
#                                 only with --paginate)
#   annotations_fail, issue_fail, comments_fail, close_fail, comment_fail
#   issue          tsv number<TAB>created_at of the oldest open bot issue
#   comment_ids    the hit-workflow-ids of the newest hit comment
#   body_ids       the hit-workflow-ids in the issue body
#   no_runs        no completed run for any workflow
#   two_wf         a second workflow (id 2) whose run is stale
mkdir -p "$work/bin"
cat > "$work/bin/gh" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$STUB/calls.log"
[ "${1:-}" = api ] || { echo "stub: only 'gh api' is modeled: $*" >&2; exit 2; }
shift
method=GET; path=""; fields=""; bodyfile=""; title=""; paginate=no
while [ $# -gt 0 ]; do
  case "$1" in
    -X) method=$2; shift 2 ;;
    --jq) printf '%s\n' "$2" >> "$STUB/jq.log"; shift 2 ;;
    --paginate) paginate=yes; shift ;;
    -F) case "$2" in body=@*) bodyfile=${2#body=@} ;; esac
        fields="$fields ${2%%=*}"; shift 2 ;;
    -f) case "$2" in title=*) title=${2#title=} ;; esac
        fields="$fields $2"; shift 2 ;;
    *) [ -z "$path" ] && path=$1; shift ;;
  esac
done
# A write's body must exist and be non-empty; summarize it for the log.
summary() {
  [ -s "$bodyfile" ] || { echo "EMPTY-BODY"; return; }
  if grep -q '^Closed:' "$bodyfile"; then echo closed-note
  else printf 'ids=%s' "$(sed -n 's/^hit-workflow-ids: *//p' "$bodyfile")"; fi
}
r="repos/o/r"
case "$method $path" in
  "GET $r") echo main ;;
  "GET $r/commits/main") echo tipsha ;;
  "GET $r/actions/workflows")
    printf '1\tci\n'; [ -e "$STUB/two_wf" ] && printf '2\tw2\n'; true ;;
  "GET $r/actions/workflows/1/runs"*)
    [ -e "$STUB/no_runs" ] || printf '100\ttipsha\t200\n' ;;
  "GET $r/actions/workflows/2/runs"*)
    [ -e "$STUB/no_runs" ] || printf '101\toldsha\t201\n' ;;
  "GET $r/compare/oldsha...tipsha") echo 1 ;;
  "GET $r/check-suites/200/check-runs") echo 300 ;;
  "GET $r/check-runs/300/annotations")
    [ -e "$STUB/annotations_fail" ] && { echo "HTTP 403" >&2; exit 1; }
    if [ -e "$STUB/annotations" ]; then cat "$STUB/annotations"; fi
    if [ "$paginate" = yes ] && [ -e "$STUB/annotations_p2" ]; then cat "$STUB/annotations_p2"; fi ;;
  "GET $r/issues?state=open"*)
    [ -e "$STUB/issue_fail" ] && { echo "HTTP 502" >&2; exit 1; }
    printf '%s\n' "$path" >> "$STUB/issue-query.log"
    if [ -e "$STUB/issue" ]; then cat "$STUB/issue"; fi ;;
  "GET $r/issues/"*/comments*)
    [ -e "$STUB/comments_fail" ] && { echo "HTTP 500" >&2; exit 1; }
    if [ -e "$STUB/comment_ids" ]; then cat "$STUB/comment_ids"; fi ;;
  "GET $r/issues/"*)
    if [ -e "$STUB/body_ids" ]; then cat "$STUB/body_ids"; fi ;;
  "POST $r/issues/"*/comments)
    [ -e "$STUB/comment_fail" ] && { echo "HTTP 403" >&2; exit 1; }
    n=${path#"$r/issues/"}; echo "WRITE comment ${n%/comments} $(summary)" >> "$STUB/writes.log" ;;
  "POST $r/issues")
    echo "WRITE create title=$title $(summary)" >> "$STUB/writes.log" ;;
  "PATCH $r/issues/"*)
    [ -e "$STUB/close_fail" ] && { echo "HTTP 403" >&2; exit 1; }
    echo "WRITE patch ${path#"$r/issues/"}${fields}" >> "$STUB/writes.log" ;;
  *) echo "stub: unmodeled call: $method $path" >&2; exit 2 ;;
esac
STUB
chmod +x "$work/bin/gh"

hit_msg='Node.js 20 is deprecated. The following actions target Node.js 20: actions/checkout@abc'
ago() { date -u -d "-$1 days" +%Y-%m-%dT%H:%M:%SZ; }
fresh=$(ago 2); old=$(ago 300)
at_bound=$(date -u -d "-$bound days -60 seconds" +%Y-%m-%dT%H:%M:%SZ)
past_bound=$(ago $((bound + 1)))

# run_case <block> <name> <event> <ref> <setup...> -- sets rc, out, writes, d
run_case() {
  local block=$1 name=$2 event=$3 ref=$4; shift 4
  d="$work/case-$name"
  rm -rf "$d"; mkdir -p "$d/stub" "$d/tmp"
  local s
  for s in "$@"; do
    case "$s" in
      hit)        printf '%s\n' "$hit_msg" > "$d/stub/annotations" ;;
      clean)      printf 'some unrelated notice\n' > "$d/stub/annotations" ;;
      zero)       : ;;   # no annotations at all: the common clean shape
      hit_p2)     printf 'notice\n' > "$d/stub/annotations"; printf '%s\n' "$hit_msg" > "$d/stub/annotations_p2" ;;
      unread)     : > "$d/stub/annotations_fail" ;;
      fresh)      printf '7\t%s\n' "$fresh" > "$d/stub/issue"; echo 1 > "$d/stub/comment_ids" ;;
      old)        printf '7\t%s\n' "$old" > "$d/stub/issue"; echo 1 > "$d/stub/comment_ids" ;;
      at_bound)   printf '7\t%s\n' "$at_bound" > "$d/stub/issue"; echo 1 > "$d/stub/comment_ids" ;;
      past_bound) printf '7\t%s\n' "$past_bound" > "$d/stub/issue"; echo 1 > "$d/stub/comment_ids" ;;
      noids)      rm -f "$d/stub/comment_ids" ;;
      bodyids)    rm -f "$d/stub/comment_ids"; echo 1 > "$d/stub/body_ids" ;;
      hitw2)      echo '1 2' > "$d/stub/comment_ids" ;;
      badnum)     printf '7x\t%s\n' "$old" > "$d/stub/issue" ;;
      inject)     printf '%s\n' "$hit_msg \$(touch $d/pwned) \`touch $d/pwned\`" > "$d/stub/annotations"
                  printf '7\t$(touch %s/pwned)\n' "$d" > "$d/stub/issue" ;;
      issue_fail|comments_fail|close_fail|comment_fail|no_runs|two_wf) : > "$d/stub/$s" ;;
      *) echo "harness: unknown setup $s" >&2; exit 2 ;;
    esac
  done
  out=$(cd "$d" && env -i PATH="$work/bin:/usr/bin:/bin" HOME="$d" STUB="$d/stub" \
          RUNNER_TEMP="$d/tmp" GITHUB_REPOSITORY=o/r GITHUB_SERVER_URL=https://github.com \
          GITHUB_RUN_ID=42 GITHUB_EVENT_NAME="$event" GITHUB_REF="$ref" GH_TOKEN=stub \
          bash -c '. "$1"; exec bash -e "$2"' _ "$work/env.sh" "$block" 2>&1)
  rc=$?
  writes=$(cat "$d/stub/writes.log" 2>/dev/null | tr '\n' '|' | sed 's/|$//')
  pwned=no; [ -e "$d/pwned" ] && pwned=yes
}

pass=0; total=0; misses=""
# check <name> <want rc> <want writes> <ERE the output must match>
check() {
  local name=$1 want_rc=$2 want_writes=$3 pat=$4
  total=$((total + 1))
  if [ "$rc" = "$want_rc" ] && [ "$writes" = "$want_writes" ] && [ "$pwned" = no ] \
     && grep -qE -- "$pat" <<<"$out"; then
    pass=$((pass + 1))
  else
    miss "$name" "rc $rc (want $want_rc), writes [$writes] (want [$want_writes]), pwned $pwned, want output /$pat/"
  fi
}
miss() {
  misses="$misses $1 "
  if [ -z "${QUIET:-}" ]; then
    printf 'MISS  %s — %s\n' "$1" "$2"
    printf '%s\n' "$out" | sed 's/^/        | /'
  fi
}

push=push; main=refs/heads/main; pr=pull_request; prref=refs/pull/1/merge
closed="WRITE patch 7 state=closed state_reason=completed|WRITE comment 7 closed-note"
all_cases() {
  local b=$1
  run_case "$b" clean-push-open      $push "$main" clean fresh
  check clean-push-open 0 "$closed" 'closed tracking issue #7'
  # The lookup must match by env and by the bot, never by a spliced title.
  total=$((total + 1))
  if grep -qF 'env.ISSUE_TITLE' "$d/stub/jq.log" && grep -qF '.user.login == "github-actions[bot]"' "$d/stub/jq.log" \
     && ! grep -qF "$ISSUE_TITLE" "$d/stub/jq.log" && grep -qF 'creator=github-actions%5Bbot%5D' "$d/stub/issue-query.log"; then
    pass=$((pass + 1))
  else
    miss jq-shape "the issue lookup does not match by env.ISSUE_TITLE and the bot login, or splices the title"
  fi
  run_case "$b" clean-push-zero      $push "$main" zero old
  check clean-push-zero 0 "$closed" 'read 0 annotation'
  run_case "$b" clean-push-skipped   $push "$main" clean old two_wf
  check clean-push-skipped 0 "$closed" 'skipped 1 workflow'
  run_case "$b" clean-push-hitw2     $push "$main" clean old two_wf hitw2
  check clean-push-hitw2 0 "" 'workflow 2 hit last time and was not read'
  run_case "$b" clean-push-noids     $push "$main" clean old noids
  check clean-push-noids 0 "" 'no hit-workflow-ids line'
  run_case "$b" clean-push-bodyids   $push "$main" clean old bodyids
  check clean-push-bodyids 0 "$closed" 'closed tracking issue #7'
  run_case "$b" clean-push-commentsfail $push "$main" clean old comments_fail
  check clean-push-commentsfail 0 "" 'could not read tracking issue #7 comments'
  run_case "$b" clean-pr-open        $pr $prref clean old
  check clean-pr-open 0 "" 'not closing any tracking issue: event is pull_request'
  # workflow_dispatch is not a trigger today; it isolates the EVENT half of
  # the default-push guard, since a PR also fails the ref half.
  run_case "$b" clean-dispatch-main  workflow_dispatch "$main" clean old
  check clean-dispatch-main 0 "" 'not closing any tracking issue: event is workflow_dispatch'
  run_case "$b" clean-push-otherref  $push refs/heads/feature clean old
  check clean-push-otherref 0 "" 'not closing any tracking issue: event is push, not a push to main'
  run_case "$b" qualified-push-open  $push "$main" unread old
  check qualified-push-open 0 "" 'QUALIFIED pass is not evidence'
  run_case "$b" unverified-push-open $push "$main" no_runs old
  check unverified-push-open 0 "" 'UNVERIFIED'
  run_case "$b" clean-push-none      $push "$main" clean
  check clean-push-none 0 "" 'no open tracking issue to close'
  run_case "$b" clean-push-queryfail $push "$main" clean issue_fail
  check clean-push-queryfail 0 "" 'could not query the tracking issue'
  run_case "$b" clean-push-closefail $push "$main" clean old close_fail
  check clean-push-closefail 0 "" 'could not close tracking issue #7'
  run_case "$b" clean-push-commentfail $push "$main" clean old comment_fail
  check clean-push-commentfail 0 "WRITE patch 7 state=closed state_reason=completed" 'closed issue #7 but could not comment'
  run_case "$b" hit-push-fresh       $push "$main" hit fresh
  check hit-push-fresh 0 "WRITE comment 7 ids=1" "tracking issue #7 open 2 days of $bound"
  run_case "$b" hit-push-at-bound    $push "$main" hit at_bound
  check hit-push-at-bound 0 "WRITE comment 7 ids=1" "open $bound days of $bound"
  run_case "$b" hit-push-past-bound  $push "$main" hit past_bound
  check hit-push-past-bound 1 "WRITE comment 7 ids=1" "::error::this has been open $((bound + 1)) days"
  run_case "$b" hit-push-old         $push "$main" hit old
  check hit-push-old 1 "WRITE comment 7 ids=1" '::error::this has been open 300 days'
  run_case "$b" hit-push-page2       $push "$main" hit_p2 old
  check hit-push-page2 1 "WRITE comment 7 ids=1" 'a pinned action targets a deprecated runner runtime'
  run_case "$b" hit-pr-old           $pr $prref hit old
  check hit-pr-old 0 "" "past its $bound-day bound. Not red here"
  run_case "$b" hit-push-otherref    $push refs/heads/feature hit old
  check hit-push-otherref 0 "" 'Not red here'
  run_case "$b" hit-pr-fresh         $pr $prref hit fresh
  check hit-pr-fresh 0 "" 'not filing an issue: event is pull_request'
  run_case "$b" hit-push-none        $push "$main" hit
  check hit-push-none 0 "WRITE create title=$ISSUE_TITLE ids=1" 'a pinned action targets a deprecated runner runtime'
  run_case "$b" hit-push-queryfail   $push "$main" hit issue_fail
  check hit-push-queryfail 0 "" 'no issue is filed'
  run_case "$b" hit-push-badnum      $push "$main" hit badnum
  check hit-push-badnum 0 "" 'malformed number'
  run_case "$b" hit-push-inject      $push "$main" inject
  check hit-push-inject 0 "WRITE comment 7 ids=1" 'escalation clock UNVERIFIED'
}

all_cases "$work/block.sh"
base_pass=$pass base_total=$total
if [ "$base_total" -eq 0 ]; then
  printf 'MISS  harness — no case ran\n'
fi

# --- mutants: each must turn its named case red -------------------------------
# Quads: name, killer case, anchor, replacement. `\n` in an anchor or a
# replacement is a newline; everything else is literal. Indentation is the
# EXTRACTED block's: YAML strips the run: block's common 10-space indent.
mutants=(
  no-close                    clean-push-open       '-f state=closed'  '-f state=open'
  close-on-pr                 clean-dispatch-main   '[ "$GITHUB_EVENT_NAME" = "push" ] && [ "$GITHUB_REF"'  'true && [ "$GITHUB_REF"'
  close-on-other-ref          clean-push-otherref   '[ "$GITHUB_REF" = "refs/heads/$tip" ]'  'true'
  close-on-qualified          qualified-push-open   "-gt 0 ]; then\n    printf 'not closing any tracking issue: a QUALIFIED"  "-gt 99 ]; then\n    printf 'not closing any tracking issue: a QUALIFIED"
  skips-block-close           clean-push-skipped    '  find_issue || exit 0'  '  [ "$skipped" -eq 0 ] || exit 0\n  find_issue || exit 0'
  ignore-hit-ids              clean-push-hitw2      'for id in $last_hit; do'  'for id in ; do'
  no-body-fallback            clean-push-bodyids    'if [ -z "$last_hit" ] && ! last_hit='  'if false && ! last_hit='
  no-escalation               hit-push-old          '      over=1\n'  '      over=0\n'
  escalate-at-bound           hit-push-at-bound     '"$age" -gt "$ESCALATE_AFTER_DAYS"'  '"$age" -ge "$ESCALATE_AFTER_DAYS"'
  red-on-pr                   hit-pr-old            '"$tip" "$tip"\n  fi'  '"$tip" "$tip"\n    exit 1\n  fi'
  failed-query-reads-as-none  hit-push-queryfail    '"$(head -c 200 "$err" | head -1)"\n    return 1'  '"$(head -c 200 "$err" | head -1)"\n    return 0'
  no-digits-check             hit-push-badnum       "''|*[!0-9]*)\n"  "'')\n"
  first-page-only             hit-push-page2        'annotations" --paginate'  'annotations"'
  spliced-title               jq-shape              '.title == env.ISSUE_TITLE'  '.title == "a pinned action targets a deprecated runner runtime"'
)
mut_fail=0
nmut=$(( ${#mutants[@]} / 4 ))
for ((i = 0; i < ${#mutants[@]}; i += 4)); do
  mname=${mutants[i]} killer=${mutants[i+1]} anchor=${mutants[i+2]} repl=${mutants[i+3]}
  mblock="$work/mutant-$mname.sh"
  n=$(python3 -I - "$work/block.sh" "$mblock" "$anchor" "$repl" <<'PY'
import sys
src, dst, a, r = sys.argv[1:5]
dec = lambda s: s.replace("\\n", "\n")
a, r = dec(a), dec(r)
t = open(src).read()
c = t.count(a)
if c == 1:
    open(dst, "w").write(t.replace(a, r))
print(c)
PY
)
  if [ "$n" != 1 ]; then
    printf 'MISS  mutant %s — anchor found %s times, want 1\n' "$mname" "$n"
    mut_fail=$((mut_fail + 1)); continue
  fi
  pass=0; total=0; misses=""
  QUIET=1 all_cases "$mblock"
  case "$misses" in
    *" $killer "*) printf 'killed  mutant %s by:%s\n' "$mname" "$(printf '%s' "$misses" | tr -s ' ')" ;;
    *) printf 'MISS  mutant %s — its case %s still passes (red:%s)\n' "$mname" "$killer" "${misses:- none}"
       mut_fail=$((mut_fail + 1)) ;;
  esac
done

printf -- '-- %s/%s cases passed --\n' "$base_pass" "$base_total"
printf -- '-- %s/%s mutants killed --\n' "$(( nmut - mut_fail ))" "$nmut"
[ "$base_total" -gt 0 ] && [ "$base_pass" -eq "$base_total" ] && [ "$mut_fail" -eq 0 ]
