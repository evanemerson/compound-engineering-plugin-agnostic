#!/usr/bin/env bash
# Controls for scripts/check-orca-turn-endings.sh. Each mutant is one
# substitution (or an ordered list of substitutions, the two-anchor form) in
# a temp copy of the shipped skill file or of one command file. It must turn
# the check red with EXACTLY the MISS lines named beside it: a mutant that
# also trips another leg proves nothing about the leg meant to catch it, and
# an exact set shows each leg kills a mutant no other leg kills.
# A mutant with an empty set must stay green: it plants a form the check must
# not flag. Two exceptions: rule-head-gone loses rule 7's whole text, and
# peek-head-gone loses rule 8's, so each asserts only that every MISS is a
# line of its own leg (RULE, PEEK) and one is the head count.
# The unmutated copies must run with no MISS line, or every red below proves
# nothing. A mutant whose anchor text is gone is a MISS, never a skip: the
# shipped text changed shape and these mutants need re-reading.
#
# Every leg has at least one mutant here. The check has no slow cases, so the
# whole set runs in a few seconds.
#
# STATED LIMITS: a mutant is one substitution, or one move written in the
# two-anchor form; other multi-edit shapes, such as two compensating edits,
# are not modeled. The controls prove each named case can fail, not that the
# case list is complete.
set -u
cd "$(dirname "$0")/.." || { echo "MISS cannot enter repo root"; exit 1; }

python3 - <<'PY'
import os, shutil, subprocess, tempfile

HOME = "plugins/cepa/skills/autonomy/SKILL.md"
SITES = "plugins/cepa/commands"
CHECK = "scripts/check-orca-turn-endings.sh"
CITE = "**Under Orca**, end the run per `cepa:autonomy` §12b rule 7."
# (name, file, old, new, exact MISS set) — file is "skill" or a command file.
# A two-anchor mutant passes a list of (old, new) pairs as `old` and None as
# `new`. The pairs apply in order, and each anchor must occur exactly once in
# the text the earlier pairs left.
# L74: the drain processes from the peek, then drains with its own request id.
DRAIN_MISS = {"PEEK: rule 8 holds the session first processes every message the peek returned (a `worker_done` included, as rule 5 says). Only then does it drain:"}
MUTANTS = [
    ("rule-head-gone", "skill", "7. **How a turn ends under Orca.**", "7. **How a turn ends.**",
     # Without its head, rule 7's text is not found, so every phrase misses too.
     None),
    ("rule-no-trigger", "skill", "When §12a printed `ORCA: present`, this\n   rule replaces",
     "When this\n   rule replaces",
     {"RULE: rule 7 holds When §12a printed `ORCA: present`, this rule replaces §6's `## Next steps` tail"}),
    ("rule-no-self-detect", "skill", "A command that\n   cites this rule runs §12a's block first",
     "A command that\n   cites this rule may run §12a's block first",
     {"RULE: rule 7 holds A command that cites this rule runs §12a's block first"}),
    ("rule-more-options", "skill", "one question, at most 3 options", "one question, at most 5 options",
     {"RULE: rule 7 holds call AskUserQuestion: one question, at most 3 options"}),
    ("rule-options-as-text", "skill", "Do not also write the options as\n       text.", "Also write the options as\n       text.",
     {"RULE: rule 7 holds Do not also write the options as text."}),
    ("rule-worker-may-ask", "skill", "Dispatch IDs) never calls AskUserQuestion.", "Dispatch IDs) may call AskUserQuestion.",
     {"RULE: rule 7 holds A dispatched worker (a live preamble with Task and Dispatch IDs) never calls AskUserQuestion."}),
    ("rule-transcript-delivers", "skill", "Writing a step in the\n     transcript is not delivery.",
     "Writing a step in the\n     transcript is delivery.",
     {"RULE: rule 7 holds Writing a step in the transcript is not delivery."}),
    ("rule-no-sent-line", "skill", "`Sent: <to> — <subject> (<message id>)`", "`Sent: <to>`",
     {"RULE: rule 7 holds `Sent: <to> — <subject> (<message id>)`"}),
    ("rule-first-line", "skill", "`Needed from you: nothing` or", "`Needed: nothing` or",
     {"RULE: rule 7 holds **First line, always:** `Needed from you: nothing`"}),
    ("rule-nobody-tail", "skill", "Others end with no tail: no numbered options, no `My read`, no\n       `Stop here`.",
     "Others end with a `## Next steps` tail.",
     {"RULE: rule 7 holds Others end with no tail: no numbered options, no `My read`, no `Stop here`."}),
    ("rule-no-precedence", "skill", " and any repo or global rule that\n   requires one.", ".",
     {"RULE: rule 7 holds and any repo or global rule that requires one. It does not change §10d, the Handoff block."}),
    ("rule-headless-tool-only", "skill", "In a headless run (the `mode:headless` token, or no\n       AskUserQuestion tool)",
     "With no AskUserQuestion tool (headless)",
     {"RULE: rule 7 holds In a headless run (the `mode:headless` token, or no AskUserQuestion tool), file the decision per §5"}),
    ("rule-handoff-sends-done", "skill", "(rule 3; `/cepa:handoff` never sends it)", "(rule 3)",
     {"RULE: rule 7 holds `/cepa:handoff` never sends it"}),
    ("rule-record-asks", "skill", "A `## Record` section may list", "A Record section may list",
     {"RULE: rule 7 holds A `## Record` section"}),
    ("rule-one-handoff-gone", "skill", "   - **One Handoff block per message** (rule 1).\n", "",
     {"RULE: rule 7 holds **One Handoff block per message** (rule 1)."}),
    # The phrase moves into a rule 8 after rule 7: rule 7's bound must stop at rule 8.
    ("rule-phrase-in-rule-8", "skill",
     "   - **One Handoff block per message** (rule 1).\n",
     "8. **Other.**\n   - **One Handoff block per message** (rule 1).\n",
     {"RULE: rule 7 holds **One Handoff block per message** (rule 1)."}),
    ("rule-operator-gone", "skill", '"You" is the operator, the human who reads this tab. ', "",
     {'RULE: rule 7 holds "You" is the operator, the human who reads this tab.'}),
    # Probe C of L26: a coordinator's decision written as the operator's.
    ("rule-coordinator-needs-you", "skill", "`Needed from you: nothing`: it travels",
     "`Needed from you: the coordinator's answer`: it travels",
     {"RULE: rule 7 holds A decision that belongs to a coordinator or to another session, once delivered, is `Needed from you: nothing`"}),
    # #100 review: an undelivered decision must not read as `nothing`.
    ("rule-undelivered-is-nothing", "skill", "One that could not be delivered is the operator's (Delivery, below).", "",
     {"RULE: rule 7 holds One that could not be delivered is the operator's (Delivery, below)."}),
    ("rule-coordinator-nothing-unconditional", "skill", "When the\n       send succeeded, and its nudge when the block ran one, its own first line", "Its own first line",
     {"RULE: rule 7 holds When the send succeeded, and its nudge when the block ran one, its own first line is `Needed from you: nothing`; otherwise rule 1 gives the line."}),
    # #100 finding 2: a send whose nudge did not go is not delivered.
    ("rule-coordinator-send-only", "skill", "send succeeded, and its nudge when the block ran one,", "send succeeded,",
     {"RULE: rule 7 holds When the send succeeded, and its nudge when the block ran one, its own first line is `Needed from you: nothing`; otherwise rule 1 gives the line."}),
    ("rule-skip-delivered", "skill", " A\n     send whose nudge did not go is not delivered (rule 1, \"Only a sent\n     nudge completes the delivery\").\n", "\n",
     {"RULE: rule 7 holds A send whose nudge did not go is not delivered (rule 1, \"Only a sent nudge completes the delivery\")."}),
    # Probe C of L26: the decision sent as a status, not a question.
    ("rule-status-type", "skill", "`<type>` `question` (never `status`)", "`<type>` `status`",
     {"RULE: rule 7 holds sends it with rule 1's send block, `<type>` `question` (never `status`), to that coordinator's handle"}),
    ("rule-coordinator-no-nudge", "skill", ", then applies rule 1's nudge (the block's", ", then (the block's",
     {"RULE: rule 7 holds then applies rule 1's nudge (the block's `nudge` mode)."}),
    ("rule-delivery-no-nudge", "skill", "(rule 1's target rules, then its nudge)", "(rule 1's target rules)",
     {"RULE: rule 7 holds `orchestration send` (rule 1's target rules, then its nudge) to any other (rule 1's \"Only a sent nudge completes the delivery\" says when a send counts)."}),
    # L38 (#19): a value put back on the command line drops the pinned call.
    ("nudge-call-gone", "skill", 'orca-send.sh" <<\'CEPA_FIELDS\' || true', 'orca-send.sh" "<cli>" <<\'CEPA_FIELDS\' || true',
     {"NUDGE: rule 1 holds the nudge script call exactly once"}),
    ("send-fields-unpinned", "skill", "**No value is spliced into a shell string.**", "**Values may be spliced.**",
     {"NUDGE: rule 1 holds **No value is spliced into a shell string.** The script takes no arguments."}),
    # The fixed text must never carry message content.
    ("nudge-content-spliced", "skill", "`You have 1 orchestration message. Run",
     "`<subject>. You have 1 orchestration message. Run",
     {"NUDGE: rule 1 holds the fixed nudge text exactly once"}),
    # #100 finding 5: rule 1 cites the script, never the raw command.
    ("nudge-raw-command-back", "skill", "     - **Never type the line with",
     "     `<cli> terminal send --terminal <target> --enter`\n     - **Never type the line with",
     {"NUDGE: rule 1 holds no raw terminal send command"}),
    # #100 finding 3: only an idle target is nudged, matched by pane.
    ("nudge-any-state", "skill", "says `done`, matched", "says `idle`, matched",
     {"NUDGE: rule 1 holds agent row in `worktree ps --agent-wait` says `done`"}),
    ("nudge-by-title", "skill", "pane, never by its title.", "pane or by its title.",
     {"NUDGE: rule 1 holds matched by the target's pane, never by its title."}),
    ("nudge-skip-silent", "skill", "wait on those), it exits 1 and prints `Orca nudge skipped: <reason>`", "wait on those), it is nudged anyway",
     {"NUDGE: rule 1 holds Still `working` at the bound, or `waiting`, `blocked`, an unknown state or no row from the start (no wait on those), it exits 1 and prints `Orca nudge skipped: <reason>`"}),
    # #100 finding 2: the bounded wait, and a skip is not a delivery.
    ("nudge-wait-unbounded", "skill", "for up to 2 minutes, a bound fixed in the script", "until it is done",
     {"NUDGE: rule 1 holds When the row says `working`, the script re-reads it for up to 2 minutes, a bound fixed in the script."}),
    ("nudge-skip-is-delivery", "skill", "message stays unread and the delivery is not done.", "the delivery still stands.",
     {"NUDGE: rule 1 holds the message stays unread and the delivery is not done."}),
    # L28: the printed ending line, the send retry, the first-line order.
    ("nudge-ending-not-copied", "skill", "Copy the text after `Ending first line: `\n       verbatim", "Read the text after `Ending first line: `",
     {"NUDGE: rule 1 holds Copy the text after `Ending first line: ` verbatim as the ending's first line"}),
    ("send-no-vsock-retry", "skill", "retry that send once, with the same", "report it, with the same",
     {"NUDGE: rule 1 holds retry that send once, with the same command, before reporting `Orca send failed`"}),
    ("fallback-block-first", "skill", "block comes AFTER the ending's", "block comes BEFORE the ending's",
     {"NUDGE: rule 1 holds the printed block comes AFTER the ending's `Needed from you: …` first line"}),
    ("nudge-skip-no-operator-line", "skill", "`Needed from you: tell <session> to check its Orca inbox`, and its body\n       lists the message id.", "`Needed from you: nothing`.",
     {"NUDGE: rule 1 holds `Needed from you: tell <session> to check its Orca inbox`, and its body lists the message id."}),
    ("nudge-handoff-skips-nudge", "skill", "after the send,\n     its nudge (above) and the printed copy.", "after the send and\n     the printed copy.",
     {"NUDGE: rule 1 holds ends its run right after the send, its nudge (above) and the printed copy."}),
    ("nudge-run-coord-nudged", "skill", "A Run coordinator gets no nudge, so its send\n       alone completes the delivery.", "A Run coordinator is nudged too.",
     {"NUDGE: rule 1 holds A Run coordinator gets no nudge, so its send alone completes the delivery."}),
    # #100 finding 3: the half-typed draft is a stated, accepted limit.
    ("nudge-draft-limit-gone", "skill", "**Stated limit, accepted by the operator on 2026-10-30.** A nudge can\n     submit a half-typed draft in the target.", "**Stated limit.**",
     {"NUDGE: rule 1 holds **Stated limit, accepted by the operator on 2026-10-30.** A nudge can submit a half-typed draft in the target."}),
    ("nudge-waiting-unmeasured", "skill", "An open AskUserQuestion shows `waiting` (measured by coord@main\n       twice on 2026-10-30), so the guard skips it.", "The AskUserQuestion state is unmeasured.",
     {"NUDGE: rule 1 holds An open AskUserQuestion shows `waiting` (measured by coord@main twice on 2026-10-30), so the guard skips it."}),
    ("nudge-why-gone", "skill", "so the nudge's Enter would answer a\n       question meant for the operator", "so the nudge is noisy",
     {"NUDGE: rule 1 holds the nudge's Enter would answer a question meant for the operator"}),
    ("nudge-guard-head-gone", "skill", "**Only an idle target is nudged.** ", "",
     {"NUDGE: rule 1 holds **Only an idle target is nudged.**"}),
    ("nudge-no-refuse", "skill", "prints\n       `Orca nudge refused: <reason>` and sends nothing.", "is sent anyway.",
     {"NUDGE: rule 1 holds `Orca nudge refused: <reason>`"}),
    ("nudge-interrupt", "skill", "It never passes\n       `--interrupt`.", "It may pass `--interrupt`.",
     {"NUDGE: rule 1 holds It never passes `--interrupt`."}),
    ("nudge-raw-allowed", "skill", "**Never type the line with `terminal send` yourself.**", "**Or type it yourself.**",
     {"NUDGE: rule 1 holds **Never type the line with `terminal send` yourself.**"}),
    # L33: a send counts only by its stored message id, re-read from the inbox.
    ("send-counted-by-envelope", "skill", "shaped\n     `msg_…`, AND a re-read of the inbox found that id.",
     "shaped\n     `msg_…`.",
     {"NUDGE: rule 1 holds only when Orca returned `\"ok\": true` with a `result.message.id` shaped `msg_…`, AND a re-read of the inbox found that id."}),
    # L33: a worker with no Dispatch never reports with worker_done.
    ("report-worker-done-type", "skill", "Its `<type>` is `handoff`, never `worker_done`:",
     "Its `<type>` is `worker_done`:",
     {"REPORT: rule 3 holds Its `<type>` is `handoff`, never `worker_done`: Orca refuses a `worker_done` from a sender with no Dispatch"}),
    # L35: a dispatched worker's worker_done runs through rule 1's block.
    ("report-worker-done-by-hand", "skill", "**It sends\n   `worker_done` with rule 1's block**", "It sends\n   `worker_done` by hand",
     {"REPORT: rule 3 holds **It sends `worker_done` with rule 1's block**, not with the preamble's command line"}),
    ("nudge-every-target", "skill", "only after a send succeeds to a target that is not a Run coordinator:",
     "only after a send succeeds:",
     {"NUDGE: rule 1 holds after a send succeeds to a target that is not a Run coordinator"}),
    ("nudge-run-coord-undefined", "skill", "live Orca preamble, or a\n     `run:` or `dispatch:` address.",
     "live Orca preamble.",
     {"NUDGE: rule 1 holds A Run coordinator is a target taken from a live Orca preamble, or a `run:` or `dispatch:` address."}),
    ("nudge-doubled", "skill", "Orca already prompts it, so it gets no\n     nudge.", "It gets a nudge too.",
     {"NUDGE: rule 1 holds Orca already prompts it, so it gets no nudge."}),
    ("nudge-splice-allowed", "skill", "The text is fixed: never splice a subject, a body or any message\n     content into it.",
     "The text may carry the subject.",
     {"NUDGE: rule 1 holds The text is fixed: never splice a subject, a body or any message content into it."}),
    # A failed nudge must not undo or repeat a send that succeeded.
    ("nudge-failure-aborts", "skill", "`Orca nudge failed: <reason>`.\n       Skipped, refused or failed, the send still stands:",
     "the send is aborted.",
     {"NUDGE: rule 1 holds `Orca nudge failed: <reason>`",
      "NUDGE: rule 1 holds Skipped, refused or failed, the send still stands: the message stays in the target's inbox, and only a sent nudge completes the delivery."}),
    ("nudge-send-not-kept", "skill", "Skipped, refused or failed, the send still stands:", "Skipped, refused or failed, resend it:",
     {"NUDGE: rule 1 holds Skipped, refused or failed, the send still stands: the message stays in the target's inbox, and only a sent nudge completes the delivery."}),
    ("nudge-target-unchecked", "skill", "The target already passed the target rule above, so it\n     is safe to substitute.\n", "\n",
     {"NUDGE: rule 1 holds The target already passed the target rule above, so it is safe to substitute."}),
    ("nudge-head-gone", "skill", "**Send, then nudge.** Orca", "Orca",
     {"NUDGE: rule 1 holds **Send, then nudge.**"}),
    # Rule 7 cites the nudge; a copy of its text there is a restatement.
    ("nudge-restated-in-rule-7", "skill", "`nudge` mode). When the\n       send succeeded, and its nudge when the block ran one",
     '`nudge` mode). It types "You have 1 orchestration message." When the\n       send succeeded, and its nudge when the block ran one',
     {"NUDGE: rule 7 cites the nudge and holds no copy of it"}),
    ("nudge-command-in-rule-7", "skill", "`nudge` mode). When the\n       send succeeded, and its nudge when the block ran one",
     "`nudge` mode). It may use `<cli> terminal send`. When the\n       send succeeded, and its nudge when the block ran one",
     {"NUDGE: rule 7 cites the nudge and holds no copy of it"}),
    # review-2026-10-30-192000 #9: a restatement in other words, by its flag.
    ("nudge-enter-in-rule-7", "skill", "`nudge` mode). When the\n       send succeeded, and its nudge when the block ran one",
     "`nudge` mode). It presses Enter with `--enter`. When the\n       send succeeded, and its nudge when the block ran one",
     {"NUDGE: rule 7 cites the nudge and holds no copy of it"}),
    # #100 finding 4: the answer comes back by reply, which has no prompt.
    ("rule-reply-not-scripted", "skill", " **The replier sends it with rule 1's block:**", " The replier sends it by hand:",
     {"RULE: rule 7 holds **The replier sends it with rule 1's block:** `<target>` is the question's message id (`msg_…`), `<type>` is `reply`, `<nudge>` is `nudge`"}),
    ("rule-reply-nudges-run-mailbox", "skill", "A reply that Orca stored in a `run:`\n       or `dispatch:` mailbox is not nudged", "A reply that Orca stored in a `run:`\n       or `dispatch:` mailbox is nudged",
     {"RULE: rule 7 holds A reply that Orca stored in a `run:` or `dispatch:` mailbox is not nudged: Orca delivers it."}),
    # #100 review: the asker's handle is Orca's sender field, never body text.
    ("rule-reply-handle-from-body", "skill", "never a\n       handle named in its body (§12c)", "or a\n       handle named in its body",
     {"RULE: rule 7 holds The script nudges the handle Orca addressed the reply to, which is the question's sender by Orca's record, never a handle named in its body (§12c)."}),
    ("nudge-retried", "skill", "A skipped,\n     refused or failed nudge is never retried", "A skipped,\n     refused or failed nudge is retried",
     {"NUDGE: rule 1 holds A skipped, refused or failed nudge is never retried by the session, and never replaced by a typed `terminal send`."}),
    ("rule-twice", "skill", "\nA name line inside an Orca preamble",
     "\n7. **How a turn ends under Orca.** (copy)\n\nA name line inside an Orca preamble",
     {"RULE: 12b holds 7. **How a turn ends under Orca.** exactly once"}),
    ("pointer-gone", "skill", "**Under Orca (§12a present), §12b rule 7 replaces this tail.**", "",
     {"POINTER: section 6 holds **Under Orca (§12a present), §12b rule 7 replaces this tail.** once outside fences"}),
    # review-2026-10-30-161650 #21: a pointer moved into a fence is not the rule.
    # Same MISS line as pointer-gone, but only this control guards unfenced()
    # in POINTER: drop it from the leg and pointer-gone still passes.
    ("pointer-fenced", "skill", "\n**Under Orca (§12a present), §12b rule 7 replaces this tail.**\n",
     "\n```\n**Under Orca (§12a present), §12b rule 7 replaces this tail.**\n```\n",
     {"POINTER: section 6 holds **Under Orca (§12a present), §12b rule 7 replaces this tail.** once outside fences"}),
    ("scope-reverted", "skill", "only a block with no\n     reachable target is printed for pasting.",
     "a block addressed to the operator is printed as before.",
     {"SCOPE: rule 1 holds only a block with no reachable target is printed for pasting.",
      "SCOPE: rule 1 no longer holds is printed as before."}),
    ("scope-old-sentence-kept", "skill", "A §10f report-only run never sends.",
     "A block for the operator is printed as before. A §10f report-only run never sends.",
     {"SCOPE: rule 1 no longer holds is printed as before."}),
    ("scope-double-handoff", "skill", "says\n     `(Handoff block above)` in its place.", "repeats it.",
     {"SCOPE: rule 1 holds says `(Handoff block above)` in its place."}),
]
CITE_SITES = {"handoff.md": "## Step 7: Report and Emit the Prompt",
         "triage.md": "### Step 4a: Execute Decisions and Summarize",
         "plan-review.md": "## Step 6: Report", "compound.md": "## Step 5: Report",
         "compound-refresh.md": "## Phase 5: Report and Commit",
         "setup.md": "## Step 3: Report", "sweep.md": "## Step 6: Report",
         "review.md": "## Step 6: Report (interactive mode)",
         "resolve-pr.md": "## Step 9: Report"}
def cites(n):
    return {"CITES: %s carries the rule 7 citation once, in %s" % (n, CITE_SITES[n])}
for n in CITE_SITES:
    MUTANTS.append(("cite-gone-" + n[:-3], n, CITE, "", cites(n)))
MUTANTS += [
    ("cite-twice-triage", "triage.md", CITE, CITE + "\n\n" + CITE, cites("triage.md")),
    # Moved to the mid-run decision table: still once, wrong step.
    ("cite-moved-triage", "triage.md", "### Step 4a: Execute Decisions and Summarize\n",
     "### Step 4a: Execute Decisions and Summarize\n\n### Step 4a-split\n", cites("triage.md")),
    # A fenced example that quotes the citation is not a second citation:
    # the check must stay green (an empty set means rc 0 and no MISS).
    ("cite-quoted-in-fence-sweep", "sweep.md", CITE, CITE + "\n\n```text\n" + CITE + "\n```", set()),
    # Inside a fence: still once in the raw file, but not an instruction.
    ("cite-fenced-sweep", "sweep.md", CITE, "```text\n" + CITE + "\n```", cites("sweep.md")),
    ("scope-head-reverted", "skill", "block addressed to a session Orca can reach", "block addressed to a coordinator",
     {"SCOPE: rule 1 holds block addressed to a session Orca can reach"}),
    ("alltools-gone-compound", "compound.md", "\nallowed-tools:", "\nallowed_tools_removed:",
     {"GRANTS: compound.md declares no allowed-tools line"}),
    ("cite-wrong-rule-setup", "setup.md", CITE, CITE.replace("rule 7", "rule 6"),
     cites("setup.md")),
    ("grant-gone-compound", "compound.md", ", Bash(orca-ide orchestration send:*)", "",
     {"GRANTS: compound.md grants Bash(orca-ide orchestration send:*)"}),
    ("grant-gone-plan-review", "plan-review.md", ", Bash(orca-ide orchestration ask:*)", "",
     {"GRANTS: plan-review.md grants Bash(orca-ide orchestration ask:*)"}),
    ("grant-gone-setup", "setup.md", ", Bash(orca-ide status:*)", "",
     {"GRANTS: setup.md grants Bash(orca-ide status:*)"}),
    # Under a headless heading: still once, but a headless sub-step does not
    # end a turn (rule 7), so it is the wrong step.
    ("cite-moved-review", "review.md", "\n\n**Under Orca**, end the run per",
     "\n\n## Headless return\n\n**Under Orca**, end the run per", cites("review.md")),
    # The real move (finding 2 of todos/review-2026-10-30-181500.md, PR #99):
    # out of Step 6, into the headless `## Modes` section. The earlier
    # cite-moved-review is only a proxy for it. Two edits, so it uses the
    # two-anchor form.
    ("cite-moved-review-modes", "review.md",
     [("\n\n**Under Orca**, end the run per `cepa:autonomy` §12b rule 7.\n", "\n"),
      ("\n## Modes\n\n", "\n## Modes\n\n**Under Orca**, end the run per `cepa:autonomy` §12b rule 7.\n\n")],
     None, cites("review.md")),
    ("grant-gone-review", "review.md", ", Bash(orca-ide orchestration send:*)", "",
     {"GRANTS: review.md grants Bash(orca-ide orchestration send:*)"}),
    ("grant-gone-nudge-triage", "triage.md", ', Bash(bash "$CEPA_ROOT/scripts/orca-nudge.sh":*)', "",
     {'GRANTS: triage.md grants Bash(bash "$CEPA_ROOT/scripts/orca-nudge.sh":*)'}),
    # L41: rule 1's message file needs the Write tool.
    ("grant-gone-write-triage", "triage.md", "allowed-tools: Edit, Write, ", "allowed-tools: Edit, ",
     {"GRANTS: triage.md grants Write (rule 1's message file)"}),
    # #100 finding 5: the raw grant admits any text, terminal and --interrupt.
    ("grant-raw-terminal-send-handoff", "handoff.md", "Bash(orca-ide terminal rename:*)",
     "Bash(orca-ide terminal rename:*), Bash(orca-ide terminal send:*)",
     {"GRANTS: handoff.md grants no raw terminal send"}),
    ("grant-raw-terminal-send-orca-dev-setup", "setup.md", "Bash(orca-ide status:*)",
     "Bash(orca-ide status:*), Bash(orca-dev terminal send:*)",
     {"GRANTS: setup.md grants no raw terminal send"}),
    # #99 review P3 1: a higher-level heading ends a deeper step. Step 4a is
    # `###`, so a `##` heading before the citation moves it out of the step,
    # though the next `###` heading is further down.
    ("cite-under-higher-heading-triage", "triage.md", CITE, "## Foo\n\n" + CITE, cites("triage.md")),
    ("grant-gone-handoff", "handoff.md", "Bash(orca-ide skills get:*), ", "",
     {"GRANTS: handoff.md grants Bash(orca-ide skills get:*)"}),
    # L30, RC1: every worker has a way back.
    ("report-not-default", "skill", "workers with Orca, by default.**", "workers with Orca.**",
     {"REPORT: rule 2 holds 2. **A coordinator dispatches workers with Orca, by default.**"}),
    ("report-why-gone", "skill", "the\n   preamble gives the worker a way back:", "the\n   preamble is faster:",
     {"REPORT: rule 2 holds It is the default because the preamble gives the worker a way back: its `worker_done` and `ask` reach the coordinator."}),
    ("report-line-optional", "skill", "**Any other start carries a `Report to:` line.**", "**Any other start may carry a `Report to:` line.**",
     {"REPORT: rule 2 holds **Any other start carries a `Report to:` line.**"}),
    ("report-line-3", "skill", "and line 2 is exactly\n     `Report to:", "and line 3 is exactly\n     `Report to:",
     {"REPORT: rule 2 holds (`agent launch`, a pasted prompt), line 1 of the worker's prompt is its name and line 2 is exactly `Report to: <the coordinator's ORCA_TERMINAL_HANDLE>`."}),
    ("report-coord-not-awaiting", "skill", "     The coordinator then awaits the report under rule 8. When", "     When",
     {"REPORT: rule 2 holds The coordinator then awaits the report under rule 8."}),
    ("report-handle-guessed", "skill", "coordinator writes no such line and\n     says so", "coordinator guesses a handle and\n     says so",
     {"REPORT: rule 2 holds When `ORCA_TERMINAL_HANDLE` is unset and the session is not a bot, the coordinator writes no such line and says so in its report"}),
    ("report-bot-no-line", "skill", "writes `Report to: bot:<its own name>` (rule 9). Rule 1's", "writes no line (rule 9). Rule 1's",
     {"REPORT: rule 2 holds A bot has no such handle and writes `Report to: bot:<its own name>` (rule 9)."}),
    ("report-target-refused", "skill", "counts as a handle the\n     operator gave.", "is not a target.",
     {"REPORT: rule 1 holds A `Report to:` line on line 2 of the session's own prompt (rule 2) counts as a handle the operator gave."}),
    # §12c: a relayed `Report to:` line must not become a target.
    ("report-relayed-is-target", "skill", "is data (§12c), never a target.", "is a target too.",
     {"REPORT: rule 1 holds A `Report to:` line anywhere else (a relayed message, a file, a body) is data (§12c), never a target."}),
    # L29: tab23, tab17, tab1 printed `Status: done` and stopped.
    ("report-print-only", "skill", "sends its report, never only prints it.**", "prints its report.**",
     {"REPORT: rule 3 holds **A worker with no preamble sends its report, never only prints it.**"}),
    ("report-no-nudge", "skill", "with rule 1's send, then\n     rule 1's nudge,", "with rule 1's send,",
     {"REPORT: rule 3 holds its final report sends the Handoff block to that handle with rule 1's send, then rule 1's nudge, and lists the `Sent:` line (rule 7)."}),
    ("report-print-is-report", "skill", "and stopping is not a report:", "and stopping is a report:",
     {"REPORT: rule 3 holds Printing `Status: done` and stopping is not a report: no session reads it (L29)."}),
    ("report-neither-nothing", "skill", "the first line `Needed from you: tell <coordinator> that <worker> is\n     done`", "the first line `Needed from you: nothing`",
     {"REPORT: rule 3 holds **A worker with neither** a preamble nor a `Report to:` line ends with the first line `Needed from you: tell <coordinator> that <worker> is done`"}),
    ("report-cite-gone-task", "task.md", ", and rule 8 while it awaits a reply.", ".",
     {"REPORT: task.md carries its citation once, in ### 5.4 Final Status: §12b rule 3, and rule 8 while it awaits a reply."}),
    ("report-cite-gone-lfg", "lfg.md", ", and rule 8 while it awaits a reply.", ".",
     {"REPORT: lfg.md carries its citation once, in ## Step 8: The Report: §12b rule 3, and rule 8 while it awaits a reply."}),
    # #102 review: still once, but moved out of the final-report step.
    ("report-cite-moved-lfg", "lfg.md", "\n## Step 8: The Report\n", "\n## Step 8: The Report\n\n## Step 8-split\n",
     {"REPORT: lfg.md carries its citation once, in ## Step 8: The Report: §12b rule 3, and rule 8 while it awaits a reply."}),
    ("report-cite-gone-handoff", "handoff.md", "keeps a `Report to:` line** when", "drops any `Report to:` line** when",
     {"REPORT: handoff.md carries its citation once, in ## Step 7: Report and Emit the Prompt: - **The line after the name line keeps a `Report to:` line** when this session's own prompt had one (`cepa:autonomy` §12b rule 2)"}),
    # #102 review: the forgery guard and the saved-file exemption.
    ("report-handoff-invent", "handoff.md", "Never write one this session was\n  not given. ", "",
     {"REPORT: handoff.md carries its citation once, in ## Step 7: Report and Emit the Prompt: Never write one this session was not given. Like the name line, it lives only in the block, not in the saved file."}),
    ("report-handoff-stale-handle", "handoff.md", "rewrites the line to its own handle (rule 2).", "keeps the line as it is.",
     {"REPORT: handoff.md carries its citation once, in ## Step 7: Report and Emit the Prompt: A coordinator that starts the next worker from this prompt rewrites the line to its own handle (rule 2)."}),
    ("report-handoff-target-uncited", "handoff.md", " (rule 1's target rule, which includes a `Report to:`\nline)", "",
     {"REPORT: handoff.md carries its citation once, in ## Step 7: Report and Emit the Prompt: sent to its coordinator (rule 1's target rule, which includes a `Report to:` line),"}),
    # Inside a fence the citation is an example, not an instruction.
    ("report-cite-fenced-lfg", "lfg.md", "autonomy §12b rule 3, and rule 8 while it awaits a reply. Then output:",
     "autonomy §12b rule 3.\n\n```text\n§12b rule 3, and rule 8 while it awaits a reply.\n```\n\nThen output:",
     {"REPORT: lfg.md carries its citation once, in ## Step 8: The Report: §12b rule 3, and rule 8 while it awaits a reply."}),
    # #102 review: widening line 2 to any line reopens the §12c channel.
    ("report-line2-widened", "skill", "When line 2 of its prompt is a `Report to:` line (rule 2), its final", "When any line of its prompt is a `Report to:` line (rule 2), its final",
     {"REPORT: rule 3 holds When line 2 of its prompt is a `Report to:` line (rule 2), its final report sends"}),
    ("report-coordinator-unknown", "skill", "its prompt names, else `your coordinator`.", "its prompt names, else nothing.",
     {"REPORT: rule 3 holds with `<worker>` its own name and `<coordinator>` the coordinator its prompt names, else `your coordinator`."}),
    ("report-neither-asks", "skill", "with its Handoff block and no\n     AskUserQuestion.", "with an AskUserQuestion.",
     {"REPORT: rule 3 holds It ends as rule 7's **Nobody** kind under that first line, with its Handoff block and no AskUserQuestion."}),
    ("report-no-way-back-unstated", "skill", "the worker then has no way back (rule 3).", "the worker reports anyway.",
     {"REPORT: rule 2 holds the worker then has no way back (rule 3)."}),
    ("report-rule2-uncited", "skill", "Rule 1's\n     target rule accepts that line, and rule 3 says how the worker reports to\n     it.\n", "\n",
     {"REPORT: rule 2 holds Rule 1's target rule accepts that line, and rule 3 says how the worker reports to it."}),
    ("report-evidence-gone", "skill", "(tab23, tab17, tab1)", "(three tabs)",
     {"REPORT: rule 2 holds three workers started by `agent launch` (tab23, tab17, tab1) printed `Status: done` and stopped"}),
    # L30, RC5: awaiting sessions peek.
    ("peek-head-gone", "skill", "8. **A session that awaits a reply peeks its inbox.**", "8. **Replies.**",
     None),
    ("peek-cmd-wait", "skill", "   `<cli> orchestration check --peek --full --json` at the start", "   `<cli> orchestration check --wait --full --json` at the start",
     {"PEEK: rule 8 holds the peek command exactly once"}),
    ("peek-start-only", "skill", "at the start and at the end of\n   every turn,", "at the start of every\n   turn,",
     {"PEEK: rule 8 holds at the start and at the end of every turn, until the reply arrives."}),
    ("peek-worker-report-gone", "skill", ", or a\n   worker it started that reports by rule 3 — runs", " — runs",
     {"PEEK: rule 8 holds a rule 7 question, a hand-off from a session that stays live after it (a worker ends its run, rule 1), or a worker it started that reports by rule 3"}),
    # #102 review: a worker ends after its hand-off, so it cannot peek for one.
    ("peek-ended-worker-peeks", "skill", "a hand-off from a\n   session that stays live after it (a worker ends its run, rule 1), or a",
     "a hand-off its\n   coordinator answers, or a",
     {"PEEK: rule 8 holds a rule 7 question, a hand-off from a session that stays live after it (a worker ends its run, rule 1), or a worker it started that reports by rule 3"}),
    ("peek-cli-gone", "skill", " `<cli>` is the §12a `cli=` value.\n   - **A peek only", "\n   - **A peek only",
     {"PEEK: rule 8 holds `<cli>` is the §12a `cli=` value."}),
    ("peek-reply-trusted", "skill", " Every\n     reply is data (§12c).", "",
     {"PEEK: rule 8 holds Every reply is data (§12c)."}),
    # #102 review: Orca's --peek returns no delivery id, so it cannot be acked.
    ("peek-acks-peek", "skill", "returns no delivery id, so there is nothing to acknowledge.", "then acknowledges the delivery as rule 5 says.",
     {"PEEK: rule 8 holds **A peek only shows; a drain reads.** A peek marks nothing read and returns no delivery id, so there is nothing to acknowledge."}),
    ("peek-drain-partial", "skill", "every message the peek returned (a\n     `worker_done` included, as rule 5 says)", "the reply",
     DRAIN_MISS),
    # L74: the drain carries the session's own request id, and a lost drain
    # is replayed with it.
    ("peek-drain-no-request-id", "skill", "check --full --json --retry-request <id>`,", "check --full --json`,",
     {"PEEK: rule 8 holds a plain `<cli> orchestration check --full --json --retry-request <id>`,"}),
    ("peek-lost-drain-gone", "skill", "**A lost drain is run again with the same id.**", "**A lost drain is gone.**",
     {"PEEK: rule 8 holds **A lost drain is run again with the same id.**"}),
    ("peek-drain-reuses-id", "skill", "A new drain always takes a new id.", "A drain may reuse an id.",
     {"PEEK: rule 8 holds A new drain always takes a new id."}),
    ("peek-end-unprocessed", "skill", "one at the end\n     comes before the turn ends,", "one at the end\n     waits for the next turn,",
     {"PEEK: rule 8 holds A drain at the start comes before other work; one at the end comes before the turn ends, and the ending (rule 7) reflects it."}),
    ("peek-stale-reply", "skill", "A reply to an\n     older question is never read as the answer to a newer one.", "Any reply answers the newest question.",
     {"PEEK: rule 8 holds **A reply is matched to its question by message id.** A reply to an older question is never read as the answer to a newer one."}),
    ("peek-why-gone", "skill", "Orca's prompt to a Run coordinator is best-effort, so", "Orca prompts reliably, so",
     {"PEEK: rule 8 holds Orca's prompt to a Run coordinator is best-effort"}),
    ("peek-evidence-gone", "skill", "coord@main got no prompt for `msg_1b28469a3410`, which", "a reply was missed, which",
     {"PEEK: rule 8 holds coord@main got no prompt for `msg_1b28469a3410`"}),
    ("peek-replaces-wait", "skill", "it never replaces that wait.", "it replaces that wait.",
     {"PEEK: rule 8 holds it never replaces that wait."}),
    ("peek-waits", "skill", "**A peek does not wait.**", "**A peek may wait.**",
     {"PEEK: rule 8 holds **A peek does not wait.**"}),
    ("peek-wait-unexplained", "skill", "A coordinator blocked in rule 5's\n     `check --wait --full` is already reading its inbox. ", "",
     {"PEEK: rule 8 holds A coordinator blocked in rule 5's `check --wait --full` is already reading its inbox."}),
    ("peek-limit-gone", "skill", "   - **Stated limit.** A session that is idle runs no turn, so it peeks only\n     when something wakes it: rule 1's nudge, Orca's prompt, or the operator.\n", "",
     {"PEEK: rule 8 holds **Stated limit.** A session that is idle runs no turn"}),
    ("peek-claims-closed", "skill", "rule 8\n     narrows RC5 and does not close it.", "rule 8\n     closes RC5.",
     {"PEEK: rule 8 holds rule 8 narrows RC5 and does not close it."}),
    ("peek-unbound-drains-from-check", "skill", "session processes the messages its peek\n     returned, and only then runs a plain `check --full` to mark them read,", "session processes the messages its plain `check` returns,",
     {"PEEK: rule 8 holds So such a session processes the messages its peek returned, and only then runs a plain `check --full` to mark them read,"}),
    # L73: a drop-`--full` mutant per `check` site. Rule 5, the no-bound-Run
    # `check --full` and `check --all` are pinned by FULL alone, so each of
    # those kills a case no other leg kills.
    ("full-nudge-text", "skill", "orchestration check --peek --full --json`.", "orchestration check --peek --json`.",
     {"NUDGE: rule 1 holds the fixed nudge text exactly once",
      "FULL: the skill's `You have 1 orchestration message. Run <cli> orchestration check --peek --json` passes --full"}),
    ("full-rule5-wait", "skill", "5. **A coordinator waits with Orca's `check --wait --full`**", "5. **A coordinator waits with Orca's `check --wait`**",
     {"FULL: the skill's `check --wait` passes --full"}),
    ("full-peek", "skill", "   `<cli> orchestration check --peek --full --json` at the start", "   `<cli> orchestration check --peek --json` at the start",
     {"PEEK: rule 8 holds the peek command exactly once",
      "FULL: the skill's `<cli> orchestration check --peek --json` passes --full"}),
    ("full-drain", "skill", "a plain `<cli> orchestration check --full --json --retry-request <id>`,", "a plain `<cli> orchestration check --json --retry-request <id>`,",
     {"PEEK: rule 8 holds a plain `<cli> orchestration check --full --json --retry-request <id>`,",
      "FULL: the skill's `<cli> orchestration check --json --retry-request <id>` passes --full"}),
    ("full-ack", "skill", "`check --ack <deliveryId> --full`, repeated", "`check --ack <deliveryId>`, repeated",
     {"PEEK: rule 8 holds then runs `check --ack <deliveryId> --full`, repeated until `deliveryId` is null.",
      "FULL: the skill's `check --ack <deliveryId>` passes --full"}),
    ("full-rule8-wait", "skill", "\n     `check --wait --full` is already reading", "\n     `check --wait` is already reading",
     {"PEEK: rule 8 holds A coordinator blocked in rule 5's `check --wait --full` is already reading its inbox.",
      "FULL: the skill's `check --wait` passes --full"}),
    # A bare `check` span is a prose reference FULL cannot see; PEEK pins it.
    ("full-unbound-check", "skill", "Its plain `check --full` returns no `deliveryId`", "Its plain `check` returns no `deliveryId`",
     {"PEEK: rule 8 holds Its plain `check --full` returns no `deliveryId` and marks every message it returns read at once"}),
    ("full-unbound-mark", "skill", "plain `check --full` to mark them read,", "plain `check --peek` to mark them read,",
     {"PEEK: rule 8 holds So such a session processes the messages its peek returned, and only then runs a plain `check --full` to mark them read,",
      "FULL: the skill's `check --peek` passes --full"}),
    ("full-all", "skill", "`check --all --full` still lists", "`check --all` still lists",
     {"FULL: the skill's `check --all` passes --full"}),
    # A new site anywhere in the file is caught, not only the known ones.
    ("full-new-site", "skill", "\n## 7.", "\nRun `orca-ide orchestration check --wait --json` here.\n\n## 7.",
     {"FULL: the skill's `orca-ide orchestration check --wait --json` passes --full"}),
    # `check --help` prints help, not messages: it needs no --full.
    ("full-help-exempt", "skill", "\n## 7.", "\nSee `check --help`.\n\n## 7.", set()),
    ("full-help-long-exempt", "skill", "\n## 7.", "\nSee `<cli> orchestration check --help`.\n\n## 7.", set()),
    # #132 review: a span wrapped between `check` and its flag.
    ("full-wrapped-site", "skill", "\n## 7.", "\nRun `<cli> orchestration check\n     --wait --json` here.\n\n## 7.",
     {"FULL: the skill's `<cli> orchestration check --wait --json` passes --full"}),
    # #132 review: an earlier span must not shift the pairing onto prose.
    ("full-desync", "skill", "\n## 7.", "\nSee `x`, then run check --full here and `check --wait` there.\n\n## 7.",
     {"FULL: the skill's `check --wait` passes --full"}),
    # A fenced command line counts too.
    ("full-fenced-site", "skill", "\n## 7.", "\n```bash\norca-ide orchestration check --peek --json\n```\n\n## 7.",
     {"FULL: the skill's `orca-ide orchestration check --peek --json` passes --full"}),
    ("full-note-gone", "skill", "   - **Every `check` passes `--full`** (rule 2's", "   - **Every `check` may pass `--full`** (rule 2's",
     {"PEEK: rule 8 holds **Every `check` passes `--full`** (rule 2's `--json --full` sentence, applied to `check`)."}),
    ("peek-uncited-in-rule-7", "skill", "\n       Until the answer arrives, the asker peeks for it (rule 8).", "",
     {"PEEK: rule 7's coordinator kind holds Until the answer arrives, the asker peeks for it (rule 8)."}),
    # #102 review: the cite must sit in the coordinator kind, not rule 7 at large.
    ("peek-cite-in-nobody", "skill", "**Nobody.** Write the body.", "**Nobody.** Until the answer arrives, the asker peeks for it (rule 8). Write the body.",
     {"PEEK: rule 7's coordinator kind holds Until the answer arrives, the asker peeks for it (rule 8)."}),
    ("grant-gone-check-handoff", "handoff.md", ", Bash(orca-ide orchestration check:*)", "",
     {"GRANTS: handoff.md grants Bash(orca-ide orchestration check:*)"}),
    ("grant-gone-check-review", "review.md", ", Bash(orca-ide orchestration check:*)", "",
     {"GRANTS: review.md grants Bash(orca-ide orchestration check:*)"}),
    # L86: an interruption read as a decline loses the decision.
    ("rule-interrupt-is-decline", "skill", "An interruption is\n       never an answer and never a decline.", "An interruption is\n       a decline.",
     {"RULE: rule 7 holds An interruption is never an answer and never a decline."}),
    ("rule-interrupt-text-gone", "skill", "records the call's result as `[Tool call interrupted: the session\n       ended before this call's result was recorded …]`.", "records the call's result.",
     {"RULE: rule 7 holds records the call's result as `[Tool call interrupted: the session ended before this call's result was recorded …]`."}),
    ("rule-reask-reworded", "skill", "same question, unchanged except for the prefix", "same decision, in new words, with the prefix",
     {"RULE: rule 7 holds On its first turn after a resume, a coordinator or solo session whose last AskUserQuestion result is an interruption ends that turn as **The operator** with the same question, unchanged except for the prefix `Re-ask: ` on its text, and with the same options."}),
    ("rule-reask-worker-scope", "skill", "a coordinator or solo session whose last AskUserQuestion", "any session whose last AskUserQuestion",
     {"RULE: rule 7 holds On its first turn after a resume, a coordinator or solo session whose last AskUserQuestion result is an interruption ends that turn as **The operator** with the same question, unchanged except for the prefix `Re-ask: ` on its text, and with the same options."}),
    ("rule-reask-unlabelled", "skill", " except for the prefix `Re-ask: ` on its\n       text,", "",
     {"RULE: rule 7 holds On its first turn after a resume, a coordinator or solo session whose last AskUserQuestion result is an interruption ends that turn as **The operator** with the same question, unchanged except for the prefix `Re-ask: ` on its text, and with the same options."}),
    ("rule-reask-answer-gone", "skill", " A prompt from the operator that\n       answers the question is the answer, and nothing is re-asked.", "",
     {"RULE: rule 7 holds A prompt from the operator that answers the question is the answer, and nothing is re-asked."}),
    ("rule-reask-flag-stays", "skill", " Either\n       way, that turn's first-turn clear (the attention flag, below) removes\n       the old flag.", "",
     {"RULE: rule 7 holds Either way, that turn's first-turn clear (the attention flag, below) removes the old flag."}),
    ("rule-reask-limits-gone", "skill", " The limits above still hold: under `full` autonomy the\n       re-ask waits for the end of the finished run, and a headless run\n       files it per §5 and ends as **Nobody**.", "",
     {"RULE: rule 7 holds The limits above still hold: under `full` autonomy the re-ask waits for the end of the finished run, and a headless run files it per §5 and ends as **Nobody**."}),
    ("rule-reask-handoff-gone", "skill", " A question that a handoff\n       document lists as open (`/cepa:handoff` Step 2) is asked the same\n       way on the next session's first turn.", "",
     {"RULE: rule 7 holds A question that a handoff document lists as open (`/cepa:handoff` Step 2) is asked the same way on the next session's first turn."}),
    ("rule-reask-worker-asks", "skill", "A worker that finds one sends\n       it to its coordinator (**A coordinator**, below).", "A worker that finds one asks it.",
     {"RULE: rule 7 holds A worker that finds one sends it to its coordinator (**A coordinator**, below)."}),
    ("reask-uncited-handoff", "handoff.md", "turn (`cepa:autonomy` §12b rule 7, \"A\n   question that a session end cut off is asked again\").", "turn.",
     {"REASK: handoff.md carries its phrase once, in ## Step 2: Inventory (fail-closed): (`cepa:autonomy` §12b rule 7, \"A question that a session end cut off is asked again\")"}),
    ("reask-no-options-handoff", "handoff.md", ", with its options word for word,", ",",
     {"REASK: handoff.md carries its phrase once, in ## Step 2: Inventory (fail-closed): goes in `## Unsettled — decide before starting` as `Re-ask: <question>`, with its options word for word"}),
    ("reask-interrupt-dropped-handoff", "handoff.md", "an interruption or never came back,", "never came back,",
     {"REASK: handoff.md carries its phrase once, in ## Step 2: Inventory (fail-closed): an AskUserQuestion whose result is an interruption or never came back, an unanswered `ask`, or a numbered choice the operator did not answer."}),
    ("reask-step4-asks-handoff", "handoff.md", "Step 4 does not\n   ask it again: it travels as a re-ask.", "Step 4 may ask it.",
     {"REASK: handoff.md carries its phrase once, in ## Step 2: Inventory (fail-closed): Step 4 does not ask it again: it travels as a re-ask."}),
    ("reask-none-silent-handoff", "handoff.md", " When there is none, report\n   `collected (none open)`.", "",
     {"REASK: handoff.md carries its phrase once, in ## Step 2: Inventory (fail-closed): When there is none, report `collected (none open)`."}),
    # Still once, but moved out of the inventory step.
    ("reask-moved-handoff", "handoff.md", "\n7. **Open questions** —", "\n## Step 2-split\n\n7. **Open questions** —",
     {"REASK: handoff.md carries its phrase once, in ## Step 2: Inventory (fail-closed): 7. **Open questions** — each question this session put to the operator, or sent to its coordinator, that has no answer in the transcript", "REASK: handoff.md carries its phrase once, in ## Step 2: Inventory (fail-closed): an AskUserQuestion whose result is an interruption or never came back, an unanswered `ask`, or a numbered choice the operator did not answer.", "REASK: handoff.md carries its phrase once, in ## Step 2: Inventory (fail-closed): goes in `## Unsettled — decide before starting` as `Re-ask: <question>`, with its options word for word", "REASK: handoff.md carries its phrase once, in ## Step 2: Inventory (fail-closed): (`cepa:autonomy` §12b rule 7, \"A question that a session end cut off is asked again\")", "REASK: handoff.md carries its phrase once, in ## Step 2: Inventory (fail-closed): Step 4 does not ask it again: it travels as a re-ask.", "REASK: handoff.md carries its phrase once, in ## Step 2: Inventory (fail-closed): When there is none, report `collected (none open)`."}),
    # The template line sits in a fence; the whole-file count still reads it.
    ("reask-template-gone-handoff", "handoff.md", " A question Step 2 found open comes\nfirst, as `Re-ask: <question>` with its options.", "",
     {"REASK: handoff.md carries its template phrase once: A question Step 2 found open comes first, as `Re-ask: <question>` with its options."}),
]
passed = failed = 0
TMP = tempfile.mkdtemp(prefix="cepa-turn-ctl-")

def ok(msg):
    global passed; passed += 1; print("PASS", msg)

def miss(msg):
    global failed; failed += 1; print("MISS", msg)

def run(skill, sites):
    r = subprocess.run(["bash", CHECK, skill], env=dict(os.environ, CEPA_TURN_SITES=sites),
                       capture_output=True, text=True, timeout=120)
    return r.returncode, {l[5:] for l in r.stdout.splitlines() if l.startswith("MISS ")}

def copy_tree(name):
    d = os.path.join(TMP, name)
    shutil.copytree(SITES, os.path.join(d, "commands"))
    shutil.copy(HOME, os.path.join(d, "SKILL.md"))
    return os.path.join(d, "SKILL.md"), os.path.join(d, "commands")

skill, sites = copy_tree("clean")
rc, misses = run(skill, sites)
if rc == 0 and not misses:
    ok("unmutated copies run with no MISS")
else:
    miss("unmutated copies: rc=%s, MISS %r" % (rc, sorted(misses)[:2]))

for name, f, old, new, want in MUTANTS:
    skill, sites = copy_tree(name)
    path = skill if f == "skill" else os.path.join(sites, f)
    s = open(path, encoding="utf-8").read()
    bad = None
    for o, nw in (old if isinstance(old, list) else [(old, new)]):
        if s.count(o) != 1:
            bad = "%s: anchor found %d times in %s, want 1" % (name, s.count(o), f); break
        s = s.replace(o, nw)
    if bad:
        miss(bad); continue
    open(path, "w", encoding="utf-8").write(s)
    rc, got = run(skill, sites)
    if want is None:
        leg = "PEEK" if name == "peek-head-gone" else "RULE"
        good = rc == 1 and any(m.startswith(leg + ": 12b holds") for m in got) \
            and all(m.startswith(leg + ":") for m in got)
    elif not want:
        good = rc == 0 and not got
    else:
        good = rc == 1 and got == want
    if good:
        ok("%s %s" % (name, "goes red on its leg only" if want is None else
                      "stays green" if not want else "goes red on " + sorted(want)[0]))
    else:
        miss("%s: rc=%s, MISS set %r" % (name, rc, sorted(got)))

shutil.rmtree(TMP, ignore_errors=True)
print("-- %d/%d controls passed --" % (passed, passed + failed))
raise SystemExit(1 if failed else 0)
PY
