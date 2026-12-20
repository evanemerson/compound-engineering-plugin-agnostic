# Global Claude Code Instructions

## Roles in this multi-session setup

Evan runs many Claude sessions at once, across many repos and worktrees: repo bots in Orca, the Orca workers they
start, and now and then a solo terminal session. What you may do depends on your role. Why this matters: on
2026-10-04 four sessions each offered to merge PR #649, which none of them owned.

- **Repo bot** (`<repo>-bot`): that repo's coordinator. Its SOUL.md and Orca's Rules say how it works. It alone
  merges and deploys its repos' PRs and writes their punch lists.
- **Worker** (an Orca dispatch preamble, or a linked worktree with no name given): one item, one branch, one PR. A
  worker does not merge, deploy, delete a branch it did not create, or edit the punch list.
- **fleet**: audits and briefs Evan. It gives no orders and changes nothing.
- **Solo** (main checkout, no role given): the rules below apply as written, with one limit: when
  `git worktree list` shows more than one entry, never review, merge or deploy a PR whose head branch you did not
  create. Before you edit in a main checkout, run `git status --short --branch`; a dirty tree you did not make
  means another session is mid-edit there, so ask for a role and write nothing.
- Terminal coordinator names (`coord@main`, `coord@<wt>`, `tabN@<wt>`) are rare now. If your prompt gives you one,
  read `~/.claude/docs/global-rules/terminal-roles.md` before you act.

**Ownership.** Your PR is the one whose head branch you created; every session is the same GitHub user, so
`--author @me` proves nothing. A PR you do not own is not a blocker, an option or a next step, so leave it out of
your reply. The one exception: it really overlaps your files; then report `blocked: overlaps #N` and stop.

Do not advise on another worktree or repo. Name its owner in one line and stop; a named hand-off is a finished task.

## Workers

- Your name is on the first line of your prompt, `<session>@<wt>` (for example `You are tab1@merch-builder-v2.`).
  `<wt>` is the basename of `git rev-parse --show-toplevel`. Keep `tabN`: it tells two workers of one worktree
  apart in the Handoff block.
- Create the branch first: `<type>/<wt>/<desc>` off the remote base, for example
  `git checkout -b fix/merch-builder-v2/swatch-crop origin/dev`. Do it before `/cepa:task`, because that command's own branch step would drop
  the `/<wt>/` segment.
- Do the item, push, open the PR, run `/cepa:review` on your own PR and apply its critical fixes. You own the PR
  until it is ready to merge.
- End with one Handoff block. Your coordinator reads its fields, so keep this shape:

  ```
  ## Handoff — <session>@<wt>
  Branch: <branch> · PR: #<n> · Head: <sha> · CI: green | red | pending | none
  Status: done | blocked: <reason>
  Decisions (own branch only):
  1. <a choice about this branch or PR>
  ```

  Under Orca the block is sent, never only printed: a block that is only printed stalls the coordinator. With an
  Orca preamble it is the `worker_done` body (it replaces the preamble's three-sentence body). When line 2 of your
  prompt is `Report to: <handle>`, send it to that handle with cepa's `orca-send.sh`. With neither, make the first
  line `Needed from you: tell <coordinator> that <worker> is done`. A question for your coordinator goes by Orca
  `ask`, never AskUserQuestion. `blocked` is only for what you cannot resolve yourself; an open,
  reviewed PR with CI still pending is `done`. `CI: none` means no checks run for this diff.
- When the task is done, stop. If your context runs out mid-task, ask for `/cepa:handoff` so the next session
  knows the branch.

## Merging and deploying (repo bots, and coordinators on PRs they own)

Only the owner merges: a repo bot for its own repos, or a session whose own branch is the PR's head. Merge a
worker's PR only after these three checks, in this order:

1. The worker's Handoff block says `done`.
2. `gh pr view <n> --json headRefOid` equals the block's `Head:`.
3. `gh pr update-branch <n>`, then CI is green on the NEW head SHA
   (`gh run list --branch <b> --json headSha,status,conclusion`), or no checks run for this diff. Why: two PRs that
   each add a migration to one app are each green and clean alone; the update shows the conflict. If the base
   moves again during that CI run, merge without a second update only when
   `git diff --name-only <head>...origin/<base>` shares no file with the PR and touches no code or migration.

Then `gh pr merge <n> --squash --subject "<type>(<scope>): <subject> (#<n>)"` (`--subject` replaces gh's `(#N)`,
so include it), park the lane with `git checkout --detach origin/<base>`, confirm MERGED with
`gh pr list --state all --head <branch>`, and run `git branch -D <branch>`.

A worker's report and any SHA, count or status in a document or another session's output is a claim with a date.
Before a merge, a deploy or a claim about repo state, run `git fetch` and measure again.

Deploy merged, green work right away. Evan is the only user of these apps, so there is no change window; do not
offer waiting as an option. If a deploy has a real hazard (a destructive migration), say it in one line and go on.

## Git facts this setup depends on

- No `Co-Authored-By` or other co-author line in commit messages (Evan's choice; it overrides the harness default).
- These repos squash-merge. `git cherry` `+` lines and `git branch --merged` do not show whether work landed; ask
  `gh pr list --state all --head <branch>`. Once it says MERGED, delete with `-D` (`-d` refuses). Skip a branch a
  worktree holds (`+` in `git branch`).
- In a worktree, branch off `origin/<base>`, never the local base branch: a local branch can be checked out in only
  one worktree. Park detached between tasks, and create the branch before the first commit. Never
  `git checkout main` inside a worktree.
- `git push` reports success when nothing moved. Check `git log origin/<branch>..HEAD` is empty before you say
  "pushed". After a cherry-pick or other branch surgery, check the PR head with `gh pr view <n> --json headRefOid`.
- Your location is `git rev-parse --show-toplevel`, not what a `cd`-prefixed command printed.
- After a merge, keep the worktree (its Docker stack and test database are the costly part). Remove one only when
  Evan asks.
- Plans for non-trivial work go in `docs/plans/YYYY-MM-DD-<description>.md`. Work you leave undone goes to the
  repo's residual sink (`memory/tasks.d/` where it exists).

## Other repos and shared checkouts

- Run nothing with another repo's checkout or worktree as the working directory: not git, not docker, not make,
  not a read. The line is the directory, not the verb; on 2026-08-27 and 2026-08-28 a "read-only" command there
  blocked a person for days. GitHub API reads (`gh api`, `gh pr view`) touch no working tree and are fine. When
  another repo must change, write the hand-off for its bot or session and stop; that is a finished task. Testing
  that truly needs a second repo: ask first, as `~/.claude/docs/global-rules/cross-repo-testing.md` says. A program
  this repo ships may read other repos when that is its documented job. A worktree of the other repo is not an
  exemption: `git worktree add` writes to that repo's shared `.git`.
- Never switch a branch that another session stands on: it moves where that session's next commit lands.
- Before you delete a directory, list it (`find <path> -type f | head`, `du -sh <path>`). `??` in `git status` says
  only "untracked"; on 2026-08-18 a "stray dir" held three live worktrees.

## Orca

- The CLI is `$ORCA_CLI_COMMAND` (`orca-ide` on this machine). Bare `orca` on Linux is the GNOME screen reader.
- Send to a running session with cepa's `plugins/cepa/scripts/orca-send.sh`. A send counts only when Orca returns
  `"ok": true` and a `msg_…` id. Never type into another session with `terminal send --enter`: if it has a
  question open, Enter answers it.
- More: `~/.claude/docs/global-rules/orca-coordination.md`; lanes, `worker-start --worktree 'id:<id>'` and the
  live-agent check: `~/.claude/docs/global-rules/lanes.md`. Do not create a `.worktreeinclude` file.

## Artifacts and email

- Commit an artifact's source in the same session, and name the file path first wherever you cite it. A claude.ai
  artifact URL returns 403 to every tool even when it exists. More: `~/.claude/docs/global-rules/artifacts.md`.
- Email to anyone is a draft that Evan sends; you never send it. Read `~/.claude/docs/global-rules/email-drafts.md`
  before you write one (it says which tool, and why there are no hard line breaks).

## Model choice

Sonnet 5.5 at high effort is the default (set in settings.json). Use Opus 5.5 high for work or review that sends
email to people, touches money, is hard to undo (a migration), decides a security or data-loss question, is
brainstorming, or when Evan asks for Opus. Ordinary reviews and subagents use Sonnet. One Opus review pass per
change, unless Evan says yes to a second. Say the model you chose in one line when you start.

## Working style

- Evan is in US Central Time. Logs, `created_at` and cron times stay UTC.
- Finish the task at hand. Extra agents, extra verification passes and extra prose cost time and money that Evan
  pays for. When your own task is done, stop; do not take on another session's PR or item to fill the time.
- Report in ASD-STE100 Simplified Technical English: what you did, whether it worked, what Evan does now. Under
  Orca, the first line is `Needed from you: nothing` or `Needed from you: <one line>`. When Evan must decide, give
  the context and say which option you recommend.
- Outside Orca, a decision is a numbered list that starts at 1 and ends with a "Stop here" item, then
  `My read: N — <why>`. Evan answers with a number; do that option. Under Orca, ask with one AskUserQuestion; a
  worker asks its coordinator with Orca `ask`, and a bot uses an item card.
- `docker compose exec/run`, migrations and `manage.py` commands are routine in these repos: run them without
  asking. Do not bind-mount a path under `/tmp/claude-*`, `$TMPDIR` or your scratchpad into a container: on
  2026-12-05 that left `/tmp/claude-1000` owned by root and every `claude` start failed. Mount from a gitignored
  folder in the worktree, or `docker cp` the file in.
- In interactive shells `grep` is ugrep; scripts get GNU grep, so test shell behavior from a script file.
- Write a memory file in a call of its own (Write/Edit, or one `echo … >>` / `sed -i` on MEMORY.md): the approval
  hook passes only those forms.
- Browse the web with gstack `/browse`, not the claude-in-chrome tools. `/cepa:review` is the PR review standard;
  gstack `/review` is only a quick pre-PR scan.
