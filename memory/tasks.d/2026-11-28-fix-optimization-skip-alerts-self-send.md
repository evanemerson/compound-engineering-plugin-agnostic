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

## Open

- [ ] **P3 — THE SELF SEND is proven only for a direct `bot:` target.** A
  `coord:` send that resolves to the sender's own bot takes the same branch
  (the target is `bot:` by then) and its outbox file moves to `refused/`, but
  no case runs that path. `file: scripts/check-orca-nudge.sh`
- [ ] **P3 — THE SELF SEND is not measured on this machine.** The refusal
  shape is orca-lab's sender report on Orca 1.4.280. A re-measure from a bot
  chat on cepa 1.63.4 would confirm the early refusal fires there.
