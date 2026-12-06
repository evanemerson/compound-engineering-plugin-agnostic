#!/usr/bin/env python3
"""`docker` for scripts/check-orca-lane.sh (punch-list L121): never the real
daemon. Answers only the calls orca-lane.sh's IMAGES code makes, from the JSON
state in STUB_DOCKER, and logs each argv as one JSON line to STUB_DOCKER_LOG.

With STUB_DOCKER unset it exits 1 like a daemon that is not running, so every
case that does not set it reads "not reachable" and no real docker is reached.

State keys:
  pre         rows for `ps -a --no-trunc --format …` (the read before rm):
              {"id", "project", "wd"}; a row may be a raw string, printed as is
  containers  rows for `ps -aq` and `container inspect` (after rm): {"id", "image"}
  images      {"id", "project"}; `image rm` deletes from this list
  refuse      image ids `image rm` keeps (it then exits 1)
  fail        verbs that exit 1: "pre", "ps", "inspect", "ls", "ls2", "rm"
"""
import json, os, sys

a = sys.argv[1:]
log = os.environ.get("STUB_DOCKER_LOG")
if log:
    with open(log, "a") as f:
        f.write(json.dumps(a) + "\n")
path = os.environ.get("STUB_DOCKER")
if not path:
    sys.stderr.write("Cannot connect to the Docker daemon\n")
    sys.exit(1)
st = json.load(open(path))
fail = st.get("fail", [])


def save():
    json.dump(st, open(path, "w"))


if a[:1] == ["ps"] and "--format" in a:
    if "pre" in fail:
        sys.exit(1)
    for r in st.get("pre", []):
        print(r if isinstance(r, str) else "%s\t%s\t%s" % (r["id"], r.get("project", ""), r.get("wd", "")))
    sys.exit(0)
if a[:2] == ["ps", "-aq"]:
    if "ps" in fail:
        sys.exit(1)
    for c in st.get("containers", []):
        print(c["id"])
    sys.exit(0)
if a[:2] == ["container", "inspect"]:
    if "inspect" in fail:
        sys.exit(1)
    by = {c["id"]: c["image"] for c in st.get("containers", [])}
    ids = a[a.index("--format") + 2:]
    if any(i not in by for i in ids):
        sys.exit(1)
    for i in ids:
        print(by[i])
    sys.exit(0)
if a[:2] == ["image", "ls"]:
    st["lsn"] = st.get("lsn", 0) + 1
    save()
    if ("ls" in fail and st["lsn"] == 1) or ("ls2" in fail and st["lsn"] > 1):
        sys.exit(1)
    flt = a[a.index("--filter") + 1]
    pre = "label=com.docker.compose.project="
    want = flt[len(pre):] if flt.startswith(pre) else None
    if want is None:
        sys.exit(1)
    for i in st.get("images", []):
        if i.get("project") == want:
            print(i["id"])
    sys.exit(0)
if a[:2] == ["image", "rm"]:
    if "--force" in a or "-f" in a:
        sys.exit(9)
    if "rm" in fail:
        sys.exit(1)
    ids = a[2:]
    ref = set(st.get("refuse", []))
    st["images"] = [i for i in st.get("images", []) if i["id"] not in ids or i["id"] in ref]
    save()
    sys.exit(1 if ref & set(ids) else 0)
sys.stderr.write("docker stub: unknown call %r\n" % a)
sys.exit(1)
