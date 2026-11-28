# Residuals — fix/optimization/skip-alerts-self-send (tab60@optimization, 2026-11-28)

Punch-list L106 (P2) and L107 (P3), both in `plugins/cepa/scripts/orca-send.sh`.

## What shipped

- L106: the re-route skip (`stored for another handle`), the downgraded skip
  and the chat-reply skip each write a `nudge_skipped` alert, and
  orca-health.sh's REASONS list shows both reason shapes. Choice: alert, not
  a header change. Measured by reading each branch: all three store the mail
  where nothing prompts it (another term_ handle's or Dispatch's mailbox, or a
  chat whose wake by Orca is not measured), so the mail can go unread.
- L107: THE SELF SEND. A chat sender (`orca_session_id:`) with a `bot:` target
  reads `bot chats` once before the send; a list read whole that holds this
  chat, not closed, refuses with exit 4, `Needed from you: nothing`, no paste
  ask and no alert file. Orca's error text is never matched.

## Review of PR #158

Findings file: `todos/review-2026-11-28-120811-fix-optimization-skip-alerts-self-send.md`
(10 findings: 6 applied, 4 deferred). Applied in the review-fix commit: THE
SELF SEND refuses only the bot's Home chat; a `coord:` self send drains its
outbox file to `delivered/` (never `refused/`); the header time budget; the
not-ok list and `coord:` path cases.

## Open

- [ ] **P3 — A failed self-send read leaves no trace in a later exit 5.**
  `file: plugins/cepa/scripts/orca-send.sh` · finding 7
- [ ] **P3 — The chat-sender condition of THE SELF SEND has no dedicated
  mutant.** `file: scripts/check-orca-nudge-controls.sh` · finding 8
- [ ] **P3 — The chat sender's call order (chats, send, inbox, chats) is not
  pinned.** `file: scripts/check-orca-nudge.sh` · finding 9
- [ ] **P3 — Two older skips may strand mail with no alert** (misaddressed
  reply; downgraded send stored for a non-term_ handle). Not added by this PR.
  `file: plugins/cepa/scripts/orca-send.sh` · finding 10
- [x] DONE 2026-11-28: orca-lab re-measured 1.63.4 from its Home chat (msg_e2741d6c36a3): exit 4, no paste ask, no alert file. **P3 — THE SELF SEND is not measured on this machine.** The refusal
  shape is orca-lab's sender report on Orca 1.4.280; a re-measure from a bot's
  Home chat on cepa 1.63.4 would confirm the early refusal fires there.
