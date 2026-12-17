#!/usr/bin/env bash
# Controls for scripts/check-orca-lane.sh. Each mutant is one substitution in
# a temp copy of plugins/cepa/scripts/orca-lane.sh (or, for SKILL_MUTANTS, of
# the autonomy skill whose rule 2 lane block the BLOCK leg runs; for
# HELPER_MUTANTS, of orca-lane-reflog.sh, which rm calls). It must turn
# the check red with EXACTLY the MISS cases named beside it, so each mutant
# shows which case catches it and that no other case does.
# The unmutated copy must run with no MISS line, or every red below proves
# nothing. A mutant whose anchor text is not found exactly once is a MISS,
# never a skip: the shipped script changed shape and the mutant needs
# re-reading.
#
# Every leg of the check (FIELDS, SCOPE, READS, CREATE, NAME, RM, HOOKS, BLOCK, WSLHOST, HOSTLANE,
# HOSTREPO, SUFFIX) has
# at least one mutant here that only its own cases kill; the last control
# asserts that, so a new leg that also kills an old leg's only mutant shows.
# It reads each mutant's calibrated MISS set, not its run: every shard proves
# its own mutants hit exactly that set, so all shards together prove the
# ownership the sets show.
#
# `--shard I/N` runs only mutants I, I+N, I+2N, ... of the one list that holds
# every script, skill and helper mutant in order (no argument means 1/1, every
# mutant). Each shard still runs the unmutated copy and the partition control
# first. CI runs shards 1/N to N/N as N parallel jobs, the same pattern as
# check-orca-nudge-controls.sh (punch-list L42). Controls here fail unless
# residual-integrity.yml runs each shard exactly once, one per job, never
# disabled, and unless every shard of that N is non-empty; planted workflow
# edits prove that check can fail. So a dropped job cannot silently drop
# mutants. Cost history: 4m52s of the one hosted job's 10-minute bound on main
# (run 41585965432); 12m06s with PR #133's HOOKS mutants (run 41588799781,
# cancelled at the bound) — about 10.7s of hosted wall time per check run,
# 4 at a time. The PR #133 body has the per-shard times. PR #134: 107 mutants
# on 4 shards took 7m42s to 9m58s (run 41832679426), so it went to 8 shards.
# PR #143: 145 mutants on 8 shards took 7m11s to 10m24s, two cancelled at the
# bound (run 44329468205). Each shard pays the unmutated baseline (about 100s
# locally) before its mutants, so it went to 24 shards, and the check moved
# out of shard 1's job. Those 24 jobs, with the other split jobs, filled the
# free plan's hosted queue (punch-list L115): 24 baselines were about 2,300 of
# the shards' 5,898 job-seconds (run 46210946528). L115 went to 2 shards with
# step bounds; residual-integrity.yml's comment above the orca-lane-1 job
# states the arithmetic.
#
# STATED LIMITS: a mutant is one substitution; two compensating edits are not
# modeled. The controls prove each named case can fail, not that the case
# list is complete.
set -u
cd "$(dirname "$0")/.." || { echo "MISS cannot enter repo root"; exit 1; }
shard=1/1
if [[ $# -eq 2 && $1 == --shard ]]; then
  shard=$2
elif [[ $# -ne 0 ]]; then
  echo "MISS usage: $0 [--shard I/N]"; exit 1
fi

CEPA_LANE_CONTROLS_SHARD=$shard python3 - <<'PY'
import concurrent.futures, os, re, shutil, subprocess, sys, tempfile

SCRIPT = "plugins/cepa/scripts/orca-lane.sh"
SKILL = "plugins/cepa/skills/autonomy/SKILL.md"
HELPER = "plugins/cepa/scripts/orca-lane-reflog.sh"
CHECK = "scripts/check-orca-lane.sh"
WORKFLOW = ".github/workflows/residual-integrity.yml"

# (name, old, new, exact MISS case set)
MUTANTS = [
    # FIELDS
    ("cli-any-chars", "''|-*|*[!A-Za-z0-9._/-]*) refuse \"the cli is not a plain command name\" ;;",
     "''|-*) refuse \"the cli is not a plain command name\" ;;", {"FIELDS cli with shell text"}),
    ("name-takes-lane", '[[ $cepa_ln_seen != *" lane "* ]] || refuse "name takes no lane field"', ':',
     {"FIELDS name with lane"}),
    ("rm-takes-base", '[[ $cepa_ln_seen != *" base "* ]] || refuse "rm takes no base field"', ':',
     {"FIELDS rm with base"}),
    ("lane-loose", "cepa_ln_wt_re='^[A-Za-z0-9_]+(-[A-Za-z0-9_]+)*$'", "cepa_ln_wt_re='^[A-Za-z0-9_-]+$'",
     {"FIELDS lane double dash", "FIELDS lane leading dash"}),
    ("linked-caller", '[ "$cepa_ln_gd" = "$cepa_ln_cd" ] || refuse', 'true || refuse',
     {"FIELDS linked worktree caller"}),
    ("extra-line", '[ -z "${cepa_ln_rest//[[:space:]]/}" ] || refuse', 'true || refuse',
     {"FIELDS line after fields"}),
    # SCOPE
    ('distro-any', 'if not distro or m.group(1) != distro:', 'if not distro:', {"SCOPE another distro's path is UNKNOWN", 'WSLHOST wsl,hostidle,hostotherdistro keeps the lane'}),
    ("list-unscoped", 'worktree list --repo "id:$cepa_ln_rid" --limit 500 --json', 'worktree list --limit 500 --json',
     None),
    # READS
    ("truncated-ok", 'if not isinstance(rows, list) or r.get("truncated") is not False:',
     'if not isinstance(rows, list):', None),
    # L85: an omitted host counts only while `local` is covered, never for the
    # live-agent reads before rm (PR #138 review); the note names it and
    # comes before the Ending line.
    ("omitted-local-ignored", '        ok = "local" in cov and not strict\n', '        ok = not strict\n', None),
    ("omitted-always-unknown", '        ok = "local" in cov and not strict\n', '        ok = False\n', None),
    ("omitted-strict-off", '        ok = "local" in cov and not strict\n', '        ok = "local" in cov\n', None),
    ("omitted-scope-shape", 'if not isinstance(om, list) or not isinstance(cov, list):', 'if not isinstance(om, list):', None),
    ("omitted-note-off", 'cepa_ln_note() {\n  local st ids', 'cepa_ln_note() {\n  return 0\n  local st ids', None),
    ("omitted-note-after-ending", '  echo "ORCA lane: $1"\n  cepa_ln_note\n', '  echo "ORCA lane: $1"\n', None),
    # L89 c: rm reads the one Orca WSL host's worktree ps and matches by path.
    ('wsl-host-read-off', 'if [ -n "$cepa_ln_wsl" ]; then\n  read -r cepa_ln_wid', 'if false; then\n  read -r cepa_ln_wid', {'WSLHOST host ps read before the local one', 'WSLHOST measured omitted id maps to the WSL host by its id', 'WSLHOST omitted host read clean on its server', 'WSLHOST wsl,hostagent keeps the lane', 'WSLHOST wsl,hostidle,hostotherdistro keeps the lane', 'WSLHOST wsl,hostpsfail keeps the lane', 'WSLHOST wsl,hostpsomit keeps the lane', 'WSLHOST wsl,hostpspartial keeps the lane'}),
    ('wsl-host-agents-ignored', '[ "$cepa_ln_hn" = 0 ] \\\n    || kept', 'true \\\n    || kept', {'WSLHOST wsl,hostagent keeps the lane'}),
    ('wsl-host-psfail-ok', '    || kept "kept $cepa_ln_lane — worktree ps on the Orca WSL host $cepa_ln_wid failed', '    || true "kept $cepa_ln_lane — worktree ps on the Orca WSL host $cepa_ln_wid failed', {'WSLHOST wsl,hostpsfail keeps the lane'}),
    ('wsl-host-scope', 'if not isinstance(hs, dict) or not hs.get("hostIds") or hs.get("omittedHostIds") != []:', 'if not isinstance(hs, dict):', {'WSLHOST wsl,hostpsomit keeps the lane'}),
    ('wsl-host-trunc', 'if not isinstance(rows, list) or r.get("truncated") is not False \\', 'if not isinstance(rows, list) \\', {'WSLHOST wsl,hostpspartial keeps the lane'}),
    ('wsl-host-path-any', '        if p is None:\n            sys.exit(1)\n        if p == lane:', '        if p == lane:', {'WSLHOST wsl,hostidle,hostotherdistro keeps the lane'}),
    ('wsl-kind-any', 'od.get("kind") == "wsl"', 'True', {'HOSTLANE host main row is not a lane', 'HOSTLANE host repo at another path is not this repo', 'HOSTLANE host-side lane is named not supported', 'HOSTLANE no WSL host keeps the plain refusal', 'HOSTLANE other host lane name keeps the plain refusal', "HOSTLANE reads the host's repo and worktree lists", 'HOSTREPO create names the WSL host', 'HOSTREPO failed host repo list is not ruled out', 'HOSTREPO host repo at another path keeps the repo add advice', 'HOSTREPO host repo row of an unknown shape is not ruled out', 'HOSTREPO name names the WSL host', 'HOSTREPO no WSL host keeps the repo add advice', "HOSTREPO reads the local repo list, then the WSL host's", 'HOSTREPO rm names the WSL host', 'WSLHOST host ps read before the local one', 'WSLHOST host read with no agent in the lane', 'WSLHOST lane row with no agent on the host', 'WSLHOST measured omitted id maps to the WSL host by its id', 'WSLHOST no WSL host', 'WSLHOST omitted WSL host beside another omitted host keeps the lane', 'WSLHOST omitted host read clean on its server', 'WSLHOST omitted host that is not the WSL host keeps the lane', 'WSLHOST wsl,hostagent keeps the lane', 'WSLHOST wsl,hostidle,hostotherdistro keeps the lane', 'WSLHOST wsl,hostpsfail keeps the lane', 'WSLHOST wsl,hostpsomit keeps the lane', 'WSLHOST wsl,hostpspartial keeps the lane'}),
    ('wsl-cap-off', '    if len(out) > 1:\n        sys.exit(3)\n', '', {'HOSTLANE two WSL hosts are not ruled out', 'HOSTREPO two WSL hosts are not ruled out', 'WSLHOST wsl2 keeps the lane'}),
    ('wsl-envs-fail-ok', '|| kept "kept $cepa_ln_lane — environment list failed, so an agent', '|| true "kept $cepa_ln_lane — environment list failed, so an agent', {'WSLHOST envfail keeps the lane'}),
    ('wsl-cleared-off', ' >"$cepa_ln_tmp/cleared"', ' >/dev/null', {'WSLHOST measured omitted id maps to the WSL host by its id', 'WSLHOST omitted host read clean on its server'}),
    ('wsl-cleared-any', 'if clr and all(w is not None and w in clr for w in want):', 'if clr:', {'WSLHOST omitted WSL host beside another omitted host keeps the lane', 'WSLHOST omitted host that is not the WSL host keeps the lane'}),
    ('wsl-hostread-note', 'ok, st = True, "hostread "', 'ok, st = True, "counted "', {'WSLHOST measured omitted id maps to the WSL host by its id', 'WSLHOST omitted host read clean on its server'}),
    ('wsl-cleared-no-id', 'printf \'%s %s\\n\' "$cepa_ln_wid" "$cepa_ln_wrt"', 'printf \'%s\\n\' "$cepa_ln_wrt"', {'WSLHOST measured omitted id maps to the WSL host by its id'}),
    ('wsl-cleared-all-to-any', 'all(w is not None and w in clr for w in want)', 'any(w is not None and w in clr for w in want)', {'WSLHOST omitted WSL host beside another omitted host keeps the lane'}),
    # L89 e: rm of a name only the WSL host lists names it as not supported.
    ('hostlane-off', 'cepa_ln_hl=$(cepa_ln_hostlane) || { cepa_ln_hlrc=1 cepa_ln_hl=; }', 'cepa_ln_hl=', {'HOSTLANE failed host list is not ruled out', 'HOSTLANE host-side lane is named not supported', 'HOSTLANE partial host list is not ruled out', "HOSTLANE reads the host's repo and worktree lists", 'HOSTLANE two WSL hosts are not ruled out'}),
    ('hostlane-main-ok', ' or w.get("isMainWorktree") is not False:', ':', {'HOSTLANE host main row is not a lane'}),
    ('hostlane-any-repo', '\n           and linux(x.get("path"), distro) == main}', '}', {'HOSTLANE host repo at another path is not this repo'}),
    ('hostlane-basename-any', 'if p and os.path.basename(p) == lane and re', 'if p and re', {'HOSTLANE other host lane name keeps the plain refusal'}),
    ('hostlane-envs-any', 'w=$(cepa_ln_py wslenvs "$cepa_ln_tmp/hlenvs.json") || return 1\n  [ -n "$w" ] || return 0', 'w="wsl:ubuntu-24.04 -"', {'HOSTLANE no WSL host keeps the plain refusal', 'HOSTLANE two WSL hosts are not ruled out'}),
    # PR #143 review: a failed or partial host read never says "no lane".
    ('hostlane-fail-says-none', '    || kept "kept $cepa_ln_lane — no lane of this repo has that name in this machine', '    || true "kept $cepa_ln_lane — no lane of this repo has that name in this machine', {'HOSTLANE failed host list is not ruled out', 'HOSTLANE partial host list is not ruled out', 'HOSTLANE two WSL hosts are not ruled out'}),
    ('hostlane-partial-ok', 'not isinstance(rows, list) or r.get("truncated") is not False \\\n            or r.get("totalCount") != len(rows) or len(rows) >= LIMIT:\n        sys.exit(1)\n    ids', 'not isinstance(rows, list):\n        sys.exit(1)\n    ids', {'HOSTLANE partial host list is not ruled out'}),
    # L93 3: a repo only the WSL host registers names the host, never `repo add`.
    ('hostrepo-off', '  [ -z "$cepa_ln_hr" ] \\\n    || kept', '  true \\\n    || kept', {'HOSTREPO create names the WSL host', 'HOSTREPO name names the WSL host', 'HOSTREPO rm names the WSL host'}),
    ('hostrepo-fail-open', '  [ "$cepa_ln_hrrc" = 0 ] \\\n    || kept', '  true \\\n    || kept', {'HOSTREPO failed environment list is not ruled out', 'HOSTREPO failed host repo list is not ruled out', 'HOSTREPO host repo row of an unknown shape is not ruled out'}),
    ('hostrepo-path-any', 'if any(isinstance(x, dict) and linux(x.get("path"), distro) == main for x in r["repos"]):', 'if r["repos"]:', {'HOSTREPO host repo at another path keeps the repo add advice'}),
    ('hostrepo-envs-any', 'w=$(cepa_ln_py wslenvs "$cepa_ln_tmp/hrenvs.json") || rc=$?\n  [ "$rc" = 0 ] || { [ "$rc" = 3 ] && return 3; return 1; }\n  [ -n "$w" ] || return 0', 'w="wsl:ubuntu-24.04 -"', {'HOSTREPO no WSL host keeps the repo add advice', 'HOSTREPO two WSL hosts are not ruled out'}),
    ('hostrepo-read-local', 'repo list --environment "$id" --json || return 1\n  h=$(cepa_ln_py hostrepo', 'repo list --json || return 1\n  h=$(cepa_ln_py hostrepo', {'HOSTREPO create names the WSL host', 'HOSTREPO failed host repo list is not ruled out', 'HOSTREPO host repo row of an unknown shape is not ruled out', 'HOSTREPO name names the WSL host', "HOSTREPO reads the local repo list, then the WSL host's", 'HOSTREPO rm names the WSL host'}),
    ('hostrepo-two-hosts-as-fail', '[ "$rc" = 0 ] || { [ "$rc" = 3 ] && return 3; return 1; }', '[ "$rc" = 0 ] || return 1', {'HOSTREPO two WSL hosts are not ruled out'}),
    ('hostrepo-two-hosts-msg-off', '  [ "$cepa_ln_hrrc" != 3 ] \\\n    || kept', '  true \\\n    || kept', {'HOSTREPO two WSL hosts are not ruled out'}),
    ('hostrepo-row-shape', 'if not all(isinstance(x, dict) for x in r["repos"]):\n        sys.exit(1)', 'if False:\n        sys.exit(1)', {'HOSTREPO host repo row of an unknown shape is not ruled out'}),
    # L80: the shadow refusal names Orca's control.
    ("shadow-fix-unnamed", 'Worktree Hooks > Advanced, set Command source to \\"orca.yaml only\\", then empty the local setup box, then ask again"',
     'Worktree Hooks, then ask again"', {"HOOKS local-only differing refuses"}),
    ("ps-failure-ok", '"kept $cepa_ln_lane — worktree ps failed, so a live agent cannot be ruled out"',
     'true', None),
    # CREATE
    ("setup-run", "--no-parent --setup inherit --json", "--no-parent --setup run --json", {"CREATE exact create argv"}),
    ("basename-unchecked", '[ "${c_path##*/}" = "$cepa_ln_lane" ] \\', 'true \\', None),
    ("branch-unchecked", '[ "$cepa_ln_br" = "$cepa_ln_park" ] \\', 'true \\', None),
    ("ahead-unchecked", '[ "$cepa_ln_ahead" = 0 ] \\', 'true \\', None),
    ("park-exists-ok", '! git show-ref --verify -q "refs/heads/$cepa_ln_park" \\', 'true \\', None),
    ("show-unchecked", '[ "$cepa_ln_shown" = "$cepa_ln_lane fixed" ] \\', 'true \\', None),
    # NAME
    ("name-renames-main", '[ -n "$w_id" ] && [ "$w_main" = 0 ] || continue\n    if [ "$w_mode" = fixed ]',
     '[ -n "$w_id" ] || continue\n    if [ "$w_mode" = fixed ]', None),
    ("name-unverified", '[ "$cepa_ln_hit" = "fixed $d_base" ] \\', 'true \\', None),
    # RM, L121: the lane's own images
    ('img-wd-loose', '    if [ "$wd" = "$r_path" ] || [[ $wd == "$r_path"/* ]]; then', '    if [[ $wd == "$r_path"* ]]; then',
     {"RM images a sibling path is not the lane"}),
    ('img-shared-ignored', '[ "$wd" = "$r_path" ] || [[ $wd == "$r_path"/* ]] || [[ " $shared " == *" $proj "* ]] || shared+=" $proj"', ':',
     {"RM images a project with a container outside the lane is kept", "RM images a shared project removes nothing"}),
    ('img-inuse-ignored', 'if [[ $used == *" $id "* ]]; then kept+=" $id"; else cand+=" $id"; fi', 'cand+=" $id"',
     {"RM images an image in use is kept", "RM images the image in use survives"}),
    ('img-forced', 'cepa_ln_dk "$cepa_ln_tmp/dkrmi" 60 image rm $cand', 'cepa_ln_dk "$cepa_ln_tmp/dkrmi" 60 image rm --force $cand',
     {"RM images a multi-tag image counts once", "RM images a multi-tag image is named once", "RM images a refused removal is reported", "RM images a timed-out removal is named", "RM images a working dir under the lane counts", "RM images an empty project field does not shift the row", "RM images an image in use is kept", "RM images another project's and a base image survive", "RM images exact image rm argv, never forced", "RM images removes the lane's own", "RM images the image in use survives"}),
    ('img-left-unread', '[ -n "$id" ] && [[ " $cand " == *" $id "* ]] && left+=" $id"', ':',
     {"RM images a refused removal is reported", "RM images a timed-out removal is named"}),
    ('img-row-shape-ok', '[[ $cid =~ ^[0-9a-f]{64}$ ]] && [[ -z $proj', '[[ -z $proj',
     {"RM images an unknown container row", "RM images an unknown row removes nothing"}),
    ('img-inspect-fail-ok', 'cepa_ln_dk "$cepa_ln_tmp/dkuse" 10 container inspect --format \'{{.Image}}\' $c \\\n      || {', 'cepa_ln_dk "$cepa_ln_tmp/dkuse" 10 container inspect --format \'{{.Image}}\' $c \\\n      || true || {',
     {"RM images a failed container read keeps all", "RM images a failed container read removes nothing"}),
    ('img-label-any', '--filter "label=com.docker.compose.project=$p" --format \'{{.ID}}\' \\\n      || { echo', '--filter "label=com.docker.compose.project" --format \'{{.ID}}\' \\\n      || { echo',
     {"RM images a multi-tag image counts once", "RM images a refused removal is reported", "RM images a timed-out removal is named", "RM images a working dir under the lane counts", "RM images an empty project field does not shift the row", "RM images an image in use is kept", "RM images none left", "RM images removes the lane's own"}),
    ('img-relist-fail-ok', '        || { unk=1; break; }', '        || { break; }',
     {"RM images a failed re-list is unknown"}),
    ('img-unreachable-misworded', '*) cepa_ln_dkmsg="docker is not reachable (docker ps failed); image removal skipped"; return 0 ;;', '*) return 0 ;;',
     {"RM images docker not reachable"}),
    ('img-no-wt', '    if [[ $p != *-wt-* ]]; then', '    if false; then',
     {"RM images a project without -wt- is kept", "RM images a project without -wt- removes nothing"}),
    ('img-dedup-off', '[[ " $ids " == *" $id "* ]] || ids+=" $id"', 'ids+=" $id"',
     {"RM images a multi-tag image counts once", "RM images a multi-tag image is named once"}),
    ('img-rm-rc-ignored', '      124|137) rmw=" (docker image rm timed out)" ;;', '      124|137) ;;',
     {"RM images a timed-out removal is named"}),
    ('img-pre-timeout-misworded', '    124|137) cepa_ln_dkmsg="docker\'s container list timed out; image removal skipped"; return 0 ;;', '    124|137) ;;',
     {"RM images a timed-out container list is named"}),
    ('img-no-call', '\ncepa_ln_dk_rm\nexit 0', '\nexit 0',
     {"RM images a failed container list keeps all", "RM images a failed container read keeps all", "RM images a failed re-list is unknown", "RM images a multi-tag image counts once", "RM images a multi-tag image is named once", "RM images a project with a container outside the lane is kept", "RM images a project without -wt- is kept", "RM images a refused removal is reported", "RM images a sibling path is not the lane", "RM images a timed-out container list is named", "RM images a timed-out removal is named", "RM images a working dir under the lane counts", "RM images an empty project field does not shift the row", "RM images an image in use is kept", "RM images an unknown container row", "RM images another project's and a base image survive", "RM images docker not reachable", "RM images exact image rm argv, never forced", "RM images none left", "RM images removes the lane's own", "RM images the image in use survives"}),
    # RM, L122: directories that block a delete
    ('own-pre-skipped', '  1) kept "kept $cepa_ln_lane — $cepa_ln_own" "$cepa_ln_ownfix" ;;', '  1) ;;',
     {"RM a blocking directory names the helper when it exists", "RM a directory that blocks a delete is refused before rm", "RM a find that fails refuses with its reason", "RM a find that times out refuses", "RM a lane with only a root-like file in a writable directory is removed", "RM an id that fails refuses as unknown"}),
    ('own-pre-rc2-ok', '  *) kept "kept $cepa_ln_lane — $cepa_ln_own" "check for', '  *) true "kept $cepa_ln_lane — $cepa_ln_own" "check for',
     {"RM a find that fails refuses with its reason", "RM a find that times out refuses", "RM a lane with only a root-like file in a writable directory is removed", "RM an id that fails refuses as unknown"}),
    ('own-helper-always', '[ ! -f "$helper" ] || cepa_ln_ownfix+=', 'cepa_ln_ownfix+=',
     {"RM a directory that blocks a delete is refused before rm"}),
    ('own-no-prune', "-printf '%U\\t%P\\0' -prune <", "-printf '%U\\t%P\\0' <",
     {"RM a directory that blocks a delete is refused before rm"}),
    ('own-empty-flagged', '\\( ! -writable ! -empty \\)', '! -writable',
     {"RM a directory that blocks a delete is refused before rm"}),
    ('own-post-skipped', '        1) failed "worktree rm failed', '        1) true "worktree rm failed',
     {"RM a runtime_error after a blocking directory appears names it"}),
    ('own-post-rc2-ok', '        2) failed "worktree rm failed', '        2) true "worktree rm failed',
     {"RM a runtime_error with a failed re-scan names the scan"}),
    ('own-id-fail-ok', '|| { cepa_ln_own="id -u or id -g failed, so which files it can delete is unknown"; return 2; }', '|| return 0',
     {"RM a find that fails refuses with its reason", "RM a find that times out refuses", "RM a lane with only a root-like file in a writable directory is removed", "RM an id that fails refuses as unknown"}),
    ('own-timeout-ok', '    124|137) cepa_ln_own="the scan for files it cannot delete did not finish in 30 s"; return 2 ;;', '    124|137) ;;',
     {"RM a find that fails refuses with its reason", "RM a find that times out refuses", "RM a lane with only a root-like file in a writable directory is removed"}),
    ('own-findfail-ok', 'cut -c1-200))"\n       return 2 ;;', 'cut -c1-200))" ;;',
     {"RM a find that fails refuses with its reason", "RM a lane with only a root-like file in a writable directory is removed", "RM a runtime_error with a failed re-scan names the scan"}),
    ('own-no-count', '[ "$n" -le 5 ] || list+=', ': || list+=',
     {"RM a runtime_error after a blocking directory appears names it"}),
    ('own-no-sort', 'LC_ALL=C sort -t "$(printf \'\\t\')" -k2 <<<"$out" |', 'cat <<<"$out" |',
     {"RM a runtime_error after a blocking directory appears names it"}),
    # SUFFIX (L270)
    ("suffix-not-stripped", "        n = n[:-(len(rname) + 3)]", "        pass",
     {"SUFFIX NAME skips a name another lane shows with the suffix", "SUFFIX NAME proves a rename Orca shows with the suffix", "SUFFIX another lane shows the name with the suffix",
      "SUFFIX create reads a suffixed name as the lane's name", "SUFFIX rm of a lane the sidebar shows as '<lane> (<repo>)'",
      "SUFFIX rm takes this repo's lane only", "SUFFIX the other repo's lane of that name stays"}),
    ("suffix-any-repo", 'if isinstance(n, str) and rname and len(n) > len(rname) + 3 and n.endswith(" (" + rname + ")"):\n        n = n[:-(len(rname) + 3)]',
     'if isinstance(n, str) and re.search(r" \\([^()]*\\)$", n):\n        n = re.sub(r" \\([^()]*\\)$", "", n)',
     {"SUFFIX another repo's name as suffix is refused"}),
    ("suffix-repo-name-unchecked", 'print(n if isinstance(n, str) and re.fullmatch(r"[A-Za-z0-9._@ -]{1,100}", n) else "")',
     'print(n if isinstance(n, str) else "")',
     {"SUFFIX an unreadable repo name keeps the lane", "SUFFIX an unreadable repo name fails create"}),
    ("suffix-stripped-twice", "    if isinstance(n, str) and rname and len(n) > len(rname) + 3", "    while isinstance(n, str) and rname and len(n) > len(rname) + 3",
     {"SUFFIX a doubled suffix is refused"}),
    ("suffix-created-no-repo", '"$cepa_ln_rid" "$cepa_ln_distro" "$cepa_ln_rname")', '"$cepa_ln_rid" "$cepa_ln_distro" "")',
     {"SUFFIX create again finds the suffixed lane taken", "SUFFIX create reads a suffixed name as the lane's name"}),
    ("suffix-shown-no-repo", '"$c_id" "$cepa_ln_rname")', '"$c_id" "")', {"SUFFIX create reads a suffixed name as the lane's name"}),
    ("suffix-rows-no-repo", '"$cepa_ln_main" "$cepa_ln_rname"', '"$cepa_ln_main" ""',
     {"SUFFIX NAME skips a name another lane shows with the suffix", "SUFFIX NAME proves a rename Orca shows with the suffix", "SUFFIX another lane shows the name with the suffix",
      "SUFFIX rm of a lane the sidebar shows as '<lane> (<repo>)'", "SUFFIX rm takes this repo's lane only",
      "SUFFIX the other repo's lane of that name stays"}),
    # RM
    ("rm-dirty-ok", '[ -z "$cepa_ln_st" ] || kept', 'true || kept', None),
    ("rm-reflog-ok", '    1) kept "kept $cepa_ln_lane — HEAD reflog holds a commit that is on no origin ref and not landed',
     '    1) true "kept $cepa_ln_lane — HEAD reflog holds a commit that is on no origin ref and not landed', None),
    ("rm-reflog-unknown-ok", '    *) kept "kept $cepa_ln_lane — HEAD reflog holds a commit no origin ref has, and whether',
     '    *) true "kept $cepa_ln_lane — HEAD reflog holds a commit no origin ref has, and whether', None),
    ("rm-yaml-dirty-ok", '[ -z "$cepa_ln_oy" ] || kept', 'true || kept', None),
    ("rm-yaml-unequal-ok", '[ -n "$cepa_ln_yw" ] && [ "$cepa_ln_yw" = "$cepa_ln_yo" ] \\', 'true \\', None),
    ("rm-landed-line-unchecked", '[ "$cepa_ln_rrc" != 0 ] || [[ $cepa_ln_rlast == "landed: "* ]] || cepa_ln_rrc=99', 'true', None),
    ("confirm-unchecked", '[ "$cepa_ln_f_confirm" = "$cepa_ln_lane" ] || refuse', 'true || refuse', None),
    ("rm-confirm-optional", '[[ $cepa_ln_seen == *" confirm "* ]] || refuse "rm needs a confirm field', 'true || refuse "rm needs a confirm field', None),
    ("name-skip-exit0", '[ "$cepa_ln_skip" = 0 ] || {', 'true || {', None),
    ("resume-any-branch", 'elif [ "$cepa_ln_br" != "$cepa_ln_park" ] && {', 'elif false && {', None),
    ("resume-never", 'elif ! git show-ref --verify -q "refs/heads/$cepa_ln_park"; then cepa_ln_why=',
     'elif true; then cepa_ln_why=', None),
    ("create-no-base-fetch", '  cepa_ln_fetch=\n  timeout -k 2 60 git fetch -q origin "+refs/heads/',
     '  cepa_ln_fetch=\n  true timeout -k 2 60 git fetch -q origin "+refs/heads/', None),
    ("create-no-step0-fetch", 'if [ "$cepa_ln_action" = create ]; then\n  timeout -k 2 60 git fetch',
     'if [ "$cepa_ln_action" = create ]; then\n  true timeout -k 2 60 git fetch', None),
    ("rm-agent-ok", 'if [ "$cepa_ln_agents" != 0 ]; then', 'if false; then', None),
    ("rm-force", '--worktree "id:$r_id" --run-hooks --json', '--worktree "id:$r_id" --run-hooks --force --json', None),
    ("rm-unproved", '[ "$w_id" != "$r_id" ] || failed', 'true || failed', None),
    ("rm-hook-ignored", '"? "*) ;;', '"? "*|worktree_archive_hook_failed*) ;;', None),
    ("rm-timeout-is-failure", 'removed|unknown|"runtime_timeout "*|', 'removed|unknown|', None),
    ("rm-in-progress-is-failure", '|"worktree_removal_in_progress "*|', '|', None),
    ("rm-partial-names-raw", "tr -cd 'A-Za-z0-9._/\\n-' | ", "", None),
    ("count-ok", 'if r.get("totalCount") != len(rows) or len(rows) >= LIMIT:', 'if len(rows) >= LIMIT:', None),
    ("rm-git-proof-skipped", '  failed "removal not proved — $r_path is still in git worktree list"',
     '  true "removal not proved — $r_path is still in git worktree list"', None),
    ("rm-not-in-git-ok", '  kept "kept $cepa_ln_lane — $r_path is not in this repo\'s git worktree list"',
     '  true "kept $cepa_ln_lane — $r_path is not in this repo\'s git worktree list"', None),
    ("rm-sidebar-ok", '[ "$w_mode" != fixed ] || [ "$w_name" = "$cepa_ln_lane" ] \\', 'true \\', None),
    ("rm-other-shows-ok", '  elif [ "$w_name" = "$cepa_ln_lane" ]; then', '  elif false; then', None),
    ("rm-no-fetch", 'timeout -k 2 60 git fetch -q --prune origin', 'true timeout -k 2 60 git fetch -q --prune origin', None),
    ("name-dup-ok", 'if grep -qxF -- "$w_base" <<<', 'if false && grep -qxF -- "$w_base" <<<', None),
    ("create-displayname-ok", '[ "$w_base" = "$cepa_ln_lane" ] || [ "$w_name" = "$cepa_ln_lane" ] || continue\n    cepa_ln_taken=',
     '[ "$w_base" = "$cepa_ln_lane" ] || continue\n    cepa_ln_taken=', None),
    # HOOKS (L76)
    ("hook-unset-implicit-off", 'eff = pol or ("local-only" if loc else "shared-only")', 'eff = pol or "shared-only"', None),
    ("hook-run-both-ok", 'if eff == "run-both" and loc:', 'if False:', None),
    ("hook-local-compare-off", 'elif eff == "local-only" and loc != y:', 'elif False:', None),
    ("hook-unknown-policy-ok", 'if pol is not None and pol not in ("local-only", "run-both", "shared-only"):', 'if False:', None),
    ("hook-yaml-block-ok", 'elif v[0] in "|>[{&*!@`%":', 'elif False:', None),
    ("hook-yaml-dup-ok", "            if found is not None:\n                sys.exit(1)", "            if False:\n                sys.exit(1)", None),
    ("create-hook-unchecked", "|| kept \"not created — Orca's saved hook settings shadow orca.yaml:",
     "|| true \"not created — Orca's saved hook settings shadow orca.yaml:", None),
    ("rm-hook-unchecked", "|| kept \"kept $cepa_ln_lane — Orca's saved hook settings shadow orca.yaml:",
     "|| true \"kept $cepa_ln_lane — Orca's saved hook settings shadow orca.yaml:", None),
    ("hook-toplevel-any", '                if not re.match(r"[A-Za-z_][A-Za-z0-9_-]*\\s*:(\\s|$)", s):',
     '                if False:', None),
    ("hook-indented-doc-ok", "            if not top:\n                sys.exit(1)", "            if False:\n                sys.exit(1)", None),
    ("hook-null-ok", 'if re.fullmatch(r"(?i)~|null', 'if False and re.fullmatch(r"(?i)~|null', None),
    ("hook-python-strip", "loc = loc.strip(JS_WS)", "loc = loc.strip()", None),
    ("post-park-hook-unchecked", '  [ "$cepa_ln_hook" = ok ] \\\n    || failed "the lane is created and parked',
     '  true \\\n    || failed "the lane is created and parked', None),
    ("ls-remote-ignored", '[ "$cepa_ln_lrc" != 2 ] || kept', 'true || kept', None),
    ("hook-output-relayed", 'print(code, x if type(x) is int else "?")',
     'print(code, x if type(x) is int else "?", (data.get("output") or "")[:80])', None),
    # CREATE, L79
    ("create-timeout-fails", '*:runtime_timeout|*:runtime_unavailable', '*:runtime_unavailable', None),
    ("create-drop-fails", '*:runtime_timeout|*:runtime_unavailable|*:invalid_runtime_response)', '*:runtime_timeout)', None),
    ("create-garbage-misworded", '0:) cepa_ln_cwhy="no JSON at exit 0" ;;', '0:x) ;;', None),
    ("poll-unread-says-absent", '[ "$cepa_ln_pgood" != 0 ] || cepa_ln_saw=', 'true || cepa_ln_saw=', None),
    ("create-nojson-fails", '*:) cepa_ln_cwhy="no JSON; the 180 s bound may have killed it" ;;', '*:) failed "worktree create failed" ;;', None),
    ("create-nocode-fails", '"1:?") cepa_ln_cwhy="no error code" ;;', '"1:?") failed "worktree create failed" ;;', None),
    ("create-definite-polled", '*) failed "worktree create failed ($cepa_ln_cerr)" "check', '*) cepa_ln_cwhy=x; true "check', None),
    ("poll-one-read", '[ "$cepa_ln_pn" -lt 12 ] &&', '[ "$cepa_ln_pn" -lt 1 ] &&', None),
    ("poll-thirteen-reads", '[ "$cepa_ln_pn" -lt 12 ] &&', '[ "$cepa_ln_pn" -lt 13 ] &&', None),
    ("poll-no-clock", '[ $(($(date +%s) - t0 + 10)) -lt 120 ] || break', 'true || break', None),
    ("poll-no-sleep", '    sleep 10\n  done\n  [ -n "${c_id:-}" ]', '    :\n  done\n  [ -n "${c_id:-}" ]', None),
    ("poll-two-rows-ok", '[ "$hits" -le 1 ] \\', 'true \\', None),
    ("poll-unsettled-ok", '[ "$c_mode $c_name" != "fixed $cepa_ln_lane" ] || return 0', 'return 0', None),
    ("poll-any-row", '[ "$w_base" = "$cepa_ln_lane" ] || [ "$w_name" = "$cepa_ln_lane" ] || continue\n        hits=', 'hits=', None),
    ("poll-end-says-rerun", '"do not start another create: re-check', '"run create again: re-check', None),
    ("poll-end-no-appear", 'a lane may still appear, because', 'because', None),
    # RM, L77
    ("rm-empty-reflog-ok", 'if [ -z "$cepa_ln_refl" ]; then', 'if false; then', None),
    ("rm-empty-reflog-no-hop", '[ "$cepa_ln_head" != "$cepa_ln_tiprev" ] \\\n    || cepa_ln_step=', 'true \\\n    || cepa_ln_step=', None),
    ("rm-terms-live-ignored", 'if [ "$cepa_ln_live" = 0 ]; then', 'if true; then', None),
    ("rm-terms-no-orphans", 'if x.get("orphaned") is True and', 'if False and', None),
    ("rm-terms-noterm-dropped", '[ "$cepa_ln_noterm" = 0 ] || cepa_ln_end+=', 'true || cepa_ln_end+=', None),
    ("rm-terms-other-pane", 'elif a.get("paneKey") not in panes:', 'elif False:', None),
    ("rm-agent-advice-lost", 'cepa_ln_end="close the agent in $cepa_ln_lane, then ask again"\n', 'cepa_ln_end="check $cepa_ln_lane"\n', None),
    ("rm-partial-unreported", '[ -n "$cepa_ln_gone" ] || failed', 'false || failed', None),
    ("rm-partial-always", '[ -n "$cepa_ln_gone" ] || failed', 'true || failed', None),
    ("rm-retry-plain", "if [ -n \"$cepa_ln_st\" ] && ! grep -qv '^ D ' <<<\"$cepa_ln_st\"; then", 'if false; then', None),
    ("rm-retry-any-change", "if [ -n \"$cepa_ln_st\" ] && ! grep -qv '^ D ' <<<\"$cepa_ln_st\"; then", 'if [ -n "$cepa_ln_st" ]; then', None),
    ("rm-exit2-plain", '[ "$cepa_ln_x" != 2 ] || [ -z "$cepa_ln_tiprev" ] || [ "$cepa_ln_head" = "$cepa_ln_tiprev" ] \\', 'true \\', None),
    ("rm-exit2-any-code", '[ "$cepa_ln_x" != 2 ] || [ -z "$cepa_ln_tiprev" ] ||', '[ -z "$cepa_ln_tiprev" ] ||', None),
    ("rm-exit2-no-trunk", '[ "$cepa_ln_x" != 2 ] || [ -z "$cepa_ln_tiprev" ] ||', '[ "$cepa_ln_x" != 2 ] ||', None),
    ("rm-exit2-at-tip", '[ -z "$cepa_ln_tiprev" ] || [ "$cepa_ln_head" = "$cepa_ln_tiprev" ] \\', '[ -z "$cepa_ln_tiprev" ] \\', None),
    ("rm-refl-no-trunk-command", '[ -n "$cepa_ln_tiprev" ] \\\n    || cepa_ln_end=', 'true \\\n    || cepa_ln_end=', None),
    ("trunk-no-override", 'if [ -n "${body:-}" ]; then', 'if false; then', None),
    ("trunk-unreadable-skipped", '  if [ -n "$unread" ]; then', '  if false; then', None),
    ("trunk-link-skipped", 'if [ -e "$f" ] || [ -L "$f" ]; then', 'if [ -e "$f" ]; then', None),
    ("trunk-bad-not-refused", '[ -z "$cepa_ln_trunk_bad" ] || kept', 'true || kept', None),
    ("trunk-any-section", '[ -n "$sec" ] || continue', ':', None),
    ("trunk-doubled-ok", 'elif [ "$hits" -gt 1 ]; then', 'elif false; then', None),
    ("trunk-bad-falls-back", '''cepa_ln_trunk_bad=1 cepa_ln_trunk_why="cepa.local.md's trunk: is not a branch name"''', 'cepa_ln_trunk=main', None),
    ("trunk-no-strip", 'val=${v#origin/}', 'val=$v', None),
    ("trunk-not-passed", '"$r_path" ${cepa_ln_trunk:+"$cepa_ln_trunk"} </dev/null', '"$r_path" </dev/null', None),
    ("yaml-compares-main", '"refs/remotes/origin/$cepa_ln_trunk:orca.yaml"', '"refs/remotes/origin/main:orca.yaml"', None),
    ("yaml-unknown-trunk-ok", '[ -n "$cepa_ln_trunk" ] \\\n    || kept', 'true \\\n    || kept', None),
]
SKILL_MUTANTS = [
    ("block-unquoted", "orca-lane.sh\" <<'CEPA_FIELDS' || true", "orca-lane.sh\" <<CEPA_FIELDS || true", None),
    ("rule2-rerun-advice", "A `failed` create is not run again\n       while the lane is absent from Orca's list:",
     "A `failed` create is run again\n       as is:", None),
]
HELPER_MUTANTS = [
    ("helper-ancestor-unchecked", 'if git -C "$lp" merge-base --is-ancestor "$s" "${nh#*:}" 2>/dev/null; then ok[$s]=1',
     'if true; then ok[$s]=1', None),
    ("helper-base-unchecked", '$st == MERGED && " $targets " == *" $bb "* &&', '$st == MERGED &&', None),
    ("helper-no-trunk-target", 'targets=$trunk\n', 'targets=\n', None),
    ("helper-no-default-target", '[ -z "$dflt" ] || [ "$dflt" = "$trunk" ] || targets+=', 'true || targets+=', None),
    ("helper-default-required", '[ -n "$dflt" ] || [ -n "$trunk" ] || {', '[ -n "$dflt" ] || {', None),
    ("helper-trunk-absent-ok", '|| { echo "unknown — origin has no trunk branch $trunk"; exit 3; }', '|| true', None),
    ("helper-fork-ok", '$h =~ ^[0-9a-f]{40}$ && $x == false ]]', '$h =~ ^[0-9a-f]{40}$ ]]', None),
    ("helper-merge-guard-off", '  [ -z "$m" ]\n}', '  true\n}', None),
    ("helper-no-amend-rule", 'if [ -n "$a" ] && {', 'if false && {', None),
    ("helper-no-default-patch", 'if patch_in "refs/remotes/origin/$t" "$s"; then ok[$s]=5', 'if false; then ok[$s]=5', None),
    ("helper-gh-failure-ok", '    || { echo "unknown — gh pr list failed for branch $b"; exit 3; }', '    || true', None),
]
LEGS = ["FIELDS", "SCOPE", "READS", "CREATE", "NAME", "RM", "HOOKS", "BLOCK", "WSLHOST", "HOSTLANE", "HOSTREPO", "SUFFIX"]

# Calibrated sets for the mutants written None above (kept apart so each
# mutant line stays readable). Measured by running this file, then read.
EXPECT = {
    "list-unscoped": {"SCOPE list is scoped by repo id"},
    "truncated-ok": {"READS listpartial is UNKNOWN for name", "READS listpartial is UNKNOWN for rm",
                     "READS listpartial is UNKNOWN for create", "READS pspartial keeps the lane"},
    "omitted-local-ignored": {"READS a refused read's note comes before the Ending line", "READS listomitlocal is UNKNOWN for create", "READS listomitlocal is UNKNOWN for name",
                              "READS listomitlocal is UNKNOWN for rm",
                              "READS omitted host, local not covered, refusal names the host"},
    "omitted-always-unknown": {"READS omitted host, local covered, create counts", "READS omitted host, local covered, name counts",
                               "READS omitted host, local covered, rm counts", 'READS the omitted-host note is the last line'},
    'omitted-strict-off': {'READS ps omits a host, local covered, rm keeps the lane', 'READS the note comes before the Ending line', 'WSLHOST omitted WSL host beside another omitted host keeps the lane', 'WSLHOST omitted host that is not the WSL host keeps the lane'},
    "omitted-scope-shape": {"READS listnohost is UNKNOWN for create", "READS listnohost is UNKNOWN for name",
                            "READS listnohost is UNKNOWN for rm"},
    'omitted-note-off': {"READS a refused read's note comes before the Ending line", 'READS omitted host, local covered, create counts', 'READS omitted host, local covered, name counts', 'READS omitted host, local covered, rm counts', 'READS omitted host, local not covered, refusal names the host', 'READS ps omits a host, local covered, rm keeps the lane', 'READS the note comes before the Ending line', 'READS the omitted-host note is the last line', 'WSLHOST measured omitted id maps to the WSL host by its id', 'WSLHOST omitted host read clean on its server', 'WSLHOST omitted host that is not the WSL host keeps the lane'},
    "omitted-note-after-ending": {"READS a refused read's note comes before the Ending line", 'READS the note comes before the Ending line'},
    "ps-failure-ok": {"READS psfail keeps the lane"},
    "basename-unchecked": {"CREATE suffixed path kept"},
    "branch-unchecked": {"CREATE suffixed branch kept"},
    "ahead-unchecked": {"CREATE park branch with a commit kept", "CREATE park branch with a commit not deleted"},
    "park-exists-ok": {"CREATE park branch exists"},
    "show-unchecked": {"CREATE stale show"},
    "name-renames-main": {"NAME renames automatic non-main lanes only", "NAME set by full id only",
                          "NAME second run is a no-op", "BLOCK runs name", "SCOPE name never renames another repo's lane",
                          "SUFFIX NAME skips a name another lane shows with the suffix", "SUFFIX NAME proves a rename Orca shows with the suffix", "SUFFIX NAME second run with the suffix is a no-op"},
    "name-unverified": {"NAME set that does not stick"},
    "rm-dirty-ok": {"RM a mixed change is not called a partial removal", "RM tracked change", "RM untracked file"},
    "rm-agent-ok": {"RM done agent names its terminal", "RM done agent with no terminal",
                    "RM done agents, one with no terminal", "RM live agent",
                    "RM live agent keeps the plain advice", "RM orphaned terminal is named",
                    "RM terminal list by full id, no --full", "RM terminal read fails"},
    "rm-force": {"RM exact rm argv (no --force, no waiver)", "SUFFIX rm takes this repo's lane only"},
    "rm-unproved": {"RM a removal in progress is not a partial removal", "RM a timeout is not a partial removal",
                    "RM reply says removed but lane stays"},
    "rm-hook-ignored": {"RM archive hook fails", "RM hook exit 1 behind the tip stays plain",
                        "RM hook exit 2 at the tip stays plain", "RM hook exit 2 behind the tip names the re-park",
                        "RM hook exit 2 with no trunk names no re-park"},
    # Unquoted, the heredoc no longer matches the fill, so <cli> stays and
    # every BLOCK case that fills it goes red.
    "count-ok": {"READS listcount is UNKNOWN for create", "READS listcount is UNKNOWN for name",
                 "READS listcount is UNKNOWN for rm"},
    "rm-reflog-unknown-ok": {"RM a trunk origin lacks is unknown", "RM gh fails",
                             "RM helper exits 0 without a landed line"},
    "rm-yaml-dirty-ok": {"RM main orca.yaml uncommitted"},
    "confirm-unchecked": {"FIELDS rm confirm differs"},
    "rm-confirm-optional": {"FIELDS rm without confirm"},
    "name-skip-exit0": {"NAME a skip ends with an Ending line", "NAME renames automatic non-main lanes only",
                        "NAME second run is a no-op", "NAME skips a name another lane shows", "SUFFIX NAME skips a name another lane shows with the suffix"},
    "resume-any-branch": {"CREATE does not resume a lane on another branch", "CREATE refused resume deletes nothing"},
    # The refusal then names another reason, so the on-another-branch case
    # reads red too.
    "resume-never": {"CREATE does not resume a lane on another branch",
                     "CREATE resume parks detached and deletes the park branch",
                     "CREATE resumes a lane detached at its park tip",
                     "CREATE resumes a lane left on its park branch",
                     "CREATE resumes a lane that showed after the poll", "HOOKS a resume onto a shadow fails"},
    "create-no-base-fetch": {"CREATE re-fetches a stale origin/base"},
    "rm-reflog-ok": {"RM PR into another base", "RM PR into dev with no override keeps the lane",
                     "RM PR into neither trunk nor default", "RM branch with no merged PR", "RM fork PR",
                     "RM merge commit whose parent landed", "RM reflog-only commit",
                     "RM unpushed commit the PR head lacks"},
    "rm-yaml-unequal-ok": {"RM main orca.yaml edited under skip-worktree", "RM main orca.yaml unpushed",
                           "RM orca.yaml no override compares the default",
                           "RM orca.yaml override outside Conventions is not read"},
    "rm-landed-line-unchecked": {"RM helper exits 0 without a landed line"},
    # The amend case then counts its old commit under rule 1, not rule 3.
    "helper-ancestor-unchecked": {"RM unpushed commit the PR head lacks", "RM amended-away commit"},
    "helper-base-unchecked": {"RM PR into another base", "RM PR into dev with no override keeps the lane",
                              "RM PR into neither trunk nor default"},
    "helper-fork-ok": {"RM fork PR"},
    "helper-merge-guard-off": {"RM merge commit whose parent landed"},
    "helper-no-amend-rule": {"RM amended-away commit"},
    "helper-no-default-patch": {"RM detached commit landed as an equal patch", "RM equal patch on the trunk lands"},
    "helper-gh-failure-ok": {"RM gh fails"},
    "rm-git-proof-skipped": {"RM Orca drops the row but git keeps the worktree"},
    "rm-not-in-git-ok": {"RM row not in git worktree list"},
    "rm-sidebar-ok": {"RM fixed sidebar name differs", "SUFFIX a doubled suffix is refused", "SUFFIX a prefix is refused",
                      "SUFFIX another repo's name as suffix is refused",
                      "SUFFIX an unreadable repo name keeps the lane"},
    "rm-other-shows-ok": {"RM another lane shows the name", "SUFFIX another lane shows the name with the suffix"},
    "rm-no-fetch": {"RM stale origin ref does not vouch"},
    "name-dup-ok": {"NAME skips a name another lane shows", "SUFFIX NAME skips a name another lane shows with the suffix"},
    "create-displayname-ok": {"CREATE name taken as a display name only"},
    "hook-output-relayed": {"RM archive hook fails", "RM hook exit 1 behind the tip stays plain",
                            "RM hook exit 2 at the tip stays plain",
                            "RM hook exit 2 behind the tip names the re-park",
                            "RM hook exit 2 with no trunk names no re-park"},
    "hook-unset-implicit-off": {"HOOKS unset with a local script refuses", "HOOKS rm unset with a local archive refuses",
                                "HOOKS a local script Python would strip but JS keeps refuses"},
    "hook-run-both-ok": {"HOOKS run-both with a local script refuses"},
    # An unset policy with a local script is local-only, so its cases go red too.
    "hook-local-compare-off": {"HOOKS local-only differing refuses", "HOOKS local-only empty refuses",
                               "HOOKS a local script Python would strip but JS keeps refuses",
                               "HOOKS a resume onto a shadow fails",
                               "HOOKS checks origin's current orca.yaml, not a stale local ref",
                               "HOOKS unset with a local script refuses", "HOOKS rm local-only empty archive refuses",
                               "HOOKS rm unset with a local archive refuses"},
    "hook-unknown-policy-ok": {"HOOKS unknown policy refuses", "HOOKS rm unknown shape refuses"},
    # A block scalar is also caught by the continuation-line check; only a
    # flow value reaches this guard alone.
    "hook-yaml-block-ok": {"HOOKS orca.yaml flow value"},
    "hook-yaml-dup-ok": {"HOOKS orca.yaml duplicate key"},
    "create-hook-unchecked": {"HOOKS local-only differing refuses", "HOOKS local-only empty refuses",
                              "HOOKS a local script Python would strip but JS keeps refuses",
                              "HOOKS checks origin's current orca.yaml, not a stale local ref",
                              "HOOKS unset with a local script refuses", "HOOKS run-both with a local script refuses"},
    # The reader-shape cases push their orca.yaml from another clone, so
    # without step 0 the pre-create check reads the stale plain one and the
    # post-park check then fails them (exit 3) instead of refusing.
    "create-no-step0-fetch": {"HOOKS checks origin's current orca.yaml, not a stale local ref",
                              "HOOKS a base origin lacks refuses", "HOOKS a failed fetch refuses",
                              "HOOKS orca.yaml BOM refuses", "HOOKS orca.yaml indented document refuses",
                              "HOOKS orca.yaml null value refuses", "HOOKS orca.yaml quoted top-level key refuses"},
    "hook-toplevel-any": {"HOOKS orca.yaml BOM refuses", "HOOKS orca.yaml quoted top-level key refuses"},
    "hook-indented-doc-ok": {"HOOKS orca.yaml indented document refuses"},
    "hook-null-ok": {"HOOKS orca.yaml null value refuses"},
    "hook-python-strip": {"HOOKS a local script Python would strip but JS keeps refuses"},
    "post-park-hook-unchecked": {"HOOKS a resume onto a shadow fails"},
    "ls-remote-ignored": {"HOOKS a base origin lacks refuses"},
    "rm-hook-unchecked": {"HOOKS rm local-only empty archive refuses", "HOOKS rm unset with a local archive refuses"},
    "block-unquoted": {"BLOCK shell text in the lane runs nothing", "BLOCK runs name",
                       "BLOCK quoted heredoc holds cli, action, lane, base, confirm"},
    # L79 and L77.
    "trunk-bad-not-refused": {"RM an unusable override refuses before the reflog"},
    "trunk-link-skipped": {"RM cepa.local.md as a dangling link is unknown"},
    "trunk-unreadable-skipped": {"RM cepa.local.md as a dangling link is unknown",
                                 "RM cepa.local.md as a directory is unknown"},
    "rm-refl-no-trunk-command": {"RM empty reflog with no trunk names no command"},
    "rm-exit2-no-trunk": {"RM hook exit 2 with no trunk names no re-park"},
    "poll-unread-says-absent": {"CREATE poll with no complete read"},
    "create-garbage-misworded": {"CREATE no JSON at exit 0 is polled"},
    "create-drop-fails": {"CREATE a dropped connection is polled"},
    "rm-partial-names-raw": {"RM a deleted path is stripped"},
    "rm-in-progress-is-failure": {"RM a removal in progress is not a partial removal"},
    "rm-timeout-is-failure": {"RM a timeout is not a partial removal",
                              "RM a timeout then a finished removal is removed"},
    "create-timeout-fails": {"CREATE a row not settled is read again",
                             "CREATE a row that never settles goes to step 3",
                             "CREATE a timeout at exit 0 is polled", "CREATE lane later than the poll",
                             "CREATE no lane Ending line", "CREATE no lane after the poll",
                             "CREATE poll counts incomplete reads", "CREATE poll is 12 reads, 10 s apart",
                             "CREATE poll stops at the 120 s clock", "CREATE poll with no complete read",
                             "CREATE reads until the row settles",
                             "CREATE timeout makes one create and reads again",
                             "CREATE timeout parks detached and deletes the park branch",
                             "CREATE timeout then the lane shows", "CREATE two rows after a timeout",
                             "CREATE two rows are left on disk"},
    "create-nojson-fails": {"CREATE a kill is polled", "CREATE no JSON is polled"},
    "create-nocode-fails": {"CREATE no error code is polled"},
    "create-definite-polled": {"CREATE a definite error is not polled", "CREATE a definite error reads no list",
                               "CREATE create fails"},
    "poll-one-read": {"CREATE a dropped connection is polled", "CREATE a kill is polled",
                      "CREATE a row not settled is read again", "CREATE a row that never settles goes to step 3",
                      "CREATE a timeout at exit 0 is polled", "CREATE no JSON at exit 0 is polled",
                      "CREATE no JSON is polled", "CREATE no error code is polled",
                      "CREATE no lane after the poll", "CREATE poll counts incomplete reads",
                      "CREATE poll is 12 reads, 10 s apart", "CREATE poll stops at the 120 s clock",
                      "CREATE poll with no complete read", "CREATE reads until the row settles",
                      "CREATE timeout makes one create and reads again",
                      "CREATE timeout parks detached and deletes the park branch",
                      "CREATE timeout then the lane shows", "CREATE two rows after a timeout",
                      "CREATE two rows are left on disk"},
    "poll-thirteen-reads": {"CREATE no lane after the poll", "CREATE poll counts incomplete reads",
                            "CREATE poll is 12 reads, 10 s apart", "CREATE poll with no complete read"},
    "poll-no-clock": {"CREATE poll stops at the 120 s clock"},
    "poll-no-sleep": {"CREATE poll is 12 reads, 10 s apart", "CREATE timeout makes one create and reads again"},
    "poll-two-rows-ok": {"CREATE two rows after a timeout"},
    "poll-unsettled-ok": {"CREATE a row not settled is read again", "CREATE reads until the row settles"},
    "poll-any-row": {"CREATE a dropped connection is polled", "CREATE a kill is polled",
                     "CREATE a row not settled is read again", "CREATE a row that never settles goes to step 3",
                     "CREATE a timeout at exit 0 is polled", "CREATE lane later than the poll",
                     "CREATE no JSON at exit 0 is polled", "CREATE no JSON is polled",
                     "CREATE no error code is polled", "CREATE no lane Ending line",
                     "CREATE no lane after the poll", "CREATE poll counts incomplete reads",
                     "CREATE poll is 12 reads, 10 s apart", "CREATE poll stops at the 120 s clock",
                     "CREATE reads until the row settles",
                     "CREATE timeout parks detached and deletes the park branch",
                     "CREATE timeout then the lane shows", "CREATE two rows after a timeout",
                     "CREATE two rows are left on disk"},
    "poll-end-says-rerun": {"CREATE no lane Ending line", "CREATE no lane after the poll"},
    "poll-end-no-appear": {"CREATE lane later than the poll", "CREATE no lane after the poll",
                           "CREATE poll with no complete read"},
    "rm-empty-reflog-ok": {"RM empty reflog at the tip", "RM empty reflog behind the tip",
                           "RM empty reflog with no trunk names no command",
                           "RM the at-tip remedy clears an empty reflog",
                           "RM the behind-tip remedy clears an empty reflog"},
    "rm-empty-reflog-no-hop": {"RM empty reflog at the tip", "RM the at-tip remedy clears an empty reflog"},
    "rm-terms-live-ignored": {"RM live agent keeps the plain advice"},
    "rm-terms-no-orphans": {"RM orphaned terminal is named"},
    "rm-terms-noterm-dropped": {"RM done agents, one with no terminal"},
    "rm-terms-other-pane": {"RM done agent with no terminal", "RM done agents, one with no terminal"},
    "rm-agent-advice-lost": {"RM live agent keeps the plain advice", "RM terminal read fails"},
    "rm-partial-unreported": {"RM a deleted path is stripped", "RM partial removal is Orca's"},
    "rm-partial-always": {"RM a failure with no deletion stays plain"},
    "rm-retry-plain": {"RM retry after a partial removal", "RM the partial-removal remedy clears the lane"},
    "rm-retry-any-change": {"RM a mixed change is not called a partial removal"},
    "rm-exit2-plain": {"RM hook exit 2 behind the tip names the re-park"},
    "rm-exit2-any-code": {"RM hook exit 1 behind the tip stays plain"},
    "rm-exit2-at-tip": {"RM hook exit 2 at the tip stays plain"},
    "trunk-no-override": {"RM PR into the trunk lands", "RM a trunk origin lacks is unknown",
                          "RM a trunk with no default read lands",
                          "RM an unusable override refuses before the reflog", "RM equal patch on the trunk lands",
                          "RM orca.yaml doubled override is unknown", "RM orca.yaml malformed override is unknown",
                          "RM orca.yaml override compares the trunk",
                          "RM orca.yaml override with origin/ and backticks"},
    "trunk-any-section": {"RM PR into neither trunk nor default",
                          "RM PR into the default still lands with a trunk set", "RM PR into the trunk lands",
                          "RM a trunk with no default read lands", "RM equal patch on the trunk lands",
                          "RM orca.yaml override compares the trunk",
                          "RM orca.yaml override outside Conventions is not read"},
    "trunk-doubled-ok": {"RM orca.yaml doubled override is unknown"},
    "trunk-bad-falls-back": {"RM an unusable override refuses before the reflog",
                             "RM orca.yaml malformed override is unknown"},
    "trunk-no-strip": {"RM orca.yaml override with origin/ and backticks"},
    "trunk-not-passed": {"RM PR into the trunk lands", "RM a trunk origin lacks is unknown",
                         "RM a trunk with no default read lands", "RM equal patch on the trunk lands"},
    "yaml-compares-main": {"RM orca.yaml override compares the trunk",
                           "RM orca.yaml override with origin/ and backticks"},
    "yaml-unknown-trunk-ok": {"RM orca.yaml with no trunk at all"},
    "rule2-rerun-advice": {"BLOCK rule 2 does not re-run a failed create"},
    "helper-no-trunk-target": {"RM PR into the trunk lands", "RM a trunk with no default read lands",
                               "RM amended-away commit", "RM checkout HEAD~1 in the reflog",
                               "RM detached commit landed as an equal patch", "RM equal patch on the trunk lands",
                               "RM reused lane after a squash merge"},
    "helper-no-default-target": {"RM PR into the default still lands with a trunk set",
                                 "RM equal patch on the trunk lands"},
    "helper-default-required": {"RM a trunk with no default read lands"},
    "helper-trunk-absent-ok": {"RM a trunk origin lacks is unknown"},
}

passed = failed = 0


def ok(m):
    global passed
    passed += 1


def miss(m):
    global failed
    failed += 1
    print("MISS " + m)


def run_check(script, skill, helper=HELPER):
    r = subprocess.run(["bash", CHECK, script, skill, helper], capture_output=True, text=True, timeout=600)
    names = set()
    for l in r.stdout.splitlines():
        if l.startswith("MISS "):
            names.add(l[5:].split(": ", 1)[0].split(" | ", 1)[0])
    # A check that crashed prints no summary: its partial MISS set proves
    # nothing, so it is a case of its own (PR #118 review).
    if not re.search(r"^-- \d+/\d+ checks passed --$", r.stdout, re.M) or "Traceback" in r.stderr:
        names.add("CRASHED")
    return r.returncode, names


jobs = [("script", m) for m in MUTANTS] + [("skill", m) for m in SKILL_MUTANTS] + \
       [("helper", m) for m in HELPER_MUTANTS]
spec = os.environ.get("CEPA_LANE_CONTROLS_SHARD", "1/1")
sm = re.fullmatch(r"([1-9][0-9]?)/([1-9][0-9]?)", spec)
if not sm or int(sm.group(1)) > int(sm.group(2)):
    print("MISS --shard is %r, want I/N with 1 <= I <= N" % spec)
    sys.exit(1)
SHARD, NSHARDS = int(sm.group(1)), int(sm.group(2))


def shard_of(i, n):
    return i % n + 1


# Names must be unique: each result, and each mutant's temp dir, is keyed by
# name. Shard membership comes from the list index, not the name.
mnames = [m[0] for _, m in jobs]
dup = sorted({n for n in mnames if mnames.count(n) > 1})
(ok if not dup else miss)("mutant names are unique" + ("" if not dup else ": %r" % dup[:3]))


def shard_split(n):
    """The mutant names each of shards 1..n runs, as a list of n lists."""
    return [[x for i, x in enumerate(mnames) if shard_of(i, n) == s] for s in range(1, n + 1)]


def wf_problems(wf):
    """What is wrong with how the workflow text runs the shards; [] if sound.
    Each `--shard I/N` run line must be the plain step form, in its own job,
    with exactly `if: ${{ !cancelled() }}` on the step (so `always()`, which
    keeps a cancelled run's shard running, fails: L117), no job-level `if:`, and no
    continue-on-error, and the lines must be 1/N..N/N, each once. Any other
    non-comment line that names the controls script is a problem, so a block
    scalar (`run: |`) or a quoted form fails closed instead of being skipped."""
    probs, specs = [], []
    body = wf.split("\njobs:\n", 1)[-1]
    for job in re.split(r"(?m)^  (?=[A-Za-z0-9_-]+:[ \t]*$)", body)[1:]:
        jname, lines = job.split(":", 1)[0], job.splitlines()
        hits = []
        for k, line in enumerate(lines):
            if "check-orca-lane-controls.sh" not in line or line.lstrip().startswith("#"):
                continue
            m = re.fullmatch(r"        run: bash scripts/check-orca-lane-controls\.sh --shard (\S+)", line)
            if not m:
                probs.append("%s: unrecognized line %r" % (jname, line.strip()))
                continue
            hits.append(m.group(1))
            step = k
            while step > 0 and not lines[step].startswith("      - "):
                step -= 1
            if "        if: ${{ !cancelled() }}" not in lines[step:k]:
                probs.append("%s: the --shard %s step has no `if: ${{ !cancelled() }}`" % (jname, m.group(1)))
        if not hits:
            continue
        specs += hits
        if len(hits) > 1:
            probs.append("%s: runs %d shards in one job" % (jname, len(hits)))
        if any(re.match(r"    if:", l) for l in lines):
            probs.append("%s: job-level `if:`" % jname)
        if any(re.match(r"\s+continue-on-error:", l) for l in lines):
            probs.append("%s: continue-on-error" % jname)
    want = ["%d/%d" % (i, len(specs)) for i in range(1, len(specs) + 1)]
    if not specs or sorted(specs) != sorted(want):
        probs.append("shards %r, want each of %r once" % (specs, want))
    return probs, len(specs)


# Without this, a deleted, disabled or merged CI job silently drops 1/N of the
# mutants while every remaining job stays green.
wf = open(WORKFLOW, encoding="utf-8").read()
probs, want_n = wf_problems(wf)
(ok if not probs else miss)("%s runs shards 1/%d to %d/%d, one per job, each once%s"
                            % (WORKFLOW, want_n, want_n, want_n, "" if not probs else ": " + "; ".join(probs)))
# The shards of that N and of this run's N each partition the mutants, and no
# shard is empty: an empty shard passes on its baseline alone.
for n in sorted({want_n or 1, NSHARDS}):
    parts = shard_split(n)
    (ok if sorted(sum(parts, [])) == sorted(mnames) and all(parts) else miss)(
        "shards of N=%d partition the %d mutants, none empty: sizes %r" % (n, len(mnames), [len(x) for x in parts]))
# Planted workflow edits, checked in process: each must make wf_problems red.
# The anchors name shard 2 and the LAST shard of the workflow's own N, so they
# follow the shard count instead of naming one (they named 4/24 until L115 cut
# 24 shards to 2, and a fixed anchor then reads as a broken plant, not a
# workflow defect). N below 2 leaves no second job to plant on: the anchors
# then miss, which is a MISS, never a skip.
NL = max(want_n, 2)
J2, J4 = "\n  orca-lane-2:\n", "\n  orca-lane-%d:\n" % NL
R4 = "        run: bash scripts/check-orca-lane-controls.sh --shard %d/%d\n" % (NL, NL)
R2 = "        run: bash scripts/check-orca-lane-controls.sh --shard 2/%d\n" % NL
WF_PLANTS = [
    ("two shards in one job", J2, "\n"),
    ("job-level if: false", J4, J4 + "    if: false\n"),
    ("continue-on-error on a job", J4, J4 + "    continue-on-error: true\n"),
    # From the last shard's job header to the next job header, so the job goes
    # and every other job stays.
    ("last shard job deleted", (lambda a: wf[a:a + len(J4) + re.search(
        r"(?m)^  (?=[A-Za-z0-9_-]+:[ \t]*$)|\Z", wf[a + len(J4):]).start()] if a >= 0 else J4)(wf.find(J4)), "\n"),
    ("last shard run line commented out", R4, R4.replace("        run:", "        # run:", 1)),
    ("last shard run line in a block scalar", R4,
     R4.replace("        run: ", "        run: |\n          ", 1)),
    ("last shard run line with || true", R4, R4[:-1] + " || true\n"),
    ("a quoted mention beside the last shard run line", R4,
     R4 + R4.replace("        run: ", "      - run: echo ", 1)),
    ("shard 2 step without if: !cancelled()", "        if: ${{ !cancelled() }}\n" + R2, R2),
    # L117: `always()` stays true after a cancel, so a cancelled run's shard
    # kept running and held the newer run `pending` in the concurrency group.
    # The same leg as the plant above refuses it (the exact line is missing);
    # this pins the one form that used to pass.
    ("shard 2 step with if: always()", "        if: ${{ !cancelled() }}\n" + R2,
     "        if: always()\n" + R2),
]
for label, old, new in WF_PLANTS:
    if wf.count(old) != 1:
        miss("workflow plant %r: anchor found %d times, want 1" % (label, wf.count(old)))
    else:
        (ok if wf_problems(wf.replace(old, new))[0] else miss)("workflow plant goes red: %s" % label)

# Every shard runs the unmutated copy first: a red mutant proves nothing in a
# job whose own baseline is not clean.
tmp = tempfile.mkdtemp(prefix="cepa-lane-controls-")
rc, names = run_check(SCRIPT, SKILL)
(ok if rc == 0 and not names else miss)("unmutated copy passes the check" + ("" if not names else ": %s" % sorted(names)))


def one(kind, m):
    name, old, new, want = m
    want = want if want is not None else EXPECT.get(name)
    src = {"script": SCRIPT, "skill": SKILL, "helper": HELPER}[kind]
    text = open(src).read()
    if text.count(old) != 1:
        return name, None, "anchor found %d times" % text.count(old), want
    d = os.path.join(tmp, name)
    os.makedirs(d)
    p = os.path.join(d, os.path.basename(src))
    open(p, "w").write(text.replace(old, new))
    rc, got = {"script": lambda: run_check(p, SKILL), "skill": lambda: run_check(SCRIPT, p),
               "helper": lambda: run_check(SCRIPT, SKILL, p)}[kind]()
    return name, got, None if rc else "check stayed green", want


mine = [j for i, j in enumerate(jobs) if shard_of(i, NSHARDS) == SHARD]
with concurrent.futures.ThreadPoolExecutor(max_workers=os.cpu_count() or 4) as ex:
    for name, got, why, want in ex.map(lambda j: one(*j), mine):
        if why:
            miss("%s: %s" % (name, why))
        elif got != want:
            miss("%s: MISS set %s, want %s" % (name, sorted(got), sorted(want or [])))
        else:
            ok(name)

# Each leg has a mutant that only its own cases kill. Every shard reads the
# calibrated sets of all mutants, so it runs the same in every shard; the run
# above proves this shard's mutants hit exactly their sets.
wants = {m[0]: (m[3] if m[3] is not None else EXPECT.get(m[0])) for _, m in jobs}
for leg in LEGS:
    own = [n for n, want in wants.items() if want and all(c.startswith(leg + " ") for c in want)]
    (ok if own else miss)("leg %s has a mutant only its cases kill" % leg)

shutil.rmtree(tmp, ignore_errors=True)
print("-- shard %d/%d: %d of %d mutants; %d/%d controls passed --"
      % (SHARD, NSHARDS, len(mine), len(jobs), passed, passed + failed))
sys.exit(1 if failed else 0)
PY
