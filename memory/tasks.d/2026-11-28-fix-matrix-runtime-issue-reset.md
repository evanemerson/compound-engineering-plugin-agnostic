# Residuals — fix/matrix/runtime-issue-reset (punch-list L109)

Source: `memory/tasks.d/2026-08-06-feat-runner-runtime-detector.md` (the
"escalation clock never resets" line, flipped in this branch).

- [ ] P3 — **`changelog` is never inspected by the runtime observer.** Measured
  on main run 46179379404 (job 141085249447), the observer's steady state is
  `inspected 4, skipped 3`: `changelog` (run 31179204827 at cc6926b, "5 workflow
  file(s) changed since"), `mutation-sweep` and `Dependabot Updates` are skipped
  as stale. The drift probe counts a change to ANY file under
  `.github/workflows/`, not to the workflow's own file, so a workflow that runs
  rarely is stale forever. A deprecated pin that lives only in `changelog.yml`
  would never be seen. Probe: `gh api "repos/{owner}/{repo}/actions/jobs/<job>/logs"
  | grep -vF '[36;1m' | grep -E 'SKIP |READ '`. Possible fix: filter the compare
  to the workflow's own path (and any local action or reusable workflow it
  calls). This is also why L109's close rule does not wait for zero skips.

- [ ] P3 — **the issue-writing path has never run on GitHub.** Before this branch
  it used `gh issue comment` / `gh issue create` in a job with no checkout and no
  `GH_REPO`, so gh had no repository to target; no tracking issue has ever been
  filed (`gh issue list --state all --search 'deprecated runner runtime in:title'`
  = `[]`). The branch moves it to `gh api` REST calls, tested only against the
  stub in `scripts/check-runtime-deprecation.sh`. The first real detection on a
  push is its first live run: read that run's log for the create/close lines.
