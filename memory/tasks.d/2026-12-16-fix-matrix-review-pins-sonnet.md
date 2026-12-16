# Residuals — fix/matrix/review-pins-sonnet (PR #176)

## 2026-12-16 — /cepa:review (todos/review-2026-12-16-080224-fix-matrix-review-pins-sonnet.md)

- [ ] P2 — plugins/cepa/commands/review.md:486-491 — `code-simplifier` still
  runs at Opus: pr-review-toolkit pins it upstream and autonomy §9e passes no
  override over a specific pin. Owner's decision (finding 8): add a named §9e
  exception that passes `model: sonnet`, or keep the upstream pin. Declared out
  of scope for PR #176.
