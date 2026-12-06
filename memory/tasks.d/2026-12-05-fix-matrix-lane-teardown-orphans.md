# Residuals — fix/matrix/lane-teardown-orphans (punch-list L122, PR #172)

## 2026-12-05 — deferred review findings (todos/review-2026-12-05-203029-fix-matrix-lane-teardown-orphans.md)

- [ ] [P3] The post-rm ownership re-scan cannot see a lane Orca already moved
  to its trash; scanning there needs Orca's trash location, measured on a live
  Orca — `plugins/cepa/scripts/orca-lane.sh` post-rm re-scan (finding 17)
- [ ] [P3] An image ID with two tags is refused by `docker image rm` without
  `--force`, in the lane-stack archive recipe and in step 8 alike; remove by
  `repo:tag` reference instead — `plugins/cepa/scripts/orca-lane.sh`
  cepa_ln_dk_rm (finding 18)
- [ ] [P3] L122 has no punch-list line in this branch; tools-bot writes it
  (finding 19)
