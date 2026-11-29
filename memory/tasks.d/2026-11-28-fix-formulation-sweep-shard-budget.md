# Residuals — fix/formulation/sweep-shard-budget (PR #159, punch-list L108)

Source: `todos/review-2026-11-28-170736-fix-formulation-sweep-shard-budget.md`.
Proof run 46189189358: 16 shards, worst 2541s against the 4320s budget, merge
OK 98/98.

## 2026-11-28 — deferred review findings

- [ ] P3 — `.github/workflows/mutation-sweep.yml:220-256` — the log-fetch
  loop's worst case (16 x (2 x 30s + 5s) = 1040s) exceeds its 6-min step
  bound. Only on a hanging logs API; merge then reports INCOMPLETE, so it is
  loud. The proof run's fetch took ~10s (finding 4).
- [ ] P3 — `.github/workflows/mutation-sweep.yml:306-311` — a worst-case issue
  body (200 x 300 chars + 40,000-byte tail) can pass GitHub's 65,536-char
  limit; the post then fails with its FATAL line. Cap the body, e.g.
  `head -c 60000` (finding 5).
- [ ] P3 — `scripts/run-mutation-sweep.sh:623` — the surplus-shard example says
  `--shard 9/8`; optional rewording (finding 6).
