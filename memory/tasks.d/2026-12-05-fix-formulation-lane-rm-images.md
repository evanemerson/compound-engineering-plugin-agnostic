# Residuals — fix/formulation/lane-rm-images (punch-list L121, PR #170)

## 2026-12-05 — deferred review findings (todos/review-2026-12-05-184958-fix-formulation-lane-rm-images.md)

- [ ] [P3] Image-removal guards with no case or mutant: image-ID shape miss in
  `image ls`, the container-list shape guard, the first `image ls` failure, the
  empty-container branch, the `cepa_ln_dk` budget guard, the project-name half
  of the row regex, `cepa_ln_dkshort` past 10, docker not installed; and a
  mutant that moves step 8 before the proof (its MISS set spans four legs) —
  `scripts/check-orca-lane.sh` RM images (finding 12)
- [ ] [P3] A project started through a symlink inside the lane counts as the
  lane's (compose records the logical cwd); only its unused images can go —
  `plugins/cepa/scripts/orca-lane.sh` cepa_ln_dk_pre (finding 13)
- [ ] [P3] Stated limit: an image built FROM a lane image by a non-compose
  build inherits the lane's project label and is removed when no container
  uses it — `plugins/cepa/scripts/orca-lane.sh` header IMAGES
- [ ] [P3] L121 has no punch-list line; tools-bot writes it (finding 14)
