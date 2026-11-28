#!/usr/bin/env bash
# Runs the `runtime-deprecation` job's one `run:` block from
# .github/workflows/model-pins.yml against a stubbed `gh`, case by case
# (punch-list L109). The block is extracted with yaml.safe_load, never copied,
# so a case tests the shipped text. Each case runs it under `bash -e`
# (GitHub's default shell) in its own process, with a `gh` stub first on
# PATH that serves canned API output and logs every call.
#
# What the cases pin: which events may write to the tracking issue (only a
# push to the default branch), that a clean pass closes it there and nowhere
# else, that a QUALIFIED or UNVERIFIED pass never closes it, and that the
# escalation `exit 1` is reachable only on that push. The block's header
# comment owns the reasons; this file only measures them.
#
# Then each MUTANT (one substitution in a copy of the block) must turn at
# least one case red, or that case proves nothing. A mutant whose anchor is
# not found exactly once is a MISS: the block changed shape.
#
# STATED LIMITS: the stub ignores `--jq` and returns what the filter would
# have produced, so the jq programs themselves are not tested here — the
# issue filter was checked once against the live API when written (PR body).
# Network, rate limits and pagination past 100 issues are not modeled.
#
# Output: a `MISS` line per failure and a `-- N/M cases passed --` trailer.
# rc 0 only with zero MISS.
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

# --- the gh stub ------------------------------------------------------------
# Scenario files in $STUB: annotations (messages, one per line), annotations_fail,
# issue (tsv number<TAB>created_at), issue_fail, close_fail, no_runs.
mkdir -p "$work/bin"
cat > "$work/bin/gh" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$STUB/calls.log"
[ "${1:-}" = api ] || { echo "stub: only 'gh api' is modeled: $*" >&2; exit 2; }
shift
method=GET; path=""; fields=""
while [ $# -gt 0 ]; do
  case "$1" in
    -X) method=$2; shift 2 ;;
    --jq) shift 2 ;;
    -f|-F) fields="$fields ${2%%=*}"; [ "$1" = -f ] && fields="$fields=${2#*=}"; shift 2 ;;
    *) [ -z "$path" ] && path=$1; shift ;;
  esac
done
r="repos/o/r"
case "$method $path" in
  "GET $r") echo main ;;
  "GET $r/commits/main") echo tipsha ;;
  "GET $r/actions/workflows") printf '1\tci\n' ;;
  "GET $r/actions/workflows/1/runs"*)
    [ -e "$STUB/no_runs" ] || printf '100\ttipsha\t200\n' ;;
  "GET $r/check-suites/200/check-runs") echo 300 ;;
  "GET $r/check-runs/300/annotations")
    [ -e "$STUB/annotations_fail" ] && { echo "HTTP 403" >&2; exit 1; }
    if [ -e "$STUB/annotations" ]; then cat "$STUB/annotations"; fi ;;
  "GET $r/issues?state=open"*)
    [ -e "$STUB/issue_fail" ] && { echo "HTTP 502" >&2; exit 1; }
    if [ -e "$STUB/issue" ]; then cat "$STUB/issue"; fi ;;
  "POST $r/issues/"*/comments) echo "WRITE comment ${path#"$r/issues/"}" >> "$STUB/writes.log" ;;
  "POST $r/issues") echo "WRITE create" >> "$STUB/writes.log" ;;
  "PATCH $r/issues/"*)
    [ -e "$STUB/close_fail" ] && { echo "HTTP 403" >&2; exit 1; }
    echo "WRITE patch ${path#"$r/issues/"}${fields}" >> "$STUB/writes.log" ;;
  *) echo "stub: unmodeled call: $method $path" >&2; exit 2 ;;
esac
STUB
chmod +x "$work/bin/gh"

hit_msg='Node.js 20 is deprecated. The following actions target Node.js 20: actions/checkout@abc'
fresh=$(date -u -d '-2 days' +%Y-%m-%dT%H:%M:%SZ)
old=$(date -u -d '-300 days' +%Y-%m-%dT%H:%M:%SZ)

# run_case <block> <name> <event> <ref> <setup...> -- sets rc, out, writes
run_case() {
  local block=$1 name=$2 event=$3 ref=$4; shift 4
  local d="$work/case-$name"
  rm -rf "$d"; mkdir -p "$d/stub" "$d/tmp"
  local s
  for s in "$@"; do
    case "$s" in
      hit)        printf '%s\n' "$hit_msg" > "$d/stub/annotations" ;;
      clean)      printf 'some unrelated notice\n' > "$d/stub/annotations" ;;
      unread)     : > "$d/stub/annotations_fail" ;;
      fresh)      printf '7\t%s\n' "$fresh" > "$d/stub/issue" ;;
      old)        printf '7\t%s\n' "$old" > "$d/stub/issue" ;;
      badnum)     printf '7x\t%s\n' "$old" > "$d/stub/issue" ;;
      inject)     printf '%s\n' "$hit_msg \$(touch $d/pwned) \`touch $d/pwned\`" > "$d/stub/annotations"
                  printf '7\t$(touch %s/pwned)\n' "$d" > "$d/stub/issue" ;;
      issue_fail) : > "$d/stub/issue_fail" ;;
      close_fail) : > "$d/stub/close_fail" ;;
      no_runs)    : > "$d/stub/no_runs" ;;
    esac
  done
  out=$(cd "$d" && env -i PATH="$work/bin:/usr/bin:/bin" HOME="$d" STUB="$d/stub" \
          RUNNER_TEMP="$d/tmp" GITHUB_REPOSITORY=o/r GITHUB_SERVER_URL=https://github.com \
          GITHUB_RUN_ID=42 GITHUB_EVENT_NAME="$event" GITHUB_REF="$ref" GH_TOKEN=stub \
          bash -c '. "$1"; exec bash -e "$2"' _ "$work/env.sh" "$block" 2>&1)
  rc=$?
  writes=$(cat "$d/stub/writes.log" 2>/dev/null | tr '\n' ' ' | sed 's/ $//')
  pwned=no; [ -e "$d/pwned" ] && pwned=yes
}

pass=0; total=0; misses=""
# check <name> <want rc> <want writes> <grep pattern the output must match>
check() {
  local name=$1 want_rc=$2 want_writes=$3 pat=$4
  total=$((total + 1))
  if [ "$rc" = "$want_rc" ] && [ "$writes" = "$want_writes" ] && [ "$pwned" = no ] \
     && grep -qE -- "$pat" <<<"$out"; then
    pass=$((pass + 1))
  else
    misses="$misses $name"
    if [ -z "${QUIET:-}" ]; then
      printf 'MISS  %s — rc %s (want %s), writes [%s] (want [%s]), pwned %s, want output /%s/\n' \
        "$name" "$rc" "$want_rc" "$writes" "$want_writes" "$pwned" "$pat"
      printf '%s\n' "$out" | sed 's/^/        | /'
    fi
  fi
}

push=push; main=refs/heads/main
all_cases() {
  local b=$1
  run_case "$b" clean-push-open      $push "$main" clean fresh
  check clean-push-open 0 "WRITE comment 7/comments WRITE patch 7 state=closed state_reason=completed" 'closed tracking issue #7'
  run_case "$b" clean-push-old       $push "$main" clean old
  check clean-push-old 0 "WRITE comment 7/comments WRITE patch 7 state=closed state_reason=completed" 'closed tracking issue #7'
  run_case "$b" clean-pr-open        pull_request refs/pull/1/merge clean old
  check clean-pr-open 0 "" 'not closing any tracking issue: event is pull_request'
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
  check clean-push-closefail 0 "WRITE comment 7/comments" 'could not close tracking issue #7'
  run_case "$b" hit-push-fresh       $push "$main" hit fresh
  check hit-push-fresh 0 "WRITE comment 7/comments" 'tracking issue #7 open 2 days of 21'
  run_case "$b" hit-push-old         $push "$main" hit old
  check hit-push-old 1 "WRITE comment 7/comments" '::error::this has been open 300 days'
  run_case "$b" hit-pr-old           pull_request refs/pull/1/merge hit old
  check hit-pr-old 0 "" 'past its 21-day bound. Not red here'
  run_case "$b" hit-pr-fresh         pull_request refs/pull/1/merge hit fresh
  check hit-pr-fresh 0 "" 'not filing an issue: event is pull_request'
  run_case "$b" hit-push-none        $push "$main" hit
  check hit-push-none 0 "WRITE create" 'a pinned action targets a deprecated runner runtime'
  run_case "$b" hit-push-queryfail   $push "$main" hit issue_fail
  check hit-push-queryfail 0 "" 'no issue is filed'
  run_case "$b" hit-push-badnum      $push "$main" hit badnum
  check hit-push-badnum 0 "" 'malformed number'
  run_case "$b" hit-push-inject      $push "$main" inject
  check hit-push-inject 0 "WRITE comment 7/comments" 'escalation clock UNVERIFIED'
}

all_cases "$work/block.sh"
base_pass=$pass base_total=$total base_misses=$misses

# --- mutants: each must turn at least one case red ---------------------------
# Triples: name, anchor, replacement. `\n` in an anchor or a replacement
# is a newline; everything else is literal. Indentation is the EXTRACTED
# block's: YAML strips the run: block's common 10-space indent.
mutants=(
  no-close            '-f state=closed'  '-f state=open'
  close-on-pr         '[ "$GITHUB_EVENT_NAME" = "push" ] && [ "$GITHUB_REF"'  'true && [ "$GITHUB_REF"'
  close-on-qualified  "-gt 0 ]; then\n    printf 'not closing any tracking issue: a QUALIFIED"  "-gt 99 ]; then\n    printf 'not closing any tracking issue: a QUALIFIED"
  no-escalation       '      over=1\n'  '      over=0\n'
  red-on-pr           '"$tip" "$tip"\n  fi'  '"$tip" "$tip"\n    exit 1\n  fi'
  failed-query-reads-as-none  '"$(head -c 200 "$err" | head -1)"\n    return 1'  '"$(head -c 200 "$err" | head -1)"\n    return 0'
)
mut_fail=0
nmut=$(( ${#mutants[@]} / 3 ))
for ((i = 0; i < ${#mutants[@]}; i += 3)); do
  mname=${mutants[i]} anchor=${mutants[i+1]} repl=${mutants[i+2]}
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
  if [ "$pass" -eq "$total" ]; then
    printf 'MISS  mutant %s — survived: every case still passes\n' "$mname"
    mut_fail=$((mut_fail + 1))
  else
    printf 'killed  mutant %s by:%s\n' "$mname" "$misses"
  fi
done

printf -- '-- %s/%s cases passed --\n' "$base_pass" "$base_total"
printf -- '-- %s/%s mutants killed --\n' "$(( nmut - mut_fail ))" "$nmut"
[ "$base_pass" -eq "$base_total" ] && [ "$mut_fail" -eq 0 ]
