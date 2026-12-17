#!/usr/bin/env python3
# Stub `orca-ide` for scripts/check-orca-lane.sh. It answers the verbs
# plugins/cepa/scripts/orca-lane.sh calls (repo list; worktree list, create,
# show, set, ps, rm; terminal list) from a JSON state file, makes and removes real git
# worktrees, and logs every argv as one JSON line. Shapes follow the Orca
# 1.4.245 replies measured in L55's U1 (paths as Windows UNC, ids
# `<repoId>::<UNC path>`, rm's worktree_archive_hook_failed error).
# The `worktree ps` shape (worktrees[].{worktreeId, agents}, hostScope,
# totalCount, truncated) matches a real `worktree ps --limit 500 --json` read
# during the L55 build, which the script's reader parsed.
# Env: STUB_STATE (state file), STUB_LOG (argv log), STUB_MODE (comma list of
# fault switches, read below), STUB_AGENT_ON (lane basename), STUB_AGENT_STATE
# (its agents' state), STUB_AGENT_PANES (their paneKeys, comma list). The
# `terminal list` shape (terminals[].{handle, tabId, leafId, orphaned,
# worktreeId}, hostScope, totalCount, truncated) follows a real read on Orca
# 1.4.246, 2026-11-04. The late-create modes (L79) answer as Orca's CLI did:
# the create call gives up, and the lane shows on a later `worktree list`.
# Never reaches a real Orca.
import json, os, subprocess, sys

ST, LOG = os.environ["STUB_STATE"], os.environ["STUB_LOG"]
MODE = set(filter(None, os.environ.get("STUB_MODE", "").split(",")))
argv = sys.argv[1:]
with open(LOG, "a") as f:
    f.write(json.dumps(argv) + "\n")
st = json.load(open(ST))
st["calls"] = st.get("calls", 0) + 1
DISTRO = st.get("distro", "Ubuntu-24.04")


def save():
    json.dump(st, open(ST, "w"))


def unc(p):
    return "\\\\wsl.localhost\\" + DISTRO + p.replace("/", "\\")


def out(obj, rc=0):
    save()
    print(json.dumps(obj))
    sys.exit(rc)


def err(code, msg, data=None, rc=1):
    e = {"code": code, "message": msg}
    if data is not None:
        e["data"] = data
    out({"id": "x", "ok": False, "error": e}, rc)


def opt(name):
    return argv[argv.index(name) + 1] if name in argv else None


def git(*a, cwd=None):
    return subprocess.run(["git", *a], cwd=cwd, capture_output=True, text=True)


def branch(p):
    r = git("-C", p, "symbolic-ref", "-q", "HEAD")
    return r.stdout.strip() if r.returncode == 0 else ""


def repo_name(r):
    # What `repo list` reports as displayName: the path's basename, or with
    # `reponamebad` a name outside the plain-name pattern (L270).
    return "bad (name)" if "reponamebad" in MODE and r is st["repos"][0] else os.path.basename(r["path"])


def row(w):
    p = w["path"]
    if "otherdistro" in MODE and not w["main"]:
        up = unc(p).replace(DISTRO, "Debian", 1)
    else:
        up = unc(p)
    # L270 (Orca 1.4.291, measured 2026-12-17): Orca shows a lane as
    # `<name> (<repo display name>)`, always when another repo has a lane of
    # that name, and on other lanes too. `reposuffix` does that to every
    # non-main row of every repo; a state row may also carry the suffix in its
    # own name.
    name = w["name"]
    if "reposuffix" in MODE and not w["main"]:
        name += " (" + repo_name([r for r in st["repos"] if r["id"] == w["repoId"]][0]) + ")"
    return {"id": w["repoId"] + "::" + up, "repoId": w["repoId"], "path": up, "branch": branch(p),
            "displayName": name, "displayNameMode": w["mode"], "isMainWorktree": w["main"]}


def find(sel):
    if not sel or not sel.startswith("id:"):
        err("selector_not_supported_by_stub", "stub takes id: selectors only")
    for w in st["wts"]:
        if row(w)["id"] == sel[3:]:
            return w
    err("worktree_not_found", "worktree_not_found")


def make_lane(rid, name, br, base):
    repo = [r for r in st["repos"] if r["id"] == rid][0]
    d = os.path.join(st["ws"], os.path.basename(repo["path"]))
    os.makedirs(d, exist_ok=True)
    p = os.path.join(d, name)
    if os.path.exists(p):
        p, br = p + "-2", br + "-2"
    git("-C", repo["path"], "worktree", "add", "-q", "-b", br, p, base)
    w = {"repoId": rid, "path": p, "name": name, "mode": "fixed", "main": False}
    st["wts"].append(w)
    return w


# The 1.4.246 `repo list` hookSettings shape for a repo with no saved script
# (L76). A state repo's "hook" key replaces it, so the HOOKS leg can stub
# every shape.
HOOK = {"mode": "auto", "setupRunPolicy": "run-by-default", "setupAgentStartupPolicy": "start-immediately",
        "scripts": {"setup": "", "archive": ""}}
verb = argv[:2]
# L89 e (Orca 1.4.262, 2026-11-18, live host, read only): the WSL host's own
# registration. `repo list --environment` rows have their own id, a Linux path
# and connectionId/hostId null; `worktree list --environment` rows a Linux
# path, repoId and isMainWorktree. `hostlane` lists STUB_HOST_LANE as a
# non-main host lane of the first state repo; `hostlanemain` lists it as a main
# row; `hostlaneother` under a host repo at another path; `hostlistfail` fails
# the host worktree list; `hostlistpartial` marks it truncated. L93 3:
# `hostrepofail` fails the host repo list, `hostrepobadrow` adds a row that is
# not an object to it, and `nolocalrepo` leaves every
# repo out of this machine's `repo list` (a WSL-host-only project).
if verb in (["repo", "list"], ["worktree", "list"]) and "--environment" in argv:
    hr = st["repos"][0]
    hpath = hr["path"] if "hostlaneother" not in MODE else "/srv/elsewhere"
    if verb == ["repo", "list"]:
        if "hostrepofail" in MODE:
            save(); sys.exit(1)
        out({"id": "x", "ok": True, "result": {"repos": [
            {"id": "host-" + hr["id"], "path": hpath, "displayName": os.path.basename(hpath),
             "connectionId": None, "hostId": None}] + (["x"] if "hostrepobadrow" in MODE else [])}})
    if "hostlistfail" in MODE:
        save(); sys.exit(1)
    rows = [{"id": "host-%s::%s" % (hr["id"], hpath), "repoId": "host-" + hr["id"], "path": hpath,
             "isMainWorktree": True, "hostId": "local", "displayName": "main"}]
    hl = os.environ.get("STUB_HOST_LANE")
    if hl and MODE & {"hostlane", "hostlanemain", "hostlaneother"}:
        p = os.path.join(st["ws"], os.path.basename(hpath), hl)
        rows.append({"id": "host-%s::%s" % (hr["id"], p), "repoId": "host-" + hr["id"], "path": p,
                     "isMainWorktree": "hostlanemain" in MODE, "hostId": "local", "displayName": hl})
    out({"id": "x", "ok": True, "result": {"worktrees": rows, "hostScope": {"hostIds": ["local"], "omittedHostIds": []},
                                           "totalCount": len(rows) + ("hostlistpartial" in MODE),
                                           "truncated": "hostlistpartial" in MODE}})
if argv[:2] == ["repo", "list"]:
    if "repofail" in MODE:
        sys.exit(1)
    out({"id": "x", "ok": True, "result": {"repos": [
        {"id": r["id"], "path": unc(r["path"]), "displayName": repo_name(r),
         "hookSettings": r.get("hook", HOOK)}
        for r in st["repos"] if "nolocalrepo" not in MODE]}})
if verb == ["worktree", "list"]:
    st["lists"] = st.get("lists", 0) + 1
    if "listfail" in MODE or ("listfail2" in MODE and st["lists"] >= 2) or ("listfail23" in MODE and st["lists"] in (2, 3)):
        save(); sys.exit(1)
    pend = st.get("pending")
    if pend and st["lists"] >= pend["at"]:
        st.pop("pending")
        w = make_lane(pend["rid"], pend["name"], pend["br"], pend["base"])
        if "createdup" in MODE:
            make_lane(pend["rid"], pend["name"], pend["br"], pend["base"])
        if "createunsettled" in MODE or "createstuck" in MODE:
            w["mode"] = "automatic"
    if "createunsettled" in MODE and st["lists"] >= 5:
        for w in st["wts"]:
            if not w["main"]:
                w["mode"] = "fixed"
    rid = (opt("--repo") or "")[3:]
    # Without --repo, Orca lists every repo's worktrees (measured in L55's U1).
    rows = [row(w) for w in st["wts"] if not rid or w["repoId"] == rid or "leak" in MODE]
    r = {"worktrees": rows, "hostScope": {"hostIds": ["local"], "omittedHostIds": []},
         "totalCount": len(rows), "truncated": False}
    if "listpartial" in MODE:
        r["truncated"] = True
    if "listcount" in MODE:
        r["totalCount"] = len(rows) + 1
    # L85: a host left out of the read. `listomitted` covers this machine
    # (`local`); `listomitlocal` does not; `listnohost` has no hostIds.
    if "listomitted" in MODE:
        r["hostScope"]["omittedHostIds"] = ["runtime:wsl%3Aubuntu-24.04"]
    if "listomitlocal" in MODE:
        r["hostScope"] = {"hostIds": ["runtime:other"], "omittedHostIds": ["runtime:wsl%3Aubuntu-24.04"]}
    if "listnohost" in MODE:
        r["hostScope"] = {"omittedHostIds": []}
    out({"id": "x", "ok": True, "result": r})
if verb == ["worktree", "create"]:
    if "createfail" in MODE:
        err("runtime_error", 'Could not refresh base ref "%s" from "origin".' % opt("--base-branch"))
    rid = (opt("--repo") or "")[3:]
    LATE = MODE & {"createlate", "createverylate", "createnojson", "createkilled", "createnocode", "create0timeout",
                   "createnever", "createdup", "createunsettled", "createstuck", "createdrop", "create0garbage"}
    if LATE:
        if "createnever" not in MODE:
            st["pending"] = {"rid": rid, "name": opt("--name"), "br": opt("--branch"), "base": opt("--base-branch"),
                             "at": 99 if "createverylate" in MODE else 3}
        if "createnojson" in MODE:
            save(); sys.exit(1)
        if "createkilled" in MODE:
            save(); sys.exit(124)
        if "createnocode" in MODE:
            out({"id": "x", "ok": False, "error": {}}, 1)
        if "create0garbage" in MODE:
            save(); print("not json"); sys.exit(0)
        if "createdrop" in MODE:
            err("runtime_unavailable", "Orca closed the connection before responding.")
        err("runtime_timeout", "Timed out waiting for the Orca runtime to respond.", rc=0 if "create0timeout" in MODE else 1)
    repo = [r for r in st["repos"] if r["id"] == rid][0]
    name, br, base = opt("--name"), opt("--branch"), opt("--base-branch")
    d = os.path.join(st["ws"], os.path.basename(repo["path"]))
    os.makedirs(d, exist_ok=True)
    p = os.path.join(d, name)
    if os.path.exists(p) or "suffix" in MODE:
        p, br = p + "-2", br + "-2"
    if "branchsuffix" in MODE:
        br += "-2"
    if "freshbase" in MODE:
        # Orca fetches the base itself; here the fetch updates no
        # remote-tracking ref, so the caller's origin/<base> stays stale.
        # Origin first moves on DURING the create, after the caller's own
        # step-0 fetch, so only the park step's re-fetch can see the tip.
        url = git("-C", repo["path"], "remote", "get-url", "origin").stdout.strip()
        mv = os.path.join(st["ws"], ".mover-%d" % st["calls"])
        git("clone", "-q", url, mv)
        git("-C", mv, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "--allow-empty", "-m", "moved during create")
        git("-C", mv, "push", "-q", "origin", "HEAD:" + base[len("origin/"):])
        git("-C", repo["path"], "fetch", "-q", "--refmap=", "origin", base[len("origin/"):])
        base = git("-C", repo["path"], "rev-parse", "FETCH_HEAD").stdout.strip()
    r = git("-C", repo["path"], "worktree", "add", "-q", "-b", br, p, base)
    if r.returncode:
        err("runtime_error", r.stderr.strip()[:200])
    if "aheadcommit" in MODE:
        git("-C", p, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "--allow-empty", "-m", "ahead")
    w = {"repoId": rid, "path": p, "name": name, "mode": "automatic" if "automatic" in MODE else "fixed", "main": False}
    st["wts"].append(w)
    out({"id": "x", "ok": True, "result": {"worktree": dict(row(w), workspaceStatus="in-progress"), "warnings": []}})
if verb == ["worktree", "show"]:
    w = find(opt("--worktree"))
    rw = row(w)
    if "showstale" in MODE:
        rw["displayNameMode"] = "automatic"
    out({"id": "x", "ok": True, "result": {"worktree": rw}})
if verb == ["worktree", "set"]:
    w = find(opt("--worktree"))
    if "setfail" in MODE:
        err("runtime_error", "set failed")
    if "setnoop" not in MODE:
        w["name"], w["mode"] = opt("--display-name"), "fixed"
    out({"id": "x", "ok": True, "result": {"worktree": row(w)}})
# L89 c/d (orca-lab, Orca 1.4.262, live WSL host): `environment list` rows.
# A paired SSH server always; a WSL host (orcadDeployment.kind wsl) with mode
# `wsl`. Its runtimeId is the one `psomitted` leaves out, so that omission
# maps to it; `wslother` gives it another runtimeId.
WSLENV = {"id": "wsl:ubuntu-24.04", "name": "Ubuntu-24.04 (WSL)",
          "runtimeId": "f68aea96-2486-4a4a-956a-4da5fcc3136f" if "wslother" not in MODE else "0000aaaa-0000-4000-8000-000000000000",
          "orcadDeployment": {"kind": "wsl", "distro": "Ubuntu-24.04", "localPort": 6801, "remotePort": 6800}}
if verb == ["environment", "list"]:
    if "envfail" in MODE:
        sys.exit(1)
    if "envbad" in MODE:
        out({"id": "x", "ok": False, "error": {"code": "runtime_error"}}, 1 if "envbad1" in MODE else 0)
    envs = [{"id": "612deff4-eb4e-49ff-a87f-298432410f71", "name": "app.example", "runtimeId": "9b0c0000-0000-4000-8000-000000000001",
             "connectionDependency": "ssh-tunnel", "orcadDeployment": {"sshTargetId": "ssh-1", "localPort": 61139, "remotePort": 6768}}]
    if MODE & {"wsl", "wslother", "wsl2", "wslbadid"}:
        envs.append(dict(WSLENV, id="--json") if "wslbadid" in MODE else WSLENV)
    if "wsl2" in MODE:
        envs.append(dict(WSLENV, id="wsl:debian", runtimeId="1111aaaa-0000-4000-8000-000000000000"))
    out({"id": "x", "ok": True, "result": {"environments": envs}})
# A WSL host's own `worktree ps` (measured shape: Linux paths, hostId local,
# environment.id, agent rows with paneKey and state, no cwd). It holds a lane
# of its own; `hostagent` adds the STUB_HOST_AGENT_ON lane's path with an
# agent, `hostidle` that path with none.
if verb == ["worktree", "ps"] and "--environment" in argv:
    if "hostpsfail" in MODE:
        sys.exit(1)
    env = {"id": opt("--environment")}
    rows = [{"worktreeId": "identity:wt2:local:h1", "path": "/home/evan/orca/workspaces/orca-chat-scratch/hostlane",
             "hostId": "local", "environment": env, "agents": [{"paneKey": "h:1", "state": "working"}]}]
    on = os.environ.get("STUB_HOST_AGENT_ON")
    for w in st["wts"]:
        if on and os.path.basename(w["path"]) == on and MODE & {"hostagent", "hostidle"}:
            rows.append({"worktreeId": "identity:wt2:local:h2",
                         "path": unc(w["path"]).replace(DISTRO, "Debian", 1) if "hostotherdistro" in MODE else w["path"],
                         "hostId": "local", "environment": env,
                         "agents": [{"paneKey": "h:2", "state": "done"}] if "hostagent" in MODE else []})
    r = {"worktrees": rows, "hostScope": {"hostIds": ["local"], "omittedHostIds": ["x"] if "hostpsomit" in MODE else []},
         "totalCount": len(rows), "truncated": "hostpspartial" in MODE}
    out({"id": "x", "ok": True, "result": r})
if verb == ["worktree", "ps"]:
    if "psfail" in MODE:
        sys.exit(1)
    rows = []
    for w in st["wts"]:
        if "psmissing" in MODE and not w["main"]:
            continue
        ag = [{"paneKey": k, "state": os.environ.get("STUB_AGENT_STATE", "done"), "agentType": "claude"}
              for k in os.environ.get("STUB_AGENT_PANES", "a:b").split(",")] \
            if os.path.basename(w["path"]) == os.environ.get("STUB_AGENT_ON") else []
        rows.append({"worktreeId": row(w)["id"], "repoId": w["repoId"], "agents": ag})
    r = {"worktrees": rows, "hostScope": {"hostIds": ["local"], "omittedHostIds": []},
         "totalCount": len(rows), "truncated": "pspartial" in MODE}
    if "psomitted" in MODE:
        r["hostScope"]["omittedHostIds"] = ["runtime:f68aea96-2486-4a4a-956a-4da5fcc3136f"]
    if "psomitlocal" in MODE:
        r["hostScope"] = {"hostIds": [], "omittedHostIds": ["runtime:f68aea96-2486-4a4a-956a-4da5fcc3136f"]}
    # L89: the form measured with a live WSL host (Orca 1.4.262, 2026-11-17).
    if "psomitwsl" in MODE:
        r["hostScope"]["omittedHostIds"] = ["runtime:wsl%3Aubuntu-24.04"]
    if "psomit2" in MODE:
        r["hostScope"]["omittedHostIds"] = ["runtime:wsl%3Aubuntu-24.04", "runtime:9b0c0000-0000-4000-8000-000000000001"]
    out({"id": "x", "ok": True, "result": r})
if verb == ["terminal", "list"]:
    if "--full" in argv:  # the real CLI refuses it (L72)
        err("invalid_argument", "unknown flag --full")
    if "termfail" in MODE:
        sys.exit(1)
    w = find(opt("--worktree"))
    wid = row(w)["id"]
    rows = [dict(t, worktreeId=wid) for t in st.get("terms", {}).get(os.path.basename(w["path"]), [])]
    out({"id": "x", "ok": True, "result": {"terminals": rows, "hostScope": {"hostIds": ["local"], "omittedHostIds": []},
                                           "totalCount": len(rows), "truncated": False}})
if verb == ["worktree", "rm"]:
    w = find(opt("--worktree"))
    if "hookfail" in MODE or "hookfail2" in MODE:
        err("worktree_archive_hook_failed", "Archive hook failed", {"worktreePath": row(w)["path"], "outcome": "exited",
            "exitCode": 2 if "hookfail2" in MODE else 1, "output": "Command failed with exit code 1.\x1b[0m"})
    if "rmpartial" in MODE:  # L77 item 4: Orca deleted tracked files, then stopped
        os.remove(os.path.join(w["path"], os.environ.get("STUB_RM_DELETES", "f.txt")))
        err("runtime_error", "worktree removal failed")
    if "rmtimeout" in MODE or "rminprogress" in MODE:  # Orca keeps deleting after the CLI gives up
        os.remove(os.path.join(w["path"], "f.txt"))
        err("runtime_timeout" if "rmtimeout" in MODE else "worktree_removal_in_progress", "still removing")
    if "rmroot" in MODE:  # L122: a container wrote directories the caller cannot empty
        for i in range(int(os.environ.get("STUB_RM_EXTRA", "0"))):
            d = os.path.join(w["path"], "blk%d" % i)
            os.makedirs(d)
            open(os.path.join(d, "f"), "w").close()
            os.chmod(d, 0o555)
    if "rmerror" in MODE:
        err("runtime_error", "worktree removal failed")
    if "rmnoop" in MODE:
        out({"id": "x", "ok": True, "result": {"removed": True}})
    br = branch(w["path"])
    repo = [r for r in st["repos"] if r["id"] == w["repoId"]][0]
    if "gitkeeps" not in MODE:
        git("-C", repo["path"], "worktree", "remove", "--force", w["path"])
    st["wts"].remove(w)
    if br and "keepbranch" not in MODE:
        tip = git("-C", repo["path"], "rev-parse", br).stdout.strip()
        on = git("-C", repo["path"], "for-each-ref", "--contains", tip, "refs/remotes/origin/").stdout.strip()
        if on:
            git("-C", repo["path"], "branch", "-D", br[len("refs/heads/"):])
    if "rmlate" in MODE:  # the CLI gave up, and Orca finished anyway
        err("runtime_timeout", "Timed out waiting for the Orca runtime to respond.")
    out({"id": "x", "ok": True, "result": {"removed": True}})
err("unknown_verb", "stub does not know " + " ".join(argv[:2]))
