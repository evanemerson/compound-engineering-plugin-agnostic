#!/usr/bin/env bash
# Control for plugins/cepa/scripts/agent-worktrees.sh, the repo-wide net for
# agent-* worktrees and worktree-agent-* branches (cepa:autonomy §11b, L123).
#
# Legs:
#   FIXTURES — the shipped script runs under `bash` in a separate process
#              against fixture repos with planted agent worktrees: the
#              detached, clean shape Claude Code leaves when an agent checks
#              out a commit ahead of its base (measured 2026-12-13, §11), plus
#              one fixture per guard. Each asserts the exact output lines, the
#              summary line, and what is left on disk.
#   MUTANTS  — each is one substitution in the script and must turn a fixture
#              red; a mutant whose anchor is gone is a MISS. Where given, the
#              exact set of fixtures that must kill it is pinned.
#
# STATED LIMITS — a green run does not mean Claude Code still names or places
# agent worktrees this way, or that it locks a running agent's worktree (both
# measured on 2.1.346, not documented). Not reached by any fixture: `HEAD
# unreadable`, `tip unreadable`, `age unreadable`, `git branch -D failed`, and
# the second `git worktree list` failure. `git worktree remove refused` is reached by a
# stub git.
set -u
cd "$(dirname "$0")/.." || { echo "MISS cannot enter repo root"; exit 1; }

python3 -I - <<'PY'
import os, re, shutil, subprocess, sys, tempfile, time

SCRIPT = "plugins/cepa/scripts/agent-worktrees.sh"
passed = failed = 0

def ok(msg):
    global passed; passed += 1; print("PASS", msg)

def miss(msg):
    global failed; failed += 1; print("MISS", msg)

try:
    SHIPPED = open(SCRIPT, encoding="utf-8").read()
except OSError as e:
    print("MISS cannot read %s (%s)" % (SCRIPT, e)); print("-- 0/1 checks passed --"); sys.exit(1)

GIT = shutil.which("git")
ENV = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
ENV.update(GIT_CONFIG_GLOBAL="/dev/null", GIT_CONFIG_NOSYSTEM="1", GIT_AUTHOR_NAME="t",
           GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t", LC_ALL="C")
TMP = os.path.realpath(tempfile.mkdtemp(prefix="agent-wt-"))
ENV["GIT_CEILING_DIRECTORIES"] = TMP
OLD = time.time() - 3 * 3600
A1, B2 = "a" + "0" * 15 + "1", "a" + "0" * 15 + "2"   # the harness shape: a + 16 hex
ALIAS = {"a1": A1, "b2": B2}
STUB = os.path.join(TMP, "stub"); os.makedirs(STUB)
open(os.path.join(STUB, "git"), "w").write("""#!/bin/bash
case "$STUB" in
  remove-refuse) if [ "$1" = worktree ] && [ "$2" = remove ] && [ "$3" != --force ]; then echo "fatal: refused by stub" >&2; exit 1; fi ;;
  enum-fail) if [ "$1" = for-each-ref ] && [ "$2" = "--format=%(refname:short)" ]; then exit 128; fi ;;
esac
exec "$REAL_GIT" "$@"
""")
os.chmod(os.path.join(STUB, "git"), 0o755)

def g(cwd, *args):
    subprocess.run([GIT, *args], cwd=cwd, env=ENV, check=True, timeout=60,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

def out(cwd, *args):
    return subprocess.run([GIT, *args], cwd=cwd, env=ENV, check=True, timeout=60,
                          capture_output=True, text=True).stdout.strip()

def wtp(m, aid):
    return os.path.join(m, ".claude", "worktrees", "agent-" + aid)

def age(path):
    if os.path.exists(path):
        os.utime(path, (OLD, OLD))

def age_all(m):
    """Every HEAD log, HEAD file, index and branch reflog three hours old."""
    gd = os.path.join(m, ".git")
    for root, _, files in os.walk(gd):
        if "/objects" in root:
            continue
        for f in files:
            if f in ("HEAD", "index") or root.startswith(os.path.join(gd, "logs")):
                age(os.path.join(root, f))

def agent(m, aid, detach=True):
    w = wtp(m, aid)
    g(m, "worktree", "add", "-q", "-b", "worktree-agent-" + aid, w, "origin/main")
    if detach:
        g(w, "checkout", "-q", "--detach", "origin/pr")   # a reviewer reaching the PR head
    return w

# setup(m) -> (cwd, args, expected lines incl. summary, {path: exists?}, {branch: exists?})
def stale(m):
    w = agent(m, A1); age_all(m)
    return m, [], ["WOULD-REMOVE {a1}", "WOULD-DELETE branch worktree-agent-a1",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 0 (mode report, min-age 60m)"], \
           {w: True}, {"worktree-agent-" + A1: True}
def stale_remove(m):
    w = agent(m, A1); age_all(m)
    return m, ["--remove"], ["REMOVED {a1}", "DELETED branch worktree-agent-a1",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 1, deleted 1, kept 0 (mode remove, min-age 60m)"], \
           {w: False}, {"worktree-agent-" + A1: False}
def from_linked(m):
    s = os.path.join(m, ".claude", "worktrees", "lane"); g(m, "worktree", "add", "-q", "-b", "fix/lane/x", s, "origin/main")
    w = agent(m, A1); age_all(m)
    return s, ["--remove"], ["REMOVED {a1}", "DELETED branch worktree-agent-a1",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 1, deleted 1, kept 0 (mode remove, min-age 60m)"], \
           {w: False, s: True}, {"worktree-agent-" + A1: False, "fix/lane/x": True}
def attached(m):
    w = agent(m, A1, detach=False); age_all(m)
    return m, ["--remove"], ["REMOVED {a1}", "DELETED branch worktree-agent-a1",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 1, deleted 1, kept 0 (mode remove, min-age 60m)"], \
           {w: False}, {"worktree-agent-" + A1: False}
def attached_report(m):
    w = agent(m, A1, detach=False); age_all(m)
    return m, [], ["WOULD-REMOVE {a1}", "WOULD-DELETE branch worktree-agent-a1",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 0 (mode report, min-age 60m)"], \
           {w: True}, {"worktree-agent-" + A1: True}
def admin(m, aid):
    return os.path.join(m, ".git", "worktrees", "agent-" + aid)
def young_index(m):
    # An agent that only reads moves no HEAD, but its git calls refresh the
    # index: the newest admin file is the age.
    w = agent(m, A1); age_all(m); os.utime(os.path.join(admin(m, A1), "index"))
    return m, ["--remove"], ["KEPT {a1}: younger than 60 minutes",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: True}, {"worktree-agent-a1": True}
def report_no_write(m):
    # A tracked file with new stat data and the same content: a plain
    # `git status` would rewrite the index; report mode must not.
    w = agent(m, A1); os.utime(os.path.join(w, "f.txt")); age_all(m)
    idx = os.path.join(admin(m, A1), "index")
    def post():
        return None if abs(os.stat(idx).st_mtime - OLD) < 2 else "report mode rewrote %s" % idx
    return m, [], ["WOULD-REMOVE {a1}", "WOULD-DELETE branch worktree-agent-a1",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 0 (mode report, min-age 60m)"], \
           {w: True}, {"worktree-agent-a1": True}, post
def remove_refused(m):
    # A stub git refuses `git worktree remove` without --force (a submodule
    # makes real git refuse the same way).
    w = agent(m, A1); age_all(m)
    return m, ["--remove"], ["KEPT {a1}: git worktree remove refused (fatal: refused by stub)",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: True}, {"worktree-agent-" + A1: True}
def odd_worktree(m):
    w = os.path.join(m, ".claude", "worktrees", "agent-A1"); g(m, "worktree", "add", "-q", "-b", "odd", w, "origin/main")
    g(w, "checkout", "-q", "--detach", "origin/pr"); age_all(m)
    return m, ["--remove"], ["KEPT {A1}: id is not the harness shape (a + 16 hex)",
                   "summary: 1 agent worktrees, 0 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: True}, {"odd": True}
def odd_branch(m):
    # A branch a person named in the agent pattern is never deleted.
    g(m, "branch", "worktree-agent-human", "origin/main"); age_all(m)
    return m, ["--remove"], ["KEPT branch worktree-agent-human: id is not the harness shape (a + 16 hex)",
                   "summary: 0 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {}, {"worktree-agent-human": True}
def branch_enum_fails(m):
    w = agent(m, A1); g(m, "worktree", "remove", w); age_all(m)
    return m, ["--remove"], ["summary: 0 agent worktrees, 0 worktree-agent branches; removed 0, deleted 0, kept 0 (mode remove, min-age 60m)",
                   "FAILED: git for-each-ref failed; branches not checked"], \
           {w: False}, {"worktree-agent-a1": True}
def no_reflog(m):
    w = agent(m, A1); g(m, "worktree", "remove", w); age_all(m)
    os.remove(os.path.join(m, ".git", "logs", "refs", "heads", "worktree-agent-" + A1))
    return m, ["--remove"], ["KEPT branch worktree-agent-a1: its reflog holds a commit no origin ref has, or is unreadable",
                   "summary: 0 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: False}, {"worktree-agent-a1": True}
def locked(m):
    w = agent(m, A1); g(m, "worktree", "lock", w, "--reason", "claude agent agent-a1 (pid 1)"); age_all(m)
    return m, ["--remove"], ["KEPT {a1}: locked (an agent still runs, or its session died)",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: True}, {"worktree-agent-" + A1: True}
def young(m):
    w = agent(m, A1)
    return m, ["--remove"], ["KEPT {a1}: younger than 60 minutes",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: True}, {"worktree-agent-" + A1: True}
def min_age_zero(m):
    w = agent(m, A1)
    return m, ["--remove", "--min-age", "0"], ["REMOVED {a1}", "DELETED branch worktree-agent-a1",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 1, deleted 1, kept 0 (mode remove, min-age 0m)"], \
           {w: False}, {"worktree-agent-" + A1: False}
def ignored(m):
    w = agent(m, A1); open(os.path.join(w, "x.log"), "w").write("x\n"); age_all(m)
    return m, ["--remove"], ["KEPT {a1}: has status lines (!! x.log)",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: True}, {"worktree-agent-" + A1: True}
def untracked(m):
    w = agent(m, A1); open(os.path.join(w, "u.txt"), "w").write("x\n"); age_all(m)
    return m, ["--remove"], ["KEPT {a1}: has status lines (?? u.txt)",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: True}, {"worktree-agent-" + A1: True}
def local_head(m):
    w = agent(m, A1); g(w, "commit", "-q", "--allow-empty", "-m", "local"); age_all(m)
    return m, ["--remove"], ["KEPT {a1}: HEAD <sha> is on no origin ref",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: True}, {"worktree-agent-" + A1: True}
def reflog_lost(m):
    w = agent(m, A1); g(w, "commit", "-q", "--allow-empty", "-m", "detached-work")
    g(w, "checkout", "-q", "--detach", "origin/pr"); age_all(m)
    return m, ["--remove"], ["KEPT {a1}: HEAD reflog holds a commit no origin ref has, or is unreadable",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: True}, {"worktree-agent-" + A1: True}
def missing_dotgit(m):
    w = agent(m, A1); os.remove(os.path.join(w, ".git")); age_all(m)
    return m, ["--remove"], ["KEPT {a1}: not its own git toplevel",
                   "summary: 1 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: True}, {"worktree-agent-" + A1: True}
def orphan(m):
    w = agent(m, A1); g(m, "worktree", "remove", w); age_all(m)
    return m, ["--remove"], ["DELETED branch worktree-agent-a1",
                   "summary: 0 agent worktrees, 1 worktree-agent branches; removed 0, deleted 1, kept 0 (mode remove, min-age 60m)"], \
           {w: False}, {"worktree-agent-" + A1: False}
def orphan_report(m):
    w = agent(m, A1); g(m, "worktree", "remove", w); age_all(m)
    return m, [], ["WOULD-DELETE branch worktree-agent-a1",
                   "summary: 0 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 0 (mode report, min-age 60m)"], \
           {w: False}, {"worktree-agent-" + A1: True}
def orphan_young(m):
    w = agent(m, A1); g(m, "worktree", "remove", w)
    return m, ["--remove"], ["KEPT branch worktree-agent-a1: younger than 60 minutes",
                   "summary: 0 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: False}, {"worktree-agent-" + A1: True}
def orphan_unique(m):
    w = agent(m, A1); g(m, "worktree", "remove", w)
    extra = out(m, "commit-tree", "origin/main^{tree}", "-p", "origin/main", "-m", "on-branch")
    g(m, "update-ref", "refs/heads/worktree-agent-" + A1, extra); age_all(m)
    return m, ["--remove"], ["KEPT branch worktree-agent-a1: tip <sha> is on no origin ref",
                   "summary: 0 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: False}, {"worktree-agent-" + A1: True}
def orphan_reflog_lost(m):
    w = agent(m, A1, detach=False); g(w, "commit", "-q", "--allow-empty", "-m", "agent-work")
    g(w, "reset", "-q", "--hard", "origin/main"); g(m, "worktree", "remove", w); age_all(m)
    return m, ["--remove"], ["KEPT branch worktree-agent-a1: its reflog holds a commit no origin ref has, or is unreadable",
                   "summary: 0 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: False}, {"worktree-agent-" + A1: True}
def orphan_held(m):
    w = agent(m, A1); g(m, "worktree", "remove", w)
    h = os.path.join(m, ".claude", "worktrees", "holder"); g(m, "worktree", "add", "-q", h, "worktree-agent-" + A1); age_all(m)
    return m, ["--remove"], ["KEPT branch worktree-agent-a1: a worktree holds it",
                   "summary: 0 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {h: True}, {"worktree-agent-" + A1: True}
def orphan_dir(m):
    w = agent(m, A1); g(m, "worktree", "remove", w); os.makedirs(w); age_all(m)
    return m, ["--remove"], ["KEPT branch worktree-agent-a1: {a1} exists but is not a worktree of this repo",
                   "summary: 0 agent worktrees, 1 worktree-agent branches; removed 0, deleted 0, kept 1 (mode remove, min-age 60m)"], \
           {w: True}, {"worktree-agent-" + A1: True}
def not_agent(m):
    w = os.path.join(m, ".claude", "worktrees", "feature1"); g(m, "worktree", "add", "-q", "-b", "feature1", w, "origin/main")
    g(w, "checkout", "-q", "--detach", "origin/pr"); age_all(m)
    return m, ["--remove"], ["summary: 0 agent worktrees, 0 worktree-agent branches; removed 0, deleted 0, kept 0 (mode remove, min-age 60m)"], \
           {w: True}, {"feature1": True}
def mixed(m):
    a = agent(m, A1); b = agent(m, B2); open(os.path.join(b, "u.txt"), "w").write("x\n"); age_all(m)
    return m, ["--remove"], ["REMOVED {a1}", "KEPT {b2}: has status lines (?? u.txt)", "DELETED branch worktree-agent-a1",
                   "summary: 2 agent worktrees, 2 worktree-agent branches; removed 1, deleted 1, kept 1 (mode remove, min-age 60m)"], \
           {a: False, b: True}, {"worktree-agent-" + A1: False, "worktree-agent-" + B2: True}

CASES = [("stale-report", stale), ("stale-remove", stale_remove), ("from-linked", from_linked),
         ("attached", attached), ("attached-report", attached_report), ("locked", locked), ("young", young), ("min-age-zero", min_age_zero),
         ("ignored", ignored), ("untracked", untracked), ("local-head", local_head),
         ("reflog-lost", reflog_lost), ("missing-dotgit", missing_dotgit), ("orphan", orphan),
         ("orphan-report", orphan_report), ("orphan-young", orphan_young), ("orphan-unique", orphan_unique),
         ("orphan-reflog-lost", orphan_reflog_lost), ("orphan-held", orphan_held), ("orphan-dir", orphan_dir),
         ("not-agent", not_agent), ("mixed", mixed),
         ("remove-refused", remove_refused), ("odd-worktree", odd_worktree), ("odd-branch", odd_branch),
         ("branch-enum-fails", branch_enum_fails), ("no-reflog", no_reflog),
         ("young-index", young_index), ("report-no-write", report_no_write)]
STUBBED = {"remove-refused": "remove-refuse", "branch-enum-fails": "enum-fail"}
WANT_RC = {"branch-enum-fails": 1}

def build(tag, name):
    m = os.path.join(TMP, "%s-%s" % (tag, name)); os.makedirs(m)
    g(m, "init", "-q", "-b", "main")
    open(os.path.join(m, ".gitignore"), "w").write("*.log\n.claude/\n")
    open(os.path.join(m, "f.txt"), "w").write("a\n")
    g(m, "add", "-A"); g(m, "commit", "-q", "-m", "c1")
    g(m, "update-ref", "refs/remotes/origin/main", "HEAD")
    g(m, "update-ref", "refs/remotes/origin/pr", out(m, "commit-tree", "HEAD^{tree}", "-p", "HEAD", "-m", "pr-head"))
    return m

def run(script_text, cwd, args, stub=""):
    path = os.path.join(TMP, "agent-worktrees.sh")
    open(path, "w").write(script_text)
    try:
        env = dict(ENV, REAL_GIT=GIT, STUB=stub, PATH=STUB + os.pathsep + ENV["PATH"]) if stub else ENV
        r = subprocess.run(["bash", path, *args], cwd=cwd, env=env, capture_output=True, text=True, timeout=60)
    except subprocess.TimeoutExpired:
        return None, ["TIMEOUT"]
    return r.returncode, r.stdout.splitlines()

def outcome(script_text, tag):
    bad = []
    for name, setup in CASES:
        m = build(tag, name)
        res = setup(m)
        cwd, args, want, exists, branches = res[:5]
        post = res[5] if len(res) > 5 else None
        want = [re.sub(r"\{([A-Za-z0-9]+)\}", lambda mm: wtp(m, ALIAS.get(mm.group(1), mm.group(1))), l)
                .replace("worktree-agent-a1", "worktree-agent-" + A1).replace("worktree-agent-b2", "worktree-agent-" + B2)
                for l in want]
        rc, got = run(script_text, cwd, args, stub=STUBBED.get(name, ""))
        got = [re.sub(r"\b[0-9a-f]{40}\b", "<sha>", l) for l in got]
        if rc != WANT_RC.get(name, 0) or got != want:
            bad.append((name, "rc %s, want %r, got %r" % (rc, want, got))); continue
        for p, e in exists.items():
            if os.path.exists(p) != e:
                bad.append((name, "%s %s" % (p, "is gone" if e else "exists")))
        if post and post():
            bad.append((name, post()))
        for b, e in branches.items():
            b = b.replace("worktree-agent-a1", "worktree-agent-" + A1).replace("worktree-agent-b2", "worktree-agent-" + B2)
            has = subprocess.run([GIT, "rev-parse", "--verify", "-q", "refs/heads/" + b], cwd=m, env=ENV,
                                 capture_output=True, timeout=60).returncode == 0
            if has != e:
                bad.append((name, "branch %s %s" % (b, "is gone" if e else "still exists")))
    return bad

try:
    bad = outcome(SHIPPED, "shipped")
    if bad:
        for b in bad: miss("FIXTURES shipped script misclassifies %s: %s" % b)
    else:
        ok("FIXTURES: the shipped script classifies all %d fixtures, output and disk state" % len(CASES))

    m = build("args", "bad")
    for args in (["--bogus"], ["--min-age", "x"], ["--min-age"]):
        rc, _ = run(SHIPPED, m, args)
        (ok if rc == 2 else miss)("ARGS %s exits %s (want 2)" % (" ".join(args), rc))

    MUTANTS = [
        ("no-lock-guard", 'kept "$wt: locked (an agent still runs, or its session died)"; continue', "true", {"locked"}),
        ("no-toplevel", 'if [ "$top" != "$wt" ]; then', "if false; then", {"missing-dotgit"}),
        ("no-wt-age", 'if [ "$age" -lt $((min * 60)) ]; then kept "$wt: younger', 'if false; then kept "$wt: younger', {"young", "young-index"}),
        ("age-oldest-not-newest", '[ "$m" -gt "$newest" ]', '[ "$m" -lt "$newest" ]', {"young-index"}),
        ("no-shape-check", 'if ! shaped "$id"; then kept "$wt: id', 'if false; then kept "$wt: id', {"odd-worktree"}),
        ("no-branch-shape-check", 'if ! shaped "$id"; then kept "branch $br: id', 'if false; then kept "branch $br: id', {"odd-branch"}),
        ("enum-fail-open", "2>/dev/null) || { summary; echo \"FAILED: git for-each-ref failed", "2>/dev/null) || true; false && { summary; echo \"FAILED: git for-each-ref failed", {"branch-enum-fails"}),
        ("status-takes-locks", "GIT_OPTIONAL_LOCKS=0 git -C", "git -C", {"report-no-write"}),
        ("no-ignored", 'git -C "$wt" status --porcelain --ignored --untracked-files=all', 'git -C "$wt" status --porcelain --untracked-files=all', {"ignored"}),
        ("no-status", 'if [ -n "$st" ]; then', "if false; then", {"ignored", "untracked", "mixed"}),
        ("no-head-origin", 'if ! on_origin "$head"; then', "if false; then", {"local-head"}),
        ("no-head-reflog", 'if ! reflog_on_origin "$wt" HEAD; then', "if false; then", {"reflog-lost"}),
        ("report-removes", 'if [ "$mode" != remove ]; then echo "WOULD-REMOVE', 'if false; then echo "WOULD-REMOVE', {"stale-report", "attached-report", "report-no-write"}),
        ("force", 'git worktree remove "$wt"', 'git worktree remove --force --force "$wt"', {"remove-refused"}),
        ("no-held", 'kept "branch $br: a worktree holds it"', "true", {"orphan-held"}),
        ("no-dir-check", 'if [ -z "$gone" ] && { [ -e "$wt" ] || [ -L "$wt" ]; }; then', "if false; then"),
        ("report-skips-own-branch", "would=\"$would$wt \"; continue", "continue", {"stale-report", "attached-report", "report-no-write"}),
        ("no-tip-origin", 'if ! on_origin "$tip"; then', "if false; then", {"orphan-unique"}),
        ("no-branch-reflog", 'if ! reflog_on_origin . "refs/heads/$br"; then', "if false; then", {"orphan-reflog-lost", "no-reflog"}),
        ("no-branch-age", 'if [ "$age" -lt $((min * 60)) ]; then kept "branch $br: younger', 'if false; then kept "branch $br: younger', {"orphan-young"}),
        ("branch-report-deletes", 'if [ "$mode" != remove ]; then echo "WOULD-DELETE', 'if false; then echo "WOULD-DELETE', {"stale-report", "orphan-report", "attached-report", "report-no-write"}),
        ("origin-any-ref", "--format='%(refname)' refs/remotes/origin/", "--format='%(refname)' refs/", {"orphan-unique"}),
    ]
    for i, (name, old, new, *only) in enumerate(MUTANTS):
        n = SHIPPED.count(old)
        if n != 1:
            miss("MUTANT %s: anchor occurs %d times — re-read this script" % (name, n)); continue
        kset = set(k[0] for k in outcome(SHIPPED.replace(old, new), "m%d" % i))
        if not kset:
            miss("MUTANT %s survives every fixture" % name)
        elif only and kset != only[0]:
            miss("MUTANT %s is killed by {%s}, want exactly {%s}" % (name, ", ".join(sorted(kset)), ", ".join(sorted(only[0]))))
        else:
            ok("MUTANT %s is killed by %s" % (name, ", ".join(sorted(kset))))
except Exception as e:
    miss("could not run: %s: %s — a fixture that was not built is not a pass" % (type(e).__name__, e))
finally:
    shutil.rmtree(TMP, ignore_errors=True)

print("-- %d/%d checks passed --" % (passed, passed + failed))
sys.exit(1 if failed else 0)
PY
