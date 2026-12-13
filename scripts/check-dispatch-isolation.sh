#!/usr/bin/env bash
# Control for dispatch isolation: section 11 of
# plugins/cepa/skills/autonomy/SKILL.md. 11a says which dispatch needs a
# worktree and holds the READ-ONLY brief line a reader's prompt opens with;
# 11b holds the snapshot and cleanup blocks that remove the agent-* worktrees
# a dispatch left. This script READS both from there and never carries its own
# copy, or an edit to the shipped text would leave it green while it tested
# something nobody runs.
#
# Legs, in order:
#   BRIEF    — 11a's first ```text block is one line. It opens with
#              `READ-ONLY:` (the token a deny-by-default isolation hook, where
#              an operator has one, admits a dispatch on) and names every
#              forbidden verb below. The second ```text block carries both
#              source lines. The plan-review persona template, the one brief
#              that is a file, carries the line with only <why> filled in.
#   SITES    — every command or skill that declares a dispatch tier (11a's
#              home excluded) cites 11a and 11b and tells the orchestrator to
#              put the READ-ONLY line in the prompt; lfg names the parallel
#              writer's `isolation: "worktree"`. Zero sites is a MISS. This is
#              a substring test per file: it proves each file names the rule,
#              not that every dispatch in the file carries the line.
#   TOOLS    — every site that declares `allowed-tools` grants each
#              `git <verb>` the 11b blocks run. The verbs are read from the
#              blocks.
#   CLEANUP  — the shipped blocks run, under `bash -e` in a separate process,
#              against fixture repos with planted agent worktrees, with the
#              agent ids substituted as an orchestrator would (a planted quote
#              included), and with a fake Claude Code config dir whose
#              projects/*/<session>/subagents/agent-<id>.meta.json files name
#              the session's own agents (L123). Each fixture asserts the snapshot's output, the
#              cleanup's exact output lines AND what is left on disk
#              (worktree directory, branch, a planted marker file). A stub
#              `git` on PATH makes `status` or `worktree list` fail.
#   MUTANTS  — each is built from the shipped text by one substitution and must
#              turn its leg red. A mutant whose anchor text is gone is a MISS,
#              never a skip. A CLEANUP mutant may name the exact fixtures that
#              must kill it; any other killer set is a MISS (L112: the
#              `--points-at` tip mutants each die on one ancestor-only fixture).
#              The guard itself is tested on fixed killer sets.
#
# STATED LIMITS — a green run does not mean:
#   - an agent obeys the READ-ONLY line, or that an orchestrator substitutes
#     the right paths. This tests the text and the blocks, not the model.
#   - the Agent tool reports a kept worktree's path; 11c says so.
#   - the snapshot block's own run-name check is NOT covered: the cleanup
#     repeats it, so dropping either one alone changes no output, and neither
#     is mutated. Nor are the `HEAD unreadable`, `HEAD reflog unreadable`,
#     gone-path `branch reflog unreadable`, and removed-path `git branch -D
#     failed` branches: no fixture reaches them once the guards before them
#     pass. (The gone path's `git branch -D failed` and `git worktree remove
#     refused` are reached by stubs.)
#   - that Claude Code keeps writing the meta files where the block looks, or
#     sets CLAUDE_CODE_SESSION_ID (both measured on 2.1.346, not documented).
#     Without them the block falls back to the orchestrator's <ids>.
#   - an id line equal to the heredoc terminator CEPA_IDS. The orchestrator's
#     `^[a-z0-9]+$` check rejects it before substitution; the block cannot.
#   - SITES covers files that declare a dispatch tier (the TIER pattern); a
#     dispatch site that declares none is out of scope here and is
#     check-model-pins.sh's to find.
# Not registered in the mutation sweep, matching check-coord-write-guard.sh:
# the mutants above are this script's own per-leg proof.
set -u
cd "$(dirname "$0")/.." || { echo "MISS cannot enter repo root"; exit 1; }

python3 - <<'PY'
import glob, os, re, shutil, subprocess, sys, tempfile

HOME = "plugins/cepa/skills/autonomy/SKILL.md"
TEMPLATE = "plugins/cepa/skills/plan-review/references/subagent-template.md"
SITE_GLOBS = ["plugins/cepa/commands/*.md", "plugins/cepa/skills/*/SKILL.md"]
TIER = re.compile(r"model: (sonnet|opus|haiku)|no model override|model-pin:")
VERBS = ["`git checkout`", "`git switch`", "`git worktree`", "`git fetch`",
         "`git stash`", "`git commit`", "`git push`", "`gh pr checkout`", "detach HEAD"]
SOURCE = ["`git show <sha>:<path>`", "`git diff <base>...<sha>`",
          "Do not assume this checkout is on that commit.",
          "Read the files in this checkout as they are."]
passed = failed = 0
TMP = None

def ok(msg):
    global passed; passed += 1; print("PASS", msg)

def miss(msg):
    global failed; failed += 1; print("MISS", msg)

def finish():
    if TMP:
        shutil.rmtree(TMP, ignore_errors=True)
    print("-- %d/%d checks passed --" % (passed, passed + failed))
    sys.exit(1 if failed else 0)

def read(path):
    try:
        return open(path, encoding="utf-8", errors="replace").read()
    except OSError as e:
        miss("cannot read %s (%s) — an unread file is not a pass" % (path, e))
        finish()

def section(lines, prefix):
    start = next((i for i, l in enumerate(lines) if l.startswith(prefix)), None)
    if start is None:
        return None
    out, fence = [], False
    for l in lines[start + 1:]:
        if l.lstrip().startswith("```"):
            fence = not fence
        if not fence and re.match(r"#{1,3} ", l):
            break
        out.append(l)
    return "\n".join(out)

skill = read(HOME).splitlines()
S11A = section(skill, "### 11a.")
S11B = section(skill, "### 11b.")
if S11A is None or S11B is None:
    miss("%s lacks a '### 11a.' or '### 11b.' heading" % HOME)
    finish()

# --- BRIEF --------------------------------------------------------------------
def brief_line(text):
    blocks = re.findall(r"^```text\n(.*?)^```$", text, re.M | re.S)
    return blocks[0].rstrip("\n") if blocks else None

def source_block(text):
    blocks = re.findall(r"^```text\n(.*?)^```$", text, re.M | re.S)
    return blocks[1] if len(blocks) > 1 else ""

def brief(text, template):
    probs = []
    src = source_block(text)
    for s in SOURCE:
        if s not in src:
            probs.append("11a's source-line block does not carry %r" % s)
    line = brief_line(text)
    if line is None or "\n" in line or not line.strip():
        return ["11a's first ```text block must be exactly one non-empty line"]
    if not re.match(r"READ-ONLY:[^\S\n]*\S", line):
        probs.append("the brief line does not open with `READ-ONLY: <why>`")
    for v in VERBS:
        if v not in line:
            probs.append("the brief line does not name %s" % v)
    if "<why>" not in line:
        probs.append("the brief line has no <why> slot")
    else:
        pat = re.compile("^" + re.escape(line).replace(re.escape("<why>"), r"[^\n]+") + "$", re.M)
        if not pat.search(template):
            probs.append("%s does not carry the brief line" % TEMPLATE)
    return probs

TPL = read(TEMPLATE)
probs = brief(S11A, TPL)
if probs:
    for p in probs: miss("BRIEF: " + p)
else:
    ok("BRIEF: 11a's line opens with READ-ONLY, names %d verbs, and the persona template carries it" % len(VERBS))
LINE = brief_line(S11A) or ""
SRC = source_block(S11A)
brief_mutants = [("drop-line", S11A.replace(LINE, ""), TPL),
                 ("drop-prefix", S11A.replace(LINE, LINE.replace("READ-ONLY: ", "Note: ", 1)), TPL),
                 ("drop-source-block", S11A.replace(SRC, ""), TPL),
                 ("template-drops-line", S11A, "\n".join(l for l in TPL.splitlines() if not l.startswith("READ-ONLY:")))]
brief_mutants += [("drop-verb:" + v, S11A.replace(LINE, LINE.replace(v, "x")), TPL) for v in VERBS]
brief_mutants += [("drop-source:" + s[:24], S11A.replace(SRC, SRC.replace(s, "x")), TPL) for s in SOURCE]
for name, text, tpl in brief_mutants:
    if brief(text, tpl):
        ok("BRIEF mutant %s is killed" % name)
    else:
        miss("BRIEF mutant %s survives" % name)

# --- SITES --------------------------------------------------------------------
def site_files():
    out = {}
    for g in SITE_GLOBS:
        for p in sorted(glob.glob(g)):
            if os.path.normpath(p) == os.path.normpath(HOME):
                continue
            t = read(p)
            if TIER.search(t):
                out[p] = t
    return out

def sites(files):
    if not files:
        return ["no dispatch-tier file matched %s" % ", ".join(SITE_GLOBS)]
    probs = []
    for p, t in sorted(files.items()):
        for need in ("§11a", "§11b", "READ-ONLY line"):
            if need not in t:
                probs.append("%s lacks %r" % (p, need))
    lfg = [p for p in files if p.endswith("commands/lfg.md")]
    if not lfg:
        probs.append("commands/lfg.md is not among the dispatch sites")
    elif 'isolation: "worktree"' not in files[lfg[0]]:
        probs.append("lfg.md does not name the parallel writer's isolation: \"worktree\"")
    return probs

FILES = site_files()
probs = sites(FILES)
if probs:
    for p in probs: miss("SITES: " + p)
else:
    ok("SITES: %d dispatch sites cite §11a and §11b and place the READ-ONLY line (%s)"
       % (len(FILES), ", ".join(os.path.basename(os.path.dirname(p)) + "/" + os.path.basename(p) for p in FILES)))
for p in sorted(FILES):
    for need in ("§11a", "§11b", "READ-ONLY line"):
        # Built at runtime: a literal broken citation in this file would be a
        # real finding for check-model-pins.sh, which scans scripts/.
        mutated = dict(FILES, **{p: FILES[p].replace(need, need[:-1] + "x")})
        if sites(mutated):
            ok("SITES mutant drop:%s:%s is killed" % (os.path.basename(p), need))
        else:
            miss("SITES mutant drop:%s:%s survives" % (os.path.basename(p), need))
lfgp = [p for p in FILES if p.endswith("commands/lfg.md")]
if lfgp and sites(dict(FILES, **{lfgp[0]: FILES[lfgp[0]].replace('isolation: "worktree"', "isolation")})):
    ok("SITES mutant lfg-drops-isolation is killed")
else:
    miss("SITES mutant lfg-drops-isolation survives")
if sites({}):
    ok("SITES mutant empty-glob is killed")
else:
    miss("SITES mutant empty-glob survives")

# --- blocks -------------------------------------------------------------------
blocks = re.findall(r"^```bash\n(.*?)^```$", S11B, re.M | re.S)
if len(blocks) != 2:
    miss("11b must hold exactly two bash blocks (snapshot, cleanup); found %d" % len(blocks))
    finish()
SNAP, CLEAN = blocks
ok("11b holds the snapshot and cleanup blocks")

# --- TOOLS --------------------------------------------------------------------
# Quoted strings are messages ("KEPT ...: not its own git toplevel"), not
# commands; strip them before reading the verbs.
_code = re.sub(r"'[^'\n]*'|\"[^\"\n]*\"", "''", SNAP + CLEAN)
BVERBS = sorted(set(re.findall(r"\bgit ([a-z][a-z-]*)", _code)))

def frontmatter(t):
    m = re.match(r"---\n(.*?)\n---\n", t, re.S)
    return m.group(1) if m else ""

def tools(files):
    probs = []
    if not BVERBS:
        probs.append("no git verb found in the 11b blocks")
    for p, t in sorted(files.items()):
        m = re.search(r"^allowed-tools:(.*)$", frontmatter(t), re.M)
        if not m:
            continue
        for v in BVERBS:
            if "Bash(git %s:*)" % v not in m.group(1):
                probs.append("%s declares allowed-tools without Bash(git %s:*)" % (p, v))
    return probs

probs = tools(FILES)
declaring = [p for p in FILES if re.search(r"^allowed-tools:", frontmatter(FILES[p]), re.M)]
if probs:
    for p in probs: miss("TOOLS: " + p)
else:
    ok("TOOLS: %d declaring sites grant %s" % (len(declaring), ", ".join(BVERBS)))
for p in declaring:
    narrowed = re.sub(r"^allowed-tools:.*$", "allowed-tools: Bash(git diff:*)", FILES[p], count=1, flags=re.M)
    if tools(dict(FILES, **{p: narrowed})):
        ok("TOOLS mutant narrow:%s is killed" % os.path.basename(p))
    else:
        miss("TOOLS mutant narrow:%s survives" % os.path.basename(p))

# --- CLEANUP ------------------------------------------------------------------
def cleanup_leg():
    global TMP
    GIT = shutil.which("git")
    ENV = {k: v for k, v in os.environ.items()
           if not k.startswith("GIT_") and k not in ("CLAUDE_CODE_SESSION_ID", "CLAUDE_CONFIG_DIR")}
    ENV.update(GIT_CONFIG_GLOBAL="/dev/null", GIT_CONFIG_NOSYSTEM="1",
               GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t",
               GIT_COMMITTER_EMAIL="t@t", LC_ALL="C")
    TMP = os.path.realpath(tempfile.mkdtemp(prefix="dispatch-iso-"))
    ENV["GIT_CEILING_DIRECTORIES"] = TMP
    stub_dir = os.path.join(TMP, "stub")
    os.makedirs(stub_dir)
    with open(os.path.join(stub_dir, "git"), "w") as f:
        f.write("""#!/bin/bash
case "$STUB" in
  list-fail) [ "$1" = worktree ] && [ "$2" = list ] && exit 128 ;;
  status-fail) [ "$1" = status ] && exit 128 ;;
  branchd-fail) [ "$1" = branch ] && [ "$2" = -D ] && exit 1 ;;
  remove-fail) [ "$1" = worktree ] && [ "$2" = remove ] && [ "$3" != --force ] && exit 1 ;;
esac
exec "$REAL_GIT" "$@"
""")
    os.chmod(os.path.join(stub_dir, "git"), 0o755)

    def g(cwd, *args):
        subprocess.run([GIT, *args], cwd=cwd, env=ENV, check=True, timeout=60,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    def out(cwd, *args):
        return subprocess.run([GIT, *args], cwd=cwd, env=ENV, check=True, timeout=60,
                              capture_output=True, text=True).stdout.strip()

    def run_block(block, cwd, stub="", sid=None, cfg=None, **subs):
        script = os.path.join(TMP, "block.sh")
        for k, v in subs.items():
            block = block.replace("<%s>" % k, v)
        with open(script, "w") as f:
            f.write(block)
        env = dict(ENV, REAL_GIT=GIT, STUB=stub)
        if sid is not None:
            env["CLAUDE_CODE_SESSION_ID"] = sid
        if cfg is not None:
            env["CLAUDE_CONFIG_DIR"] = cfg
        if stub:
            env["PATH"] = stub_dir + os.pathsep + env["PATH"]
        try:
            r = subprocess.run(["bash", "-e", script], cwd=cwd, env=env,
                               capture_output=True, text=True, timeout=60)
        except subprocess.TimeoutExpired:
            return ["TIMEOUT"]
        if r.returncode != 0:
            return ["EXIT %d" % r.returncode]
        return r.stdout.splitlines()

    def wtp(m, name):
        return os.path.join(m, ".claude", "worktrees", name)

    def agent(m, name, base="origin/main"):
        w = wtp(m, name)
        g(m, "worktree", "add", "-q", "-b", "worktree-" + name, w, base)
        return w

    def review_detach(w):
        # What a review agent does: leave its worktree-agent-* branch for the
        # PR head, which is on origin.
        g(w, "checkout", "-q", "--detach", "origin/pr")

    def planted_agent(m, name="agent-a1"):
        w = agent(m, name); review_detach(w); return w

    # setup(m, ctx) builds state, calling ctx.before() where the run takes its
    # snapshot. It returns (cwd, ids, expected lines, {path: exists?},
    # {branch: exists?}). {name} in an expected line is wtp(m, name).
    class Case:
        def __init__(self, name, setup, mode="remove", run="review", snap=True, stub="", clean_mode=None, sid=None):
            self.name, self.setup, self.mode, self.run, self.snap, self.stub = name, setup, mode, run, snap, stub
            # sid: CLAUDE_CODE_SESSION_ID for the cleanup (None = unset).
            self.sid = sid
            # clean_mode: a different <mode> for the cleanup only, so a fixture
            # can pair a valid snapshot with a cleanup whose run/mode block is bad.
            self.clean_mode = mode if clean_mode is None else clean_mode

    REMOVED = "REMOVED {agent-a1}; deleted branch worktree-agent-a1"
    SID = "0b1c2d3e-4f50-6172-8394-a5b6c7d8e9f0"
    def planted(m, c):
        c.before(); w = planted_agent(m)
        return m, "a1", [REMOVED], {w: False}, {"worktree-agent-a1": False}
    def from_linked(m, c):
        s = wtp(m, "roles"); g(m, "worktree", "add", "-q", "-b", "fix/roles/x", s, "origin/main")
        c.before(s); w = planted_agent(m)
        return s, "a1", [REMOVED], {w: False}, {"worktree-agent-a1": False}
    def report(m, c):
        c.before(); w = planted_agent(m)
        return m, "a1", ["WOULD-REMOVE {agent-a1} (branch worktree-agent-a1)"], {w: True}, {"worktree-agent-a1": True}
    def report_beside_worker(m, c):
        c.before()                       # the worker's remove-mode snapshot
        if run_block(c.snap_block, m, run="review", mode="report") != \
                ["SNAPSHOT %s/.git/cepa-dispatch-before-review-report" % m]:
            raise RuntimeError("report-mode snapshot printed an unexpected line")
        if run_block(c.clean_block, m, run="review", mode="report", ids="") != []:
            raise RuntimeError("an empty report-mode cleanup printed output")
        w = planted_agent(m)
        return m, "a1", [REMOVED], {w: False}, {"worktree-agent-a1": False}
    def injection(m, c):
        c.before(); w = planted_agent(m)
        return m, "a1'; touch %s/PWNED; : '" % m, ["KEPT agent id a1…: not [a-z0-9]+",
                        "UNCLAIMED {agent-a1}: new since this run's snapshot, not one of its own dispatches — left alone"], \
               {w: True, os.path.join(m, "PWNED"): False}, {"worktree-agent-a1": True}
    def not_agent(m, c):
        c.before(); w = agent(m, "feature1"); review_detach(w)
        return m, "x/../feature1", ["KEPT agent id x…: not [a-z0-9]+"], {w: True}, {"worktree-feature1": True}
    def glob_id(m, c):
        c.before(); w = planted_agent(m)
        return m, "*", ["KEPT agent id …: not [a-z0-9]+",
                        "UNCLAIMED {agent-a1}: new since this run's snapshot, not one of its own dispatches — left alone"], \
               {w: True}, {"worktree-agent-a1": True}
    def unregistered(m, c):
        c.before(); w = wtp(m, "agent-zz"); os.makedirs(w)
        return m, "zz", ["KEPT {agent-zz}: not a worktree of this repo"], {w: True}, {}
    def pre_existing(m, c):
        w = planted_agent(m, "agent-old"); c.before()
        return m, "old", ["KEPT {agent-old}: existed before this run's dispatch"], {w: True}, {"worktree-agent-old": True}
    def pre_existing_unnamed(m, c):
        w = planted_agent(m, "agent-old"); c.before()
        return m, "", [], {w: True}, {"worktree-agent-old": True}
    def missing_dotgit(m, c):
        c.before(); w = planted_agent(m); os.remove(os.path.join(w, ".git"))
        return m, "a1", ["KEPT {agent-a1}: not its own git toplevel"], {w: True}, {"worktree-agent-a1": True}
    def untracked(m, c):
        c.before(); w = planted_agent(m); open(os.path.join(w, "u.txt"), "w").write("x\n")
        return m, "a1", ["KEPT {agent-a1}: has status lines (?? u.txt)"], {w: True}, {"worktree-agent-a1": True}
    def untracked_config_no(m, c):
        c.before(); w = planted_agent(m); g(m, "config", "status.showUntrackedFiles", "no")
        os.makedirs(os.path.join(w, "d")); open(os.path.join(w, "d", "u.txt"), "w").write("x\n")
        return m, "a1", ["KEPT {agent-a1}: has status lines (?? d/u.txt)"], {w: True}, {"worktree-agent-a1": True}
    def ignored_only(m, c):
        c.before(); w = planted_agent(m); open(os.path.join(w, "x.log"), "w").write("x\n")
        return m, "a1", ["KEPT {agent-a1}: has status lines (!! x.log)"], {w: True}, {"worktree-agent-a1": True}
    def tracked_edit(m, c):
        c.before(); w = planted_agent(m); open(os.path.join(w, "f.txt"), "a").write("y\n")
        return m, "a1", ["KEPT {agent-a1}: has status lines ( M f.txt)"], {w: True}, {"worktree-agent-a1": True}
    def status_fails(m, c):
        c.before(); w = planted_agent(m)
        return m, "a1", ["KEPT {agent-a1}: has status lines (git status failed)"], {w: True}, {"worktree-agent-a1": True}
    def list_fails(m, c):
        c.before(); w = planted_agent(m)
        return m, "a1", ["KEPT agent-a1: git worktree list failed"], {w: True}, {"worktree-agent-a1": True}
    def local_head(m, c):
        c.before(); w = planted_agent(m)
        g(w, "commit", "-q", "--allow-empty", "-m", "local")
        g(m, "branch", "keep-local", out(w, "rev-parse", "HEAD"))
        return m, "a1", ["KEPT {agent-a1}: HEAD <sha> is on no origin ref"], {w: True}, {"worktree-agent-a1": True}
    def reflog_lost(m, c):
        c.before(); w = planted_agent(m)
        g(w, "commit", "-q", "--allow-empty", "-m", "detached-work")
        g(w, "checkout", "-q", "--detach", "origin/pr")
        return m, "a1", ["KEPT {agent-a1}: HEAD reflog holds a commit no origin ref has"], {w: True}, {"worktree-agent-a1": True}
    def no_snapshot(m, c):
        w = planted_agent(m)
        return m, "a1", ["KEPT {agent-a1}: no pre-dispatch snapshot"], {w: True}, {"worktree-agent-a1": True}
    def consumed(m, c):
        c.before()
        if run_block(c.clean_block, m, run="review", mode="remove", ids="") != []:
            raise RuntimeError("an empty first cleanup printed output")
        w = planted_agent(m)
        return m, "a1", ["KEPT {agent-a1}: no pre-dispatch snapshot"], {w: True}, {"worktree-agent-a1": True}
    def bad_run(m, c):
        c.before(); w = planted_agent(m)
        return m, "a1", ["KEPT {agent-a1}: no pre-dispatch snapshot"], {w: True}, {"worktree-agent-a1": True}
    STRAY = "CLEANUP-FAILED: a line in the run/mode block is not a field; every candidate is kept"
    def stray_line(m, c):
        # A non-field line in the run/mode heredoc (L59): the cleanup must keep
        # every candidate, even when a valid snapshot exists.
        c.before(); w = planted_agent(m)
        return m, "a1", [STRAY, "KEPT {agent-a1}: no pre-dispatch snapshot"], {w: True}, {"worktree-agent-a1": True}
    def quoted_run(m, c):
        # A quote in <run> stays data (L59): no PWNED file, snapshot refused.
        c.before(); w = planted_agent(m)
        return m, "a1", ["KEPT {agent-a1}: no pre-dispatch snapshot"], \
               {w: True, os.path.join(m, "PWNED"): False}, {"worktree-agent-a1": True}
    def locked(m, c):
        c.before(); w = planted_agent(m); g(m, "worktree", "lock", w, "--reason", "claude agent agent-a1 (pid 1)")
        return m, "a1", ["KEPT {agent-a1}: locked (an agent still runs, or its session died)"], {w: True}, {"worktree-agent-a1": True}
    def locked_bare(m, c):
        c.before(); w = planted_agent(m); g(m, "worktree", "lock", w)
        return m, "a1", ["KEPT {agent-a1}: locked (an agent still runs, or its session died)"], {w: True}, {"worktree-agent-a1": True}
    def remove_refused(m, c):
        c.before(); w = planted_agent(m)
        return m, "a1", ["KEPT {agent-a1}: git worktree remove refused"], {w: True}, {"worktree-agent-a1": True}
    # L123: the session's own agents, read from Claude Code's subagent meta
    # files, need no <ids> and no snapshot. SID is the fixtures' session id.
    def meta(c, aid, session=None, project="-p", finished=True):
        d = os.path.join(c.cfg, "projects", project, session or SID, "subagents")
        os.makedirs(d, exist_ok=True)
        open(os.path.join(d, "agent-%s.meta.json" % aid), "w").write('{"spawnedWithWorktree":true%s}\n' % (',"finished":true' if finished else ""))
    def own(m, c):
        c.before(); w = planted_agent(m); meta(c, "a1")
        return m, "", [REMOVED], {w: False}, {"worktree-agent-a1": False}
    def own_no_snapshot(m, c):
        w = planted_agent(m); meta(c, "a1")
        return m, "", [REMOVED], {w: False}, {"worktree-agent-a1": False}
    def own_pre_existing(m, c):
        w = planted_agent(m); meta(c, "a1"); c.before()
        return m, "", [REMOVED], {w: False}, {"worktree-agent-a1": False}
    def own_locked(m, c):
        c.before(); w = planted_agent(m); meta(c, "a1"); g(m, "worktree", "lock", w)
        return m, "", ["KEPT {agent-a1}: locked (an agent still runs, or its session died)"], {w: True}, {"worktree-agent-a1": True}
    def own_gone(m, c):
        w = planted_agent(m); meta(c, "a1"); c.before(); g(m, "worktree", "remove", w)
        return m, "", ["DELETED branch worktree-agent-a1: worktree {agent-a1} is gone"], {w: False}, {"worktree-agent-a1": False}
    def own_noise(m, c):
        # A meta file for an agent that never ran isolated prints nothing.
        c.before(); meta(c, "b9")
        return m, "", [], {}, {}
    def own_dup_kept(m, c):
        # An id in both <ids> and the meta files is handled once.
        c.before(); w = planted_agent(m); meta(c, "a1"); open(os.path.join(w, "u.txt"), "w").write("x\n")
        return m, "a1", ["KEPT {agent-a1}: has status lines (?? u.txt)"], {w: True}, {"worktree-agent-a1": True}
    def own_unfinished(m, c):
        # The meta file exists from the agent's start; without "finished"
        # the agent may still run, so its id is not the session's to clean.
        c.before(); w = planted_agent(m); meta(c, "a1", finished=False)
        return m, "", ["UNCLAIMED {agent-a1}: new since this run's snapshot, not one of its own dispatches — left alone"], \
               {w: True}, {"worktree-agent-a1": True}
    def other_session(m, c):
        c.before(); w = planted_agent(m); meta(c, "a1", session="other-session")
        return m, "", ["NOTE: no subagents record for session %s; only the orchestrator's ids are cleaned" % SID,
                       "UNCLAIMED {agent-a1}: new since this run's snapshot, not one of its own dispatches — left alone"], \
               {w: True}, {"worktree-agent-a1": True}
    def own_unset(m, c):
        # The meta file is there but CLAUDE_CODE_SESSION_ID is not: <ids> only.
        c.before(); w = planted_agent(m); meta(c, "a1")
        return m, "", ["UNCLAIMED {agent-a1}: new since this run's snapshot, not one of its own dispatches — left alone"], \
               {w: True}, {"worktree-agent-a1": True}
    def bad_sid(m, c):
        # CLAUDE_CODE_SESSION_ID="../x" would reach projects/x/subagents.
        c.before(); w = planted_agent(m)
        os.makedirs(os.path.join(c.cfg, "projects", "x", "subagents"), exist_ok=True)
        open(os.path.join(c.cfg, "projects", "x", "subagents", "agent-a1.meta.json"), "w").write('{"finished":true}\n')
        return m, "", ["UNCLAIMED {agent-a1}: new since this run's snapshot, not one of its own dispatches — left alone"], \
               {w: True}, {"worktree-agent-a1": True}
    def no_branch(m, c):
        c.before(); w = planted_agent(m); g(m, "branch", "-D", "worktree-agent-a1")
        return m, "a1", ["REMOVED {agent-a1}; no branch worktree-agent-a1"], {w: False}, {}
    def branch_unique(m, c):
        # The branch gains a commit origin lacks, made outside the worktree,
        # so the worktree's own HEAD reflog stays on origin.
        c.before(); w = planted_agent(m)
        extra = out(m, "commit-tree", "origin/main^{tree}", "-p", "origin/main", "-m", "on-branch")
        g(m, "update-ref", "refs/heads/worktree-agent-a1", extra)
        return m, "a1", ["REMOVED {agent-a1}; kept branch worktree-agent-a1: tip <sha> is on no origin ref"], \
               {w: False}, {"worktree-agent-a1": True}
    def branch_held(m, c):
        c.before(); w = planted_agent(m); h = wtp(m, "holder")
        g(m, "worktree", "add", "-q", h, "worktree-agent-a1")
        return m, "a1", ["REMOVED {agent-a1}; kept branch worktree-agent-a1: a worktree holds it"], \
               {w: False, h: True}, {"worktree-agent-a1": True}
    # The harness removed the worktree of an agent that only moved HEAD and
    # kept its branch (measured 2026-11-27, autonomy section 11, L96).
    def harness_removed(m, c):
        c.before(); w = planted_agent(m); g(m, "worktree", "remove", w)
        return m, "a1", ["DELETED branch worktree-agent-a1: worktree {agent-a1} is gone"], \
               {w: False}, {"worktree-agent-a1": False}
    def harness_removed_report(m, c):
        c.before(); w = planted_agent(m); g(m, "worktree", "remove", w)
        return m, "a1", ["WOULD-DELETE branch worktree-agent-a1: worktree {agent-a1} is gone"], \
               {w: False}, {"worktree-agent-a1": True}
    def harness_removed_both(m, c):
        c.before(); w = planted_agent(m); g(m, "worktree", "remove", w); g(m, "branch", "-D", "worktree-agent-a1")
        return m, "a1", ["GONE {agent-a1}: no worktree and no branch worktree-agent-a1"], {w: False}, {}
    def harness_removed_unique(m, c):
        c.before(); w = planted_agent(m); g(m, "worktree", "remove", w)
        extra = out(m, "commit-tree", "origin/main^{tree}", "-p", "origin/main", "-m", "on-branch")
        g(m, "update-ref", "refs/heads/worktree-agent-a1", extra)
        return m, "a1", ["KEPT branch worktree-agent-a1: worktree {agent-a1} is gone; tip <sha> is on no origin ref"], \
               {w: False}, {"worktree-agent-a1": True}
    def harness_removed_held(m, c):
        c.before(); w = planted_agent(m); g(m, "worktree", "remove", w); h = wtp(m, "holder")
        g(m, "worktree", "add", "-q", h, "worktree-agent-a1")
        return m, "a1", ["KEPT branch worktree-agent-a1: worktree {agent-a1} is gone, but a worktree holds the branch"], \
               {w: False, h: True}, {"worktree-agent-a1": True}
    def harness_removed_reflog_lost(m, c):
        # The agent committed, then reset its branch back to origin: the
        # commit is reachable only through the branch's own reflog.
        c.before(); w = planted_agent(m); g(w, "switch", "-q", "worktree-agent-a1")
        g(w, "commit", "-q", "--allow-empty", "-m", "agent-work"); g(w, "reset", "-q", "--hard", "origin/main")
        g(m, "worktree", "remove", w)
        return m, "a1", ["KEPT branch worktree-agent-a1: worktree {agent-a1} is gone; branch reflog holds a commit no origin ref has"], \
               {w: False}, {"worktree-agent-a1": True}
    def harness_removed_symlink(m, c):
        c.before(); w = planted_agent(m); g(m, "worktree", "remove", w); os.symlink("/nonexistent-cepa-target", w)
        return m, "a1", ["KEPT {agent-a1}: not a worktree of this repo"], {}, {"worktree-agent-a1": True}
    def harness_removed_delete_fails(m, c):
        c.before(); w = planted_agent(m); g(m, "worktree", "remove", w)
        return m, "a1", ["KEPT branch worktree-agent-a1: worktree {agent-a1} is gone; git branch -D failed"], \
               {w: False}, {"worktree-agent-a1": True}
    def harness_removed_pre_existing(m, c):
        w = planted_agent(m); c.before(); g(m, "worktree", "remove", w)
        return m, "a1", ["KEPT {agent-a1}: gone now, but existed before this run's dispatch"], \
               {w: False}, {"worktree-agent-a1": True}
    def harness_removed_no_snapshot(m, c):
        w = planted_agent(m); g(m, "worktree", "remove", w)
        return m, "a1", ["KEPT {agent-a1}: no pre-dispatch snapshot"], {w: False}, {"worktree-agent-a1": True}
    # Ancestor-only tips (L112): origin/main moves past the commit, so the
    # commit is contained in an origin ref but no origin ref points at it. A
    # tip test that checks equality (`--points-at`) instead of reachability
    # (`--contains`) keeps these, and only these, fixtures.
    def advance_main(m):
        new = out(m, "commit-tree", "origin/main^{tree}", "-p", "origin/main", "-m", "main-moved")
        g(m, "update-ref", "refs/remotes/origin/main", new)
        return new
    def ancestor_head(m, c):
        # HEAD is ancestor-only; the branch tip equals the new origin/main.
        c.before(); w = agent(m, "agent-a1"); g(w, "checkout", "-q", "--detach", "origin/main")
        g(m, "update-ref", "refs/heads/worktree-agent-a1", advance_main(m))
        return m, "a1", [REMOVED], {w: False}, {"worktree-agent-a1": False}
    def ancestor_tip(m, c):
        # HEAD equals origin/pr; the branch tip is ancestor-only.
        c.before(); w = planted_agent(m); advance_main(m)
        return m, "a1", [REMOVED], {w: False}, {"worktree-agent-a1": False}
    def harness_removed_ancestor_tip(m, c):
        c.before(); w = planted_agent(m); g(m, "worktree", "remove", w); advance_main(m)
        return m, "a1", ["DELETED branch worktree-agent-a1: worktree {agent-a1} is gone"], \
               {w: False}, {"worktree-agent-a1": False}
    def unclaimed(m, c):
        c.before(); w = planted_agent(m); o = planted_agent(m, "agent-b2")
        return m, "a1", [REMOVED, "UNCLAIMED {agent-b2}: new since this run's snapshot, not one of its own dispatches — left alone"], \
               {w: False, o: True}, {"worktree-agent-b2": True}

    cases = [Case("planted", planted), Case("from-linked-worktree", from_linked),
             Case("report-mode", report, mode="report"), Case("unknown-mode", report, mode="delete"),
             Case("report-beside-worker", report_beside_worker),
             Case("injection", injection), Case("not-agent", not_agent), Case("glob-id", glob_id),
             Case("unregistered", unregistered), Case("pre-existing", pre_existing),
             Case("pre-existing-unnamed", pre_existing_unnamed), Case("missing-dotgit", missing_dotgit),
             Case("untracked", untracked), Case("untracked-config-no", untracked_config_no),
             Case("ignored-only", ignored_only), Case("tracked-edit", tracked_edit),
             Case("status-fails", status_fails, stub="status-fail"),
             Case("list-fails", list_fails, stub="list-fail"),
             Case("local-only-head", local_head), Case("reflog-lost", reflog_lost),
             Case("no-snapshot", no_snapshot, snap=False), Case("snapshot-consumed", consumed),
             Case("bad-run-name", bad_run, run="Review!"), Case("locked", locked),
             Case("locked-no-reason", locked_bare),
             Case("remove-refused", remove_refused, stub="remove-fail"),
             Case("own", own, sid=SID), Case("own-no-snapshot", own_no_snapshot, snap=False, sid=SID),
             Case("own-pre-existing", own_pre_existing, sid=SID), Case("own-locked", own_locked, sid=SID),
             Case("own-gone", own_gone, sid=SID), Case("own-noise", own_noise, sid=SID),
             Case("own-dup-kept", own_dup_kept, sid=SID), Case("other-session", other_session, sid=SID),
             Case("own-unfinished", own_unfinished, sid=SID),
             Case("bad-sid", bad_sid, sid="../x"), Case("own-unset-sid", own_unset),
             Case("snapshot-stray-line", stray_line, mode="remove\nextra"),
             Case("cleanup-stray-line", stray_line, clean_mode="remove\nextra"),
             Case("quoted-run", quoted_run, run="x'; touch PWNED; : '"),
             Case("no-branch", no_branch), Case("branch-unique-commit", branch_unique),
             Case("branch-held", branch_held), Case("unclaimed", unclaimed),
             Case("ancestor-only-head", ancestor_head), Case("ancestor-only-tip", ancestor_tip),
             Case("harness-removed-ancestor-tip", harness_removed_ancestor_tip),
             Case("harness-removed", harness_removed),
             Case("harness-removed-report", harness_removed_report, mode="report"),
             Case("harness-removed-both", harness_removed_both),
             Case("harness-removed-unique-tip", harness_removed_unique),
             Case("harness-removed-held", harness_removed_held),
             Case("harness-removed-no-snapshot", harness_removed_no_snapshot, snap=False),
             Case("harness-removed-unique-tip-report", harness_removed_unique, mode="report"),
             Case("harness-removed-reflog-lost", harness_removed_reflog_lost),
             Case("harness-removed-symlink", harness_removed_symlink),
             Case("harness-removed-pre-existing", harness_removed_pre_existing),
             Case("harness-removed-delete-fails", harness_removed_delete_fails, stub="branchd-fail")]

    class Ctx:
        pass

    def build(case, snap_block, clean_block, dirname):
        m = os.path.join(TMP, dirname)
        os.makedirs(m)
        g(m, "init", "-q", "-b", "main")
        open(os.path.join(m, ".gitignore"), "w").write("*.log\n.claude/\n")
        open(os.path.join(m, "f.txt"), "w").write("a\n")
        g(m, "add", "-A"); g(m, "commit", "-q", "-m", "c1")
        g(m, "update-ref", "refs/remotes/origin/main", "HEAD")
        pr = out(m, "commit-tree", "HEAD^{tree}", "-p", "HEAD", "-m", "pr-head")
        g(m, "update-ref", "refs/remotes/origin/pr", pr)
        ctx = Ctx(); ctx.snap_block, ctx.clean_block, ctx.snap_out = snap_block, clean_block, None
        ctx.cfg = os.path.join(TMP, dirname + "-cfg")
        def before(cwd=m):
            if case.snap:
                ctx.snap_out = (run_block(snap_block, cwd, run=case.run, mode=case.mode),
                                out(cwd, "rev-parse", "--path-format=absolute", "--git-dir"))
        ctx.before = before
        return m, ctx, ctx.cfg, case.setup(m, ctx)

    def expand(lines, m):
        return [re.sub(r"\{([a-z0-9-]+)\}", lambda mm: wtp(m, mm.group(1)), l) for l in lines]

    def outcome(snap_block, clean_block, tag):
        """[(case, problem)] for every case the blocks get wrong."""
        bad = []
        for case in cases:
            try:
                m, ctx, cfg, (cwd, ids, want, exists, branches) = build(case, snap_block, clean_block,
                                                                   "%s-%s" % (tag, case.name))
            except RuntimeError as e:
                # A setup step that runs the blocks under test saw them misbehave.
                bad.append((case.name, "setup: %s" % e))
                continue
            if ctx.snap_out is not None:
                got_snap, gd = ctx.snap_out
                mode = case.mode if case.mode in ("remove", "report") else "report"
                if "\n" in case.run + case.mode:
                    want_snap = ["SNAPSHOT-FAILED: a line in the run/mode block is not a field"]
                elif re.match(r"^[a-z-]+$", case.run):
                    want_snap = ["SNAPSHOT %s/cepa-dispatch-before-%s-%s" % (gd, case.run, mode)]
                else:
                    want_snap = ["SNAPSHOT-FAILED: run name is not [a-z-]+"]
                if got_snap != want_snap:
                    bad.append((case.name, "snapshot printed %r, want %r" % (got_snap, want_snap)))
                    continue
            want = expand(want, m)
            got = [re.sub(r"\b[0-9a-f]{40}\b", "<sha>", l)
                   for l in run_block(clean_block, cwd, stub=case.stub, sid=case.sid, cfg=cfg,
                                      run=case.run, mode=case.clean_mode, ids=ids)]
            if got != want:
                bad.append((case.name, "want %r, got %r" % (want, got)))
                continue
            for p, e in exists.items():
                if os.path.exists(p) != e:
                    bad.append((case.name, "%s %s" % (p, "is gone" if e else "exists")))
            for b, e in branches.items():
                has = subprocess.run([GIT, "rev-parse", "--verify", "-q", "refs/heads/" + b], cwd=m,
                                     env=ENV, capture_output=True, timeout=60).returncode == 0
                if has != e:
                    bad.append((case.name, "branch %s %s" % (b, "is gone" if e else "still exists")))
        return bad

    bad = outcome(SNAP, CLEAN, "shipped")
    if bad:
        for b in bad: miss("CLEANUP shipped blocks misclassify %s: %s" % b)
    else:
        ok("CLEANUP: the shipped blocks classify all %d fixtures, output and disk state" % len(cases))

    HEREDOC = "ids=\nIFS= read -r -d '' ids <<'CEPA_IDS' || true\n<ids>\nCEPA_IDS\n"
    PARSE = ("run=\nmode=\nbad=\nwhile read -r line; do\n  case $line in\n"
             "    'run: '*) run=${line#run: } ;;\n    'mode: '*) mode=${line#mode: } ;;\n"
             "    *) bad=y ;;\n  esac\ndone <<'CEPA_RUN'\nrun: <run>\nmode: <mode>\nCEPA_RUN\n")
    # (name, block, old, new[, only]). block "clean" mutates the cleanup; "both"
    # makes the same substitution in the snapshot and the cleanup. `only`, where
    # given, is the exact set of fixtures that must kill the mutant: it pins a
    # fixture's scope, which "killed by something" does not (a widened check
    # stays red by over-reporting).
    mutants = [
        ("clean", "no-snapshot-guard", 'if [ -z "$snap" ] && [ -z "$mine" ]; then echo "KEPT $wt: no pre-dispatch snapshot"; continue; fi', ":"),
        ("clean", "own-needs-snapshot", 'if [ -z "$snap" ] && [ -z "$mine" ]; then', 'if [ -z "$snap" ]; then', {"own-no-snapshot"}),
        ("clean", "own-needs-prior-check", '  [ -n "$mine" ] || case "$nl$snap$nl" in *"${nl}worktree $wt$nl"*)', '  case "$nl$snap$nl" in *"${nl}worktree $wt$nl"*)', {"own-pre-existing"}),
        ("clean", "own-gone-needs-prior-check", '    [ -n "$mine" ] || case "$nl$snap$nl" in *"$nl""worktree $wt$nl"*)', '    case "$nl$snap$nl" in *"$nl""worktree $wt$nl"*)', {"own-gone"}),
        ("clean", "no-lock-guard", 'echo "KEPT $wt: locked (an agent still runs, or its session died)"; continue', 'true', {"locked", "locked-no-reason", "own-locked"}),
        ("clean", "lock-needs-reason", '*"${nl}locked$nl"*|', '', {"locked-no-reason", "own-locked"}),
        ("clean", "no-session-ids", '*) own="$own$f " ;;', '*) ;;', {"own", "own-no-snapshot", "own-pre-existing", "own-gone", "own-locked"}),
        ("clean", "no-sid-validation", "case \"$sid\" in ''|*[!A-Za-z0-9-]*) sid= ;; esac", ":", {"bad-sid"}),
        ("clean", "no-noise-skip", '! git rev-parse --verify -q "refs/heads/worktree-agent-$id" >/dev/null 2>&1; then continue; fi', 'false; then continue; fi', {"own-noise"}),
        ("clean", "own-ignores-finished", "    grep -q '\"finished\":true' \"$f\" 2>/dev/null || continue\n", "", {"own-unfinished"}),
        ("clean", "no-lookup-note", 'echo "NOTE: no subagents record', 'true "NOTE: no subagents record', {"other-session"}),
        ("clean", "no-dedupe", '  case "$nl$ids$nl" in *"$nl$f$nl"*) ;; *) ids="$ids$nl$f" ;; esac', '  ids="$ids$nl$f"', {"own-dup-kept"}),
        ("clean", "no-list-guard", 'if [ -z "$now" ]; then echo "KEPT agent-$id: git worktree list failed"; continue; fi', ":"),
        ("clean", "no-id-validation", 'case "$id" in *[!a-z0-9]*) echo "KEPT agent id ${id%%[!a-z0-9]*}…: not [a-z0-9]+"; continue ;; esac', ":"),
        ("clean", "quoted-substitution", HEREDOC, "ids='<ids>'\n"),
        ("clean", "no-registered", 'case "$nl$now$nl" in *"${nl}worktree $wt$nl"*) ;; *) echo "KEPT $wt: not a worktree of this repo"; continue ;; esac', ":"),
        ("clean", "no-prior", 'case "$nl$snap$nl" in *"${nl}worktree $wt$nl"*) echo "KEPT $wt: existed before this run\'s dispatch"; continue ;; esac', ":"),
        ("clean", "no-toplevel", 'if [ "$top" != "$wt" ]; then', "if false; then"),
        ("clean", "no-ignored", "git status --porcelain --ignored --untracked-files=all", "git status --porcelain --untracked-files=all"),
        ("clean", "no-untracked-all", "git status --porcelain --ignored --untracked-files=all", "git status --porcelain --ignored"),
        ("clean", "no-status", 'if [ -n "$st" ]; then', "if false; then"),
        ("clean", "status-fail-open", "|| st='git status failed'", "|| st="),
        ("clean", "no-origin", 'if [ -z "$on" ]; then', "if false; then"),
        ("clean", "origin-any-ref", "\"$head\" --format='%(refname)' refs/remotes/origin/", "\"$head\" --format='%(refname)' refs/"),
        ("clean", "no-reflog-check", 'if [ -n "$lost" ]; then', "if false; then"),
        ("clean", "report-removes", 'if [ "$mode" != remove ]; then', "if false; then"),
        ("clean", "unknown-mode-removes", "remove|report) ;; *) mode=report ;;", "remove|report) ;; *) mode=remove ;;"),
        ("clean", "force", 'git worktree remove "$wt"', 'git worktree remove --force --force "$wt"', {"remove-refused"}),
        ("clean", "no-branch-check", 'if [ -z "$tip" ]; then echo "REMOVED $wt; no branch $br"; continue; fi', ":"),
        ("clean", "no-held-check", 'case "$nl$held$nl" in *"${nl}branch refs/heads/$br$nl"*) echo "REMOVED $wt; kept branch $br: a worktree holds it"; continue ;; esac', ":"),
        ("clean", "no-tip-check", 'if [ -z "$bon" ]; then', "if false; then"),
        ("clean", "head-points-at", 'git for-each-ref --contains "$head"', 'git for-each-ref --points-at "$head"', {"ancestor-only-head"}),
        ("clean", "tip-points-at", 'git for-each-ref --contains "$tip"', 'git for-each-ref --points-at "$tip"', {"ancestor-only-tip"}),
        ("clean", "gone-ignores-disk", 'if [ -z "$reg" ] && [ ! -e "$wt" ] && [ ! -L "$wt" ]; then', 'if [ -z "$reg" ]; then'),
        ("clean", "no-gone-path", 'if [ -z "$reg" ] && [ ! -e "$wt" ] && [ ! -L "$wt" ]; then', "if false; then"),
        ("clean", "no-gone-prior", '*"$nl""worktree $wt$nl"*) echo "KEPT $wt: gone now', '*"cepa-never-matches"*) echo "KEPT $wt: gone now'),
        ("clean", "no-gone-branch-check", 'if [ -z "$gtip" ]; then echo "GONE $wt: no worktree and no branch $gbr"; continue; fi', ":"),
        ("clean", "no-gone-held-check", 'case "$nl$now$nl" in *"${nl}branch refs/heads/$gbr$nl"*) echo "KEPT branch $gbr: worktree $wt is gone, but a worktree holds the branch"; continue ;; esac', ":"),
        ("clean", "no-gone-tip-check", 'if [ -z "$gon" ]; then', "if false; then"),
        ("clean", "gone-points-at", 'git for-each-ref --contains "$gtip"', 'git for-each-ref --points-at "$gtip"', {"harness-removed-ancestor-tip"}),
        ("clean", "no-gone-symlink-check", ' && [ ! -L "$wt" ]; then', "; then"),
        ("clean", "no-gone-reflog-check", 'if [ -n "$glost" ]; then', "if false; then"),
        ("clean", "gone-delete-fail-reports-deleted", 'if git branch -D "$gbr" >/dev/null 2>&1; then', "if git branch -D \"$gbr\" >/dev/null 2>&1 || true; then"),
        ("clean", "gone-mode-before-tip", '    if [ -z "$gon" ]; then echo', '    case "$mode" in remove) ;; *) echo "WOULD-DELETE branch $gbr: worktree $wt is gone"; continue ;; esac\n    if [ -z "$gon" ]; then echo'),
        ("clean", "gone-report-deletes", 'case "$mode" in remove) ;; *) echo "WOULD-DELETE', 'case "$mode" in *) ;; remove) echo "WOULD-DELETE'),
        ("clean", "unclaimed-ignores-snapshot", '    case "$nl$snap$nl" in *"${nl}worktree $p$nl"*) continue ;; esac\n', ""),
        ("clean", "no-unclaimed-report", 'echo "UNCLAIMED $p', 'true "UNCLAIMED $p'),
        ("clean", "snapshot-not-consumed", 'if [ -n "$snapf" ] && [ -f "$snapf" ]; then : > "$snapf"; fi', ":"),
        ("both", "snapshot-not-keyed-by-mode", "cepa-dispatch-before-$run-$mode", "cepa-dispatch-before-$run"),
        ("both", "quoted-run-mode", PARSE, "run='<run>'\nmode='<mode>'\nbad=\n"),
        ("clean", "no-bad-guard", PARSE + '[ -z "$bad" ] || run=\n', PARSE),
        ("snap", "no-snapshot-bad-report", 'if [ -n "$bad" ]; then\n  echo "SNAPSHOT-FAILED: a line in the run/mode block is not a field"\nelif', "if false; then :\nelif"),
    ]
    def killer_problem(kset, only):
        """None when kset is exactly `only`, else a message. Kept apart so the
        guard can be tested below without a mutant whose real killers differ."""
        if kset != only:
            return "is killed by {%s}, want exactly {%s}" % (", ".join(sorted(kset)), ", ".join(sorted(only)))
        return None
    for label, kset, only, want in (("equal set", {"a"}, {"a"}, False),
                                    ("superset", {"a", "b"}, {"a"}, True),
                                    ("empty set (a survivor)", set(), {"a"}, True)):
        if (killer_problem(kset, only) is not None) == want:
            ok("CLEANUP exact-killer guard: %s is %s" % (label, "refused" if want else "accepted"))
        else:
            miss("CLEANUP exact-killer guard: %s is %s" % (label, "accepted" if want else "refused"))
    for i, (which, name, old, new, *only) in enumerate(mutants):
        counts = {"clean": [CLEAN.count(old)], "snap": [SNAP.count(old)]}.get(which, [SNAP.count(old), CLEAN.count(old)])
        if (which in ("clean", "snap") and counts != [1]) or 0 in counts:
            miss("CLEANUP mutant %s: anchor occurs %s times — re-read this script" % (name, counts))
            continue
        snap_m = SNAP.replace(old, new) if which in ("both", "snap") else SNAP
        clean_m = CLEAN if which == "snap" else CLEAN.replace(old, new)
        killers = outcome(snap_m, clean_m, "m%d" % i)
        kset = set(k[0] for k in killers)
        prob = killer_problem(kset, only[0]) if only else None
        if prob:
            miss("CLEANUP mutant %s %s" % (name, prob))
        elif killers:
            ok("CLEANUP mutant %s is killed by %s" % (name, ", ".join(sorted(kset))))
        else:
            miss("CLEANUP mutant %s survives every fixture" % name)

try:
    cleanup_leg()
except Exception as e:
    miss("CLEANUP leg could not run: %s: %s — a fixture that was not built is not a pass" % (type(e).__name__, e))

finish()
PY
