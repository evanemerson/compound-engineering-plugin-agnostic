# Residuals — refactor/formulation/remove-coord-path (tools-bot item 997)

cepa 1.68.0 removed the `coord:<repo>` address, its outbox and drain, and the
rule that a coordinator names its own tab. Design: orca-lab
docs/plans/2026-11-27-fleet-bots-design.md section 5.9 (Task 9 Step 2).

## 2026-12-31 — for tools-bot

- [ ] P2 — punch list L102 and L120: both are about `coord:` mail and the
  outbox. The punch list is tools-bot's, so this branch did not edit it. L120
  is moot. L102's `coord:` and drain parts are moot; its re-bind part was
  L99 and L103 C3.
- [ ] P2 — `~/.local/state/cepa/outbox/` keeps its files: nothing reads them
  after 1.68.0. On 2026-12-31 it held 2 unread `merge_ready` reports for
  `coord:dpc-pro-docs` (20261221T070637Z-60EEk2RI.md, PR #60, and
  20261228T065615Z-hxsdy1oy.md, PR #62; `ls ~/.local/state/cepa/outbox/*/*.md`).
  Pass them to that repo's bot, then the operator can delete the directory.
  A session that loaded 1.67.x before the update still writes there until it
  restarts.
- [ ] P3 — plugins/cepa/scripts/orca-health.sh `names_me()` — a repo-less
  alert file whose target is a bot is matched as `bot:<repo>-bot`. A bot not
  named after its repo (tools-bot with `repo:compound-engineering`) is not
  matched, so that file shows only to its sender. Older than this branch; a
  fix needs the bot's own name as an input.
- [ ] P3 — plugins/cepa/scripts/orca-health.sh — the shape entry for retired
  `outbox_*` alert files and the `coord:` target can go once no such file is
  left in the alert directory (20 on 2026-12-31).

## Learnings

- An address built from a name (`coord:<repo>` to `<repo>-bot`) fails closed
  into a queue when the name does not match, and a queue with no reader reads
  as "delivered later". 19 messages were pruned unread. Name the receiver
  itself, and refuse when it is not known.
