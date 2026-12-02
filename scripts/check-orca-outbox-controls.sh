#!/usr/bin/env bash
# Controls for scripts/check-orca-outbox.sh. Each mutant is one substitution
# in a temp copy of plugins/cepa/scripts/orca-send.sh (SEND), orca-health.sh
# (HEALTH), orca-outbox.sh (OUTBOX) or the autonomy skill whose rule 8 drain
# block the BLOCK leg runs (SKILL). It must turn the check red with EXACTLY
# the MISS cases named beside it, so each mutant shows which case catches it
# and that no other case does. The unmutated copies must run with no MISS
# line, or every red below proves nothing. A mutant whose anchor text is not
# found exactly once is a MISS, never a skip: the shipped file changed shape
# and the mutant needs re-reading.
#
# Every leg of the check (TARGET, WRITE, RESOLVE, PRUNE, HEALTH, DRAIN,
# BLOCK) has at least one mutant here that only its own cases kill; the last
# controls assert that, so a new leg that also kills an old leg's only mutant
# shows.
#
# Also: every reason the new code adds to orca-health.sh's REASONS has a
# mutant that removes it, killed by a case that shows that reason (plan
# review #23).
#
# STATED LIMITS: a mutant is one substitution; two compensating edits are not
# modeled. The controls prove each named case can fail, not that the case
# list is complete. The `-O` owner checks have no mutant (one user only).
# The drain's S_ISREG test has no mutant: a symlink's own mode (lstat) is
# never 600, so the mode test refuses it first and that mutant stays green.
set -u
cd "$(dirname "$0")/.." || { echo "MISS cannot enter repo root"; exit 1; }

python3 - <<'PY'
import concurrent.futures, os, re, shutil, subprocess, sys, tempfile

FILES = {"SEND": "plugins/cepa/scripts/orca-send.sh", "HEALTH": "plugins/cepa/scripts/orca-health.sh",
         "OUTBOX": "plugins/cepa/scripts/orca-outbox.sh", "SKILL": "plugins/cepa/skills/autonomy/SKILL.md"}
ORDER = ["SEND", "HEALTH", "OUTBOX", "SKILL"]
CHECK = "scripts/check-orca-outbox.sh"
LEGS = ["TARGET", "WRITE", "RESOLVE", "PRUNE", "HEALTH", "DRAIN", "BOT", "BLOCK"]

SENDS = ["RESOLVE one live coord@main is sent to and moved to delivered",
         "RESOLVE objective with nothing after the name matches",
         "RESOLVE one handle in two Runs is one handle", "RESOLVE a match on a later page is found"]
# (file, name, old, new, exact MISS case set)
MUTANTS = [
    # TARGET
    ("SEND", "slug-unchecked", ' && [ "$(cepa_send_slug "$cepa_send_coord")" = "$cepa_send_coord" ]; then', '; then',
     {"TARGET leading dash is refused and kept in _invalid", "TARGET double dash is refused and kept in _invalid"}),
    ("SEND", "escalation-coord-ok", '[[ $cepa_send_target != coord:* ]] || refuse "an escalation',
     '[[ $cepa_send_target != nothing* ]] || refuse "an escalation',
     {"TARGET escalation refuses a coord address and keeps it as refused"}),
    ("SEND", "outbox-for-every-target", 'if [[ ${cepa_send_f_target-} == coord:* ]]; then',
     'if [[ ${cepa_send_f_target-} == * ]]; then', {"TARGET a term_ target writes no outbox copy"}),
    # WRITE
    ("SEND", "file-mode-644", '&& chmod 600 "$tmp" 2>/dev/null', '&& chmod 644 "$tmp" 2>/dev/null',
     {"WRITE file 600, directories 700"}),
    ("SEND", "header-extra-line", '"type=$typ" "session=$sess" "---"', '"type=$typ" "session=$sess" "x=1" "---"',
     {"WRITE header is exact and the message is verbatim"}),
    ("SEND", "symlink-root-ok", '[ -d "$root" ] && [ ! -L "$root" ] && [ -O "$root" ]', '[ -d "$root" ] && [ -O "$root" ]',
     {"WRITE a symlinked outbox root is refused", "WRITE a symlinked outbox root says the text is lost"}),
    ("SEND", "relative-root-ok", '[[ $root == /* ]] || cepa_send_obox_refuse "the outbox directory is not an absolute path"',
     '[[ $root == * ]] || cepa_send_obox_refuse "the outbox directory is not an absolute path"',
     {"WRITE a relative outbox root is refused", "WRITE a refused outbox write says the text is lost"}),
    ("SEND", "refused-not-moved", '"${cepa_send_obox%/*}/refused/$n" 2>/dev/null; then',
     '"${cepa_send_obox%/*}/$n" 2>/dev/null; then', None),
    # RESOLVE
    ("SEND", "objective-unanchored", 'r"(\\S{1,100}) coord@main(?:$|[ :])"', 'r"(\\S{1,100}) coord@main"',
     {"RESOLVE an objective that runs on past coord@main never matches"}),
    ("SEND", "objective-search", "m = obj.match(o) if isinstance(o, str)", "m = obj.search(o) if isinstance(o, str)",
     {"RESOLVE an objective that only contains the name never matches"}),
    ("SEND", "connected-ignored", 'if not t or t.get("connected") is not True:', 'if not t:',
     {"RESOLVE a terminal that is not connected is not live"}),
    ("SEND", "pty-absent-ok", 'rows[0].get("hasLivePty") is not True:', 'rows[0].get("hasLivePty") is False:',
     {"RESOLVE an open tab with no live pty is not live", "RESOLVE a sender with no pane skips the hasLivePty guard"}),
    ("SEND", "linked-worktree-ok", 'if w and w.get("isMainWorktree") is True and slug(base) == repo:',
     'if w and slug(base) == repo:', {"RESOLVE a live coord@main in a linked worktree is a mismatch"}),
    ("SEND", "basename-ignored", 'if w and w.get("isMainWorktree") is True and slug(base) == repo:',
     'if w and w.get("isMainWorktree") is True:',
     {"RESOLVE a live coord@main in another repo's main checkout is a mismatch"}),
    ("SEND", "ambiguous-at-three", "    if len(live) > 1:", "    if len(live) > 2:",
     {"RESOLVE two live coord@main handles are ambiguous"}),
    ("SEND", "cursor-dropped", '        --cursor "$cepa_send_cur" --json', '        --json',
     {"RESOLVE a match on a later page is found", "RESOLVE pagination follows nextCursor"}),
    ("SEND", "cursor-any-text", r're.fullmatch(r"[A-Za-z0-9_=-]{1,512}", c)', r're.fullmatch(r".{1,512}", c)',
     {"RESOLVE a bad cursor is unreadable"}),
    ("SEND", "truncation-ignored", 'if tl["truncated"] is not False or ps["truncated"] is not False:',
     'if ps["truncated"] is not False:', {"RESOLVE a truncated terminal list is unreadable"}),
    ("SEND", "delivered-unnamed", '  cepa_send_dn=${cepa_send_n%.md}.to-$cepa_send_target.md\n',
     '  cepa_send_dn=$cepa_send_n\n', None),
    ("SEND", "failed-send-refused",
     'fail() { echo "Orca send failed: no message stored — $1"; cepa_send_obox_note pending;',
     'fail() { echo "Orca send failed: no message stored — $1"; cepa_send_obox_note refused;',
     {"RESOLVE a failed send stays pending", "RESOLVE a failed coord send says not to send it again"}),
    # L72: Orca 1.4.246's run-list without --full holds no coordinator_handle.
    ("SEND", "runlist-page1-short", 'run-list --limit 100 --json --full\n', 'run-list --limit 100 --json\n',
     {'RESOLVE a bot list of an unknown shape falls back to the terminal coord@main', 'RESOLVE a bot named for the bare repo is not the coordinator', 'RESOLVE a failed bot list falls back to the terminal coord@main', 'RESOLVE a failed send stays pending', 'RESOLVE a handle absent from terminal list is not live', 'RESOLVE a live coord@main in a linked worktree is a mismatch', "RESOLVE a live coord@main in another repo's main checkout is a mismatch", 'RESOLVE a match on a later page is found', 'RESOLVE a paused bot is not the coordinator', 'RESOLVE a prefix repo never matches', "RESOLVE a prefix repo's bot is not the coordinator", 'RESOLVE a terminal that is not connected is not live', 'RESOLVE an Orca with no bot command falls back to the terminal coord@main', 'RESOLVE an objective named by the raw directory matches its slug', 'RESOLVE an objective that only contains the name never matches', 'RESOLVE an objective that runs on past coord@main never matches', 'RESOLVE an open tab with no live pty is not live', 'RESOLVE an unproven send stays pending', 'RESOLVE objective with nothing after the name matches', 'RESOLVE one handle in two Runs is one handle', 'RESOLVE one live coord@main is sent to and moved to delivered', 'RESOLVE two live coord@main handles are ambiguous',
      # L69's RESOLVE cases that read a live coord@main
      'RESOLVE a coord@main sending to its own repo is delivered to itself', 'RESOLVE a failed coord send says not to send it again',
      'RESOLVE a pane with two agent rows is not live', 'RESOLVE an unproven coord send says not to send it again',
      'RESOLVE its own drain does not show a message it sent itself', 'RESOLVE the send argv carries the type and a request id',
      'RESOLVE a sender with no pane skips the hasLivePty guard'}),
    ("SEND", "runlist-cursor-short", '--cursor "$cepa_send_cur" --json --full', '--cursor "$cepa_send_cur" --json',
     {"RESOLVE a match on a later page is found"}),
    ("SEND", "runlist-handle-optional", 'o, h = r["objective"], r["coordinator_handle"]',
     'o, h = r["objective"], r.get("coordinator_handle")', {"RESOLVE a run-list in the 1.4.246 short shape is unreadable"}),
    # PRUNE
    ("SEND", "prune-at-70-days", "time.time() - 7 * 86400", "time.time() - 70 * 86400", None),
    ("SEND", "prune-pending-silent", '      cepa_send_alert_for outbox_pruned "coord:$sub"', '      true outbox_pruned "coord:$sub"', None),
    # HEALTH
    ("HEALTH", "key-oldest", "            newest = max(newest, n)", "            newest = min(newest or n, n)", None),
    ("HEALTH", "worktree-scope-off", '                    ours = h["worktree"] == wt', '                    ours = True',
     {"HEALTH a linked worktree is not shown another lane's file to an invalid address"}),
    ("HEALTH", "class-key-lost", '        key = "outbox:%s:%s:%s" % (orepo, cls, n)', '        key = "send-failed:" + n', None),
    ("HEALTH", "class-ack-unchecked", '[[ $k =~ ^outbox:[^:]+:(ambiguous|mismatch|unreadable|pruned):(.+)$ ]] && cepa_h_af=',
     '[[ $k =~ ^nothing(.)(.)$ ]] && cepa_h_af=', {"HEALTH an outbox class ack needs its alert file"}),
    ("HEALTH", "mode-unchecked", "stat.S_IMODE(st.st_mode) != 0o600", "False", None),
    ("HEALTH", "unknown-shown-to-lanes", '    see_unknown = main and (', '    see_unknown = (',
     {"HEALTH a receiver's linked worktree gets no unknown-shape alert or inbound note"}),
    ("HEALTH", "key-any-repo", "outbox:[A-Za-z0-9_-]{1,100}:([0-9]{8}", "outbox:.{1,100}:([0-9]{8}",
     {"HEALTH a bad outbox key is refused"}),
    # DRAIN
    ("OUTBOX", "newest-first", "shown = sorted(kept, key=lambda x: x[0])", "shown = sorted(kept, key=lambda x: x[0], reverse=True)",
     {"DRAIN shows pending and gone-handle files oldest first, nothing else",
      "DRAIN shows at most 10 files a turn, oldest first", "DRAIN shows at most 64 KiB of bodies a turn",
      "DRAIN the cap picks a pending file before delivered re-shows"}),
    ("OUTBOX", "own-handle-shown", "    if to == me or to in live:", "    if to in live:", None),
    ("OUTBOX", "fixed-nonce", "    nonce = secrets.token_hex(8)", '    nonce = "0" * 16',
     {"DRAIN each body sits between markers with its own nonce"}),
    ("OUTBOX", "ack-keeps-name", "    dst=$cepa_ob_dir/delivered/${n%%.*}.drained.md", "    dst=$cepa_ob_dir/delivered/$n", None),
    ("OUTBOX", "linked-worktree-drains", '[ "$cepa_ob_gitdir" = "$cepa_ob_common" ] || refuse', 'true || refuse',
     {'BOT a repo argument does not open a linked worktree', 'DRAIN refuses a linked worktree'}),
    ("OUTBOX", "fail-open-liveness", "        return set()   # unknown: every delivered file is shown",
     "        return {'" + "term_" + "b" * 8 + "-0000-0000-0000-" + "b" * 12 + "', '" + "term_" + "c" * 8 + "-0000-0000-0000-" + "c" * 12 + "'}",
     {"DRAIN a failed terminal read shows every recent delivered file"}),
    # DRAIN: the relay guard (review of #127) and the mechanical strip.
    ("OUTBOX", "guard-mode", "stat.S_IMODE(st.st_mode) != 0o600", "False", None),
    ("OUTBOX", "guard-size", "or st.st_size > 65536:", "or False:", None),
    ("OUTBOX", "guard-target", 'if h["target"] != "coord:" + key:', "if False:", None),
    ("OUTBOX", "guard-dashes", ' or lines[8] != "---":', ":", None),
    ("OUTBOX", "guard-field", 'if not l.startswith(k + "=") or not re.fullmatch(rx, l[len(k) + 1:]):',
     'if not l.startswith(k + "="):', None),
    ("OUTBOX", "guard-name-pairing", "if not m or (m.group(2) is None) == delivered:", "if not m:", None),
    ("OUTBOX", "strip-off", 'if l.lstrip(" \\t|>").startswith(RESERVED):', "if False:", None),
    ("OUTBOX", "unicode-c0-only", '("Cc", "Cf", "Cs", "Co", "Cn", "Zl", "Zp")', '("Cc",)', None),
    ("OUTBOX", "fresh-shown", "if m and m.group(2) is None and m.group(1) > FRESH:", "if False:", None),
    ("OUTBOX", "none-when-skipped", "if not shown and skipped:", "if False:", None),
    ("OUTBOX", "listing-trusts-any-dir", "if not stat.S_ISDIR(st.st_mode) or st.st_uid != os.getuid():\n        print(\"ORCA outbox failed",
     "if False:\n        print(\"ORCA outbox failed", None),
    # BOT MODE (punch-list L103 C4, C6).
    ("OUTBOX", "bot-home-off", '        cepa_ob_repo=${cepa_ob_bn%-bot}', '        :', {'BOT a <repo>-bot home drains coord:<repo>', "BOT a bot acks its repo's file", 'BOT a chat sender prints as a claim', 'BOT a sender that only quotes a session id is an unknown shape'}),
    ("OUTBOX", "bot-home-anywhere", '      if [ -n "$cepa_ob_bots" ] && [ "$cepa_ob_here" = "$cepa_ob_bots/$cepa_ob_bn" ] \\',
     '      if [ -n "$cepa_ob_bots" ] \\', {'BOT a <repo>-bot directory outside the bots home with no repo argument is refused'}),
    ("OUTBOX", "bot-home-any-name", '[[ $cepa_ob_bn =~ ^[A-Za-z0-9_][A-Za-z0-9._-]{0,104}-bot$ ]]',
     '[[ $cepa_ob_bn =~ ^[A-Za-z0-9_][A-Za-z0-9._-]{0,104}$ ]]', {'BOT a bot home with no -bot suffix with no repo argument is refused'}),
    ("OUTBOX", "repo-arg-mismatch-ok", '      || refuse "the repo: argument names another repo than this checkout\'s" ;;', '      || : ;;', {'BOT another repo inside a checkout is refused'}),
    ("OUTBOX", "repo-arg-unchecked", '[[ $2 =~ ^repo:[A-Za-z0-9._@-]{1,100}$ ]] || refuse', 'true || refuse', {'BLOCK a repo argument line with shell text runs nothing', 'BOT an empty repo is refused', 'BOT shell text is refused'}),
    ("OUTBOX", "repo-arg-ignored", '    cepa_ob_repo=$cepa_ob_argrepo\n', '    cepa_ob_repo=\n', {'BLOCK a repo argument line reaches the script', 'BOT a repo argument outside a checkout drains that repo',
      'BOT a repo named _invalid, which the outbox keeps for itself, is refused',
      'BOT a repo named refused, which the outbox keeps for itself, is refused',
      'BOT a repo named delivered, which the outbox keeps for itself, is refused',
      'BOT a repo named Refused, which the outbox keeps for itself, is refused'}),
    ("OUTBOX", "norepo-not-refused", '    [ -n "$cepa_ob_repo" ] || refuse "not inside a git checkout, and no repo: argument or <repo>-bot home names a repo" ;;',
     '    : ;;', {'BOT a <repo>-bot directory outside the bots home with no repo argument is refused', 'BOT a bot home with no -bot suffix with no repo argument is refused', 'BOT a chat scratch dir with no repo argument is refused'}),
    ("OUTBOX", "chat-sender-skipped", '("sender", r"term_[0-9a-f-]{36}|orca_session_id:[0-9a-f-]{36}|unknown"),',
     '("sender", r"term_[0-9a-f-]{36}|unknown"),', {'BOT a <repo>-bot home drains coord:<repo>', 'BOT a chat sender prints as a claim', "BOT a repo argument equal to the checkout's drains it", 'BOT a repo argument outside a checkout drains that repo'}),
    ("OUTBOX", "chat-sender-loose", '("sender", r"term_[0-9a-f-]{36}|orca_session_id:[0-9a-f-]{36}|unknown"),',
     '("sender", r"term_[0-9a-f-]{36}|orca_session_id:.+|unknown"),', {'BOT a sender that only quotes a session id is an unknown shape'}),
    ("HEALTH", "outbox-chat-sender-unread", '("sender", r"term_[0-9a-f-]{36}|orca_session_id:[0-9a-f-]{36}|unknown"),\n         ("target", r"coord:',
     '("sender", r"term_[0-9a-f-]{36}|unknown"),\n         ("target", r"coord:', {'BOT health reads a chat-sent outbox file'}),
    ("HEALTH", "norepo-outbox-shown", '                if norepo:\n                    norepo_hidden += 1   # BOT MODE', '                if False:\n                    norepo_hidden += 1   # BOT MODE', {"BOT health with no repo reads no named repo's outbox"}),
    # L119 THE OUTBOX ALERT: X's coordinator only, refused files only.
    ("HEALTH", "outbox-alert-any-checkout", '                if not (main and sub == me_slug):\n                    continue', '                if not main:\n                    continue', {"HEALTH a repo-less refused file is shown only to its repo's coordinator", "HEALTH the sender's repo is not shown another repo's outbox"}),
    ("HEALTH", "outbox-alert-lane", '                if not (main and sub == me_slug):\n                    continue', '                if sub != me_slug:\n                    continue', {"HEALTH the receiver's linked worktree sees no count alert"}),
    ("HEALTH", "outbox-alert-pending-counted", '                if status != "refused":\n                    continue\n', '', {'HEALTH a new file alerts again under a new key', 'HEALTH a pending file raises no count alert, only the inbound note', 'HEALTH the receiver sees one count alert of refused files keyed by the newest'}),
    ("HEALTH", "outbox-invalid-repoless-any", '                if not (me and h["sender"] == me):', '                if False:', {'HEALTH a repo-less file to an invalid address is shown only to the session that sent it'}),
    ("SEND", "prune-receiver-ack-pending", '  [ "${5-}" != refused ] || x=bot@$1', '  x=bot@$1', {"PRUNE the receiver's ack holds a refused file, never a pending one"}),
    ("SEND", "prune-receiver-ack-ignored", ' ${x:+"$1"} ${x:+"$x"}; do', '; do', {"PRUNE the receiver's ack holds a refused file, never a pending one"}),
    ("HEALTH", "bot-home-not-main", '      cepa_h_main=1 cepa_h_wt=bot@$cepa_h_repo', '      cepa_h_wt=bot@$cepa_h_repo', {'BOT health from a <repo>-bot home gets the inbound note', 'BOT health reads a chat-sent outbox file', 'BOT health reads a quoted chat sender as an unknown shape'}),
    ("SEND", "outbox-chat-sender-unknown",
     '  me=${cepa_send_me:-}\n  [[ $me =~ ^(term_[0-9a-f-]{36}|orca_session_id:[0-9a-f-]{36})$ ]] || me=unknown\n  typ=',
     '  me=${cepa_send_me:-}\n  [[ $me =~ ^term_[0-9a-f-]{36}$ ]] || me=unknown\n  typ=', {"BOT a chat's coord send records its session id as the sender"}),
    # SEND: alert target, ending line, unproven, prune owner, slug objective.
    ("SEND", "alert-coord-target", "|dispatch:[A-Za-z0-9_-]{1,64}|coord:[A-Za-z0-9_-]{1,100}|bot:[A-Za-z0-9_][A-Za-z0-9._-]{0,104})$ ]] || tgt=invalid",
     "|dispatch:[A-Za-z0-9_-]{1,64}|bot:[A-Za-z0-9_][A-Za-z0-9._-]{0,104})$ ]] || tgt=invalid", None),
    ("SEND", "alert-slug-unchecked", '[[ $tgt != coord:* ]] || [ "$(cepa_send_slug', 'true || [ "$(cepa_send_slug', None),
    ("SEND", "pending-ending", 'echo "Ending first line: Needed from you: nothing now; coord@main of',
     'echo "Ending first line: Needed from you: nothing; coord@main of', None),
    ("SEND", "unproven-refused", "cepa_send_obox_note pending; cepa_send_alert send_unproven",
     "cepa_send_obox_note refused; cepa_send_alert send_unproven", None),
    ("SEND", "prune-ack-ignored", '      if cepa_send_obox_acked "$sub"', '      if false && cepa_send_obox_acked "$sub"',
     {'PRUNE an acked file goes with no alert', "PRUNE the receiver's ack holds a refused file, never a pending one"}),
    ("SEND", "prune-ack-worktree-only", '  for w in "$3" "$4" ${x', '  for w in "$4" ${x',
     {"PRUNE an acked file goes with no alert"}),
    ("SEND", "prune-ack-repo-only", '  for w in "$3" "$4" ${x', '  for w in "$3" ${x',
     {"PRUNE an acked file goes with no alert"}),
    ("SEND", "prune-ack-dotdot", '&& $w != . && $w != .. ]] || continue', ']] || continue',
     {"PRUNE an acked file goes with no alert"}),
    ("SEND", "prune-ack-any-worktree", '    for m in "$dir/acked/$w/outbox:$1:"*.md; do', '    for m in "$dir"/acked/*/outbox:"$1":*.md; do',
     {'PRUNE an acked file goes with no alert', "PRUNE the receiver's ack holds a refused file, never a pending one"}),
    ("SEND", "prune-ack-exact-only", '      [[ $m < $2 ]] || return 0', '      [ "$m" != "$2" ] || return 0',
     {"PRUNE an acked file goes with no alert"}),
    ("SEND", "prune-ack-any-sub", '    for m in "$dir/acked/$w/outbox:$1:"*.md; do\n      [ -f "$m" ] || continue\n      m=${m##*/outbox:"$1":}',
     '    for m in "$dir/acked/$w/outbox:"*.md; do\n      [ -f "$m" ] || continue\n      m=${m##*:}',
     {"PRUNE an acked file goes with no alert"}),
    ("SEND", "prune-pruner-owner", '$sub/$n" "$r" "$w"', '$sub/$n" "" ""', {"PRUNE an alert names the pruned file's own sender"}),
    ("SEND", "objective-raw-name", "if m and slug(m.group(1)) == repo and", "if m and m.group(1) == repo and", None),
    # L103 C2: a bot named <repo>-bot is the coordinator, ahead of the Run list.
    ("SEND", "bot-first-skipped", '    BOT) cepa_send_bot=bot:$cepa_send_coord-bot ;;', '    BOT) cepa_send_bot= ;;',
     {'RESOLVE a bot named <repo>-bot is sent to, ahead of the Run list', 'RESOLVE a bot send stored for a Run Orca did not route stays pending', 'RESOLVE a bot send stored for a Run with a terminal coordinator stays pending', 'RESOLVE a bot send stored for a Run with no bot request stays pending', "RESOLVE a bot send stored for its Run with Orca's bot request is delivered", 'RESOLVE a bot send stored for its Run with no open Home chat stays pending', 'RESOLVE a bot send to a closed chat stays pending', 'RESOLVE a bot target given nudge is sent as no-nudge', "RESOLVE a bot's own Home chat sending to its coord address drains the file"}),
    ("SEND", "bot-name-prefix", 'b.get("name") == sys.argv[2] and', 'str(b.get("name")).startswith(sys.argv[2][:-4]) and',
     {"RESOLVE a prefix repo's bot is not the coordinator", "RESOLVE a bot named for the bare repo is not the coordinator"}),
    ("SEND", "bot-two-is-one", 'print("BOT" if n == 1 else "AMBIG" if n > 1 else "NONE")', 'print("BOT" if n >= 1 else "NONE")',
     {"RESOLVE two bots of the same name are ambiguous"}),
    ("SEND", "bot-paused-counts", ' and b.get("paused") is not True)', ')', {"RESOLVE a paused bot is not the coordinator"}),
    ("SEND", "bot-list-fail-pending",
     '    *) echo "Orca send resolved: no bot list ($cepa_send_bot); trying the terminal coord@main"\n       cepa_send_bot= ;;',
     '    *) pending outbox_unreadable "the Run list could not be read" ;;',
     {"RESOLVE a failed bot list falls back to the terminal coord@main",
      "RESOLVE a bot list of an unknown shape falls back to the terminal coord@main",
      "RESOLVE an Orca with no bot command falls back to the terminal coord@main"}),
    # L107: a self send drains its coord: file, never leaves it pending.
    ("SEND", "self-send-file-kept", '    cepa_send_dn=${cepa_send_dn%.md}.drained.md\n    if ( umask', '    cepa_send_dn=${cepa_send_dn%.md}.drained.md\n    if false && ( umask',
     {"RESOLVE a bot's own Home chat sending to its coord address drains the file"}),
    ("SEND", "bot-delivered-to-name", '[[ $cepa_send_target != bot:* ]] || cepa_send_dn=${cepa_send_n%.md}.drained.md', ':',
     {'RESOLVE a bot named <repo>-bot is sent to, ahead of the Run list', "RESOLVE a bot send stored for its Run with Orca's bot request is delivered", 'RESOLVE a bot target given nudge is sent as no-nudge'}),
    # L104: a bot whose Home chat is bound to a Run gets the send there; it is
    # delivered only with Orca's bot request, a Run with no terminal
    # coordinator, and an open Home chat.
    ("SEND", "botrun-proof-skipped", 'if [[ $cepa_send_target == bot:* && $cepa_send_to == run:* ]]; then', 'if false; then', {'RESOLVE a bot send stored for a Run with a terminal coordinator stays pending', "RESOLVE a bot send stored for its Run with Orca's bot request is delivered", 'RESOLVE a bot send stored for its Run with no open Home chat stays pending'}),
    ("SEND", "botrun-botreq-skipped", '            and not any(botreq(x) for x in mine_rows):\n        sys.exit(5)', '            and False:\n        sys.exit(5)', {'RESOLVE a bot send stored for a Run Orca did not route stays pending', 'RESOLVE a bot send stored for a Run with no bot request stays pending'}),
    ("SEND", "bot-nudged", '[ "$cepa_send_mode" != nudge ] || cepa_send_mode=no-nudge cepa_send_downgraded=1', ':',
     {"RESOLVE a bot target given nudge is sent as no-nudge"}),
    # L69 (review of PR #127, findings #16-#26)
    ("SEND", "reserved-repo-ok", '^(_invalid|refused|delivered)$ ]]; then', '^(nothing)$ ]]; then',
     {"TARGET coord:_invalid is a name the outbox keeps and is refused",
      "TARGET coord:refused is a name the outbox keeps and is refused",
      "TARGET coord:delivered is a name the outbox keeps and is refused",
      "TARGET coord:_INVALID is a name the outbox keeps and is refused",
      "TARGET coord:Refused is a name the outbox keeps and is refused"}),
    ("SEND", "obox-refuse-silent", '  echo "Orca outbox: not written;', '  : "Orca outbox: not written;',
     {"WRITE a refused outbox write says the text is lost", "WRITE a symlinked outbox root says the text is lost"}),
    ("SEND", "pty-key-guard-off", '        if len(own) == 1 and "hasLivePty" not in own[0]:', '        if False:',
     {"RESOLVE a sender's own pane row with no hasLivePty key is unreadable"}),
    ("SEND", "pty-guard-any-sender", '    if claimed and mine:\n', '    if claimed:\n        mine = mine or terms.get(next(iter(claimed)))\n    if claimed and mine:\n',
     {"RESOLVE a sender with no pane skips the hasLivePty guard", "RESOLVE an open tab with no live pty is not live"}),
    ("SEND", "deadline-before-tlist-off", '  cepa_send_dl_check\n  cepa_send_orca "$cepa_send_tmp/tlist.json"', '  cepa_send_orca "$cepa_send_tmp/tlist.json"',
     {"RESOLVE no terminal list is read past the deadline"}),
    ("SEND", "deadline-before-ps-off", '  cepa_send_dl_check\n  cepa_send_orca "$cepa_send_tmp/ps.json"', '  cepa_send_orca "$cepa_send_tmp/ps.json"',
     {"RESOLVE no worktree ps is read past the deadline", "RESOLVE the deadline is checked before worktree ps"}),
    ("SEND", "symlink-root-text-kept", '    || cepa_send_obox_refuse "the outbox directory is not a directory this user owns"',
     '    || refuse "the outbox directory is not a directory this user owns"',
     {"WRITE a symlinked outbox root says the text is lost"}),
    ("SEND", "reserved-repo-case", "[[ $(LC_ALL=C; printf '%s' \"$cepa_send_coord\" | tr 'A-Z' 'a-z') =~", '[[ $cepa_send_coord =~',
     {"TARGET coord:_INVALID is a name the outbox keeps and is refused", "TARGET coord:Refused is a name the outbox keeps and is refused"}),
    ("OUTBOX", "cap-time-order", 'for x in sorted(shown, key=lambda x: (x[1].startswith("delivered"), x[0])):',
     'for x in sorted(shown, key=lambda x: x[0]):',
     {"DRAIN the cap picks a pending file before delivered re-shows"}),
    ("OUTBOX", "reserved-key-case", "case \"$(LC_ALL=C; printf '%s' \"$cepa_ob_key\" | tr 'A-Z' 'a-z')\" in", 'case "$cepa_ob_key" in',
     {"BOT a repo named Refused, which the outbox keeps for itself, is refused"}),
    ("SEND", "two-rows-live", 'if len(rows) != 1 or rows[0]', 'if not rows or rows[0]',
     {"RESOLVE a pane with two agent rows is not live"}),
    ("SEND", "deadline-off", '-lt "$cepa_send_dl" ]', '-lt 100000 ]',
     {"RESOLVE the resolver stops at its deadline", "RESOLVE the deadline stops before the next page",
      "RESOLVE the deadline is checked before the terminal list", "RESOLVE no terminal list is read past the deadline",
      "RESOLVE the deadline is checked before worktree ps", "RESOLVE no worktree ps is read past the deadline"}),
    ("SEND", "send-type-fixed", '  --type "$cepa_send_type" --subject', '  --type status --subject',
     {"RESOLVE the send argv carries the type and a request id"}),
    ("SEND", "send-no-request-id", '\n  --retry-request "$cepa_send_req" --json --full ;;\nesac', '\n  --json --full ;;\nesac',
     {"RESOLVE the send argv carries the type and a request id"}),
    ("SEND", "kept-ending-off", '  if [ -n "$cepa_send_obox_kept" ] && [ -f "$cepa_send_obox" ]; then', '  if false; then',
     {"RESOLVE an unproven coord send says not to send it again", "RESOLVE a failed coord send says not to send it again"}),
    ("SEND", "new-prune-off", "-mmin +60", "-mmin +6000", {"PRUNE a .new file over an hour old goes, a fresh one stays"}),
    ("SEND", "prune-cut-hour", "time.time() - 7 * 86400", "time.time() - 7 * 86400 - 7200",
     {"PRUNE the 7-day cut holds to the hour"}),
    ("OUTBOX", "cap-files-off", "MAXF, MAXB = 10, 65536", "MAXF, MAXB = 100, 65536",
     {"DRAIN shows at most 10 files a turn, oldest first", "DRAIN the cap picks a pending file before delivered re-shows"}),
    ("OUTBOX", "cap-bytes-off", "MAXF, MAXB = 10, 65536", "MAXF, MAXB = 10, 10 ** 9",
     {"DRAIN shows at most 64 KiB of bodies a turn"}),
    ("OUTBOX", "drain-cut-hour", "time.time() - 7 * 86400", "time.time() - 7 * 86400 - 7200",
     {"DRAIN the 7-day cut holds to the hour"}),
    ("OUTBOX", "drain-two-rows-live", "and len(rows) == 1 and rows[0]", "and len(rows) >= 1 and rows[0]",
     {"DRAIN a handle whose pane has two agent rows is not live"}),
    ("OUTBOX", "ack-follows-symlink", '[ -f "$src" ] && [ ! -L "$src" ] && ', '[ -f "$src" ] && ',
     {"DRAIN ack never moves a symlink or a directory"}),
    ("OUTBOX", "ack-any-type", '[ -f "$src" ] && [ ! -L "$src" ] && ', '[ ! -L "$src" ] && ',
     {"DRAIN ack never moves a symlink or a directory"}),
    ("OUTBOX", "reserved-key-ok", "  _invalid|refused|delivered) refuse", "  _nothing_) refuse",
     {"BOT a repo named _invalid, which the outbox keeps for itself, is refused",
      "BOT a repo named refused, which the outbox keeps for itself, is refused",
      "BOT a repo named delivered, which the outbox keeps for itself, is refused",
      "BOT a repo named Refused, which the outbox keeps for itself, is refused"}),
    # BLOCK
    ("SKILL", "drain-args-joined", 'bash "$CEPA_ROOT/scripts/orca-outbox.sh" "${cepa_outbox_argv[@]}" || true',
     'bash "$CEPA_ROOT/scripts/orca-outbox.sh" "${cepa_outbox_argv[*]}" || true',
     {'BLOCK a cli with a command substitution runs nothing', 'BLOCK a repo argument line reaches the script', 'BLOCK a repo argument line with shell text runs nothing', 'BLOCK show runs the script', 'BLOCK the ack form passes each name as one argument'}),
]
# REASONS added by L61: each removal must show as `an unrecognised reason`.
REASON_MUTANTS = [
    ("HEALTH", "reason-ambiguous-gone",
     '    r"more than one live coord@main claims [A-Za-z0-9_-]{1,100}: term_[0-9a-f-]{36}( term_[0-9a-f-]{36}){1,9}",\n',
     "", {"HEALTH resolver alert files become outbox class keys in the receiving main checkout"}),
    ("HEALTH", "reason-mismatch-gone", '    r"a live session claims coord@main of [A-Za-z0-9_-]{1,100} outside its main checkout: "\n    r"term_[0-9a-f-]{36}( term_[0-9a-f-]{36}){0,9}",\n',
     "", {"HEALTH resolver alert files become outbox class keys in the receiving main checkout"}),
    ("HEALTH", "reason-unreadable-gone", '    r"the (Run list|terminal list) could not be read", ', "    ",
     {"HEALTH resolver alert files become outbox class keys in the receiving main checkout"}),
    # L69 #17, #18: the two reasons 1.63.3 adds.
    ("HEALTH", "reason-deadline-gone", '    r"the resolver passed its \\d{1,2}-second deadline",\n', "",
     {"HEALTH the L69 reasons are shown, not replaced"}),
    ("HEALTH", "reason-reserved-gone",
     '    r"the coord: repo is a name the outbox keeps for itself \\(_invalid, refused, delivered\\)",\n', "",
     {"HEALTH the L69 reasons are shown, not replaced"}),
]
# Exact sets that are long to restate; each is what the named mutant must
# break and nothing more (read from a run, then checked by hand).
EXPECT = {
    'delivered-unnamed': {'RESOLVE a coord@main sending to its own repo is delivered to itself', 'RESOLVE a bot list of an unknown shape falls back to the terminal coord@main', 'RESOLVE a bot named for the bare repo is not the coordinator', 'RESOLVE a failed bot list falls back to the terminal coord@main', 'RESOLVE a match on a later page is found', 'RESOLVE a paused bot is not the coordinator', "RESOLVE a prefix repo's bot is not the coordinator", 'RESOLVE an Orca with no bot command falls back to the terminal coord@main', 'RESOLVE an objective named by the raw directory matches its slug', 'RESOLVE objective with nothing after the name matches', 'RESOLVE one handle in two Runs is one handle', 'RESOLVE one live coord@main is sent to and moved to delivered'},
    'prune-at-70-days': {'PRUNE a pending or refused file leaves an alert, a delivered one none', 'PRUNE an acked file goes with no alert', "PRUNE an alert names the pruned file's own sender", 'PRUNE files older than 7 days go in every status', 'PRUNE the 7-day cut holds to the hour', "PRUNE the receiver's ack holds a refused file, never a pending one"},
    'prune-pending-silent': {'PRUNE a pending or refused file leaves an alert, a delivered one none', 'PRUNE an acked file goes with no alert', "PRUNE an alert names the pruned file's own sender", "PRUNE the receiver's ack holds a refused file, never a pending one"},
    'guard-mode': {'DRAIN a failed terminal read shows every recent delivered file',
        'DRAIN each body sits between markers with its own nonce',
        'DRAIN never shows refused, live, own, old, drained or unknown-shape files',
        'DRAIN only unreadable files is never none',
        'DRAIN shows pending and gone-handle files oldest first, nothing else'},
    # The 70 KB file, once shown, fills the 64 KiB cap, so the file after it
    # (the control-character body) is cut from the show.
    'guard-size': {'DRAIN a failed terminal read shows every recent delivered file', 'DRAIN every body line is indented',
        'DRAIN control, format and separator characters print as ?',
        'DRAIN each body sits between markers with its own nonce',
        'DRAIN never shows refused, live, own, old, drained or unknown-shape files',
        'DRAIN shows pending and gone-handle files oldest first, nothing else'},
    'guard-target': {'DRAIN a failed terminal read shows every recent delivered file',
        'DRAIN each body sits between markers with its own nonce',
        'DRAIN never shows refused, live, own, old, drained or unknown-shape files',
        'DRAIN shows pending and gone-handle files oldest first, nothing else'},
    'guard-dashes': {'DRAIN a failed terminal read shows every recent delivered file',
        'DRAIN each body sits between markers with its own nonce',
        'DRAIN never shows refused, live, own, old, drained or unknown-shape files',
        'DRAIN shows pending and gone-handle files oldest first, nothing else'},
    'guard-field': {'BOT a sender that only quotes a session id is an unknown shape', 'DRAIN a failed terminal read shows every recent delivered file', 'DRAIN each body sits between markers with its own nonce', 'DRAIN never shows refused, live, own, old, drained or unknown-shape files', 'DRAIN shows pending and gone-handle files oldest first, nothing else'},
    'guard-name-pairing': {'DRAIN a failed terminal read shows every recent delivered file',
        'DRAIN each body sits between markers with its own nonce',
        'DRAIN never shows refused, live, own, old, drained or unknown-shape files',
        'DRAIN shows pending and gone-handle files oldest first, nothing else'},
    'strip-off': {'DRAIN a body line with a reserved prefix is removed and counted'},
    'unicode-c0-only': {'DRAIN control, format and separator characters print as ?'},
    'fresh-shown': {'DRAIN a failed terminal read shows every recent delivered file',
        'DRAIN a pending file under 10 minutes old is held back',
        'DRAIN each body sits between markers with its own nonce',
        'DRAIN shows pending and gone-handle files oldest first, nothing else'},
    'none-when-skipped': {'BOT a sender that only quotes a session id is an unknown shape', 'DRAIN only unreadable files is never none'},
    'listing-trusts-any-dir': {'DRAIN an outbox directory it cannot trust fails, never none'},
    'alert-coord-target': {"PRUNE an alert names the pruned file's own sender", 'RESOLVE a bad cursor is unreadable', 'RESOLVE a failed run-list is unreadable', 'RESOLVE a failed worktree ps is unreadable', 'RESOLVE a live coord@main in a linked worktree is a mismatch', "RESOLVE a live coord@main in another repo's main checkout is a mismatch", 'RESOLVE a run-list in the 1.4.246 short shape is unreadable', 'RESOLVE a truncated terminal list is unreadable', 'RESOLVE two bots of the same name are ambiguous', 'RESOLVE two live coord@main handles are ambiguous',
        "RESOLVE a sender's own pane row with no hasLivePty key is unreadable", 'RESOLVE the resolver stops at its deadline',
        'RESOLVE the deadline is checked before the terminal list', 'RESOLVE the deadline is checked before worktree ps'},
    'alert-slug-unchecked': {'TARGET double dash is refused and kept in _invalid',
        'TARGET leading dash is refused and kept in _invalid'},
    'pending-ending': {'RESOLVE a pane with two agent rows is not live', "RESOLVE a sender's own pane row with no hasLivePty key is unreadable", 'RESOLVE a sender with no pane skips the hasLivePty guard', 'RESOLVE the deadline is checked before the terminal list', 'RESOLVE the deadline is checked before worktree ps', 'RESOLVE the resolver stops at its deadline', 'RESOLVE a bad cursor is unreadable', 'RESOLVE a failed run-list is unreadable', 'RESOLVE a failed worktree ps is unreadable', 'RESOLVE a handle absent from terminal list is not live', 'RESOLVE a live coord@main in a linked worktree is a mismatch', "RESOLVE a live coord@main in another repo's main checkout is a mismatch", 'RESOLVE a prefix repo never matches', 'RESOLVE a run-list in the 1.4.246 short shape is unreadable', 'RESOLVE a terminal that is not connected is not live', 'RESOLVE a truncated terminal list is unreadable', 'RESOLVE an objective that only contains the name never matches', 'RESOLVE an objective that runs on past coord@main never matches', 'RESOLVE an open tab with no live pty is not live', 'RESOLVE two bots of the same name are ambiguous', 'RESOLVE two live coord@main handles are ambiguous'},
    'unproven-refused': {'RESOLVE a bot send stored for a Run Orca did not route stays pending', 'RESOLVE a bot send stored for a Run with a terminal coordinator stays pending', 'RESOLVE a bot send stored for a Run with no bot request stays pending', 'RESOLVE a bot send stored for its Run with no open Home chat stays pending', 'RESOLVE a bot send to a closed chat stays pending', 'RESOLVE an unproven send stays pending',
        'RESOLVE an unproven coord send says not to send it again'},
    'objective-raw-name': {'RESOLVE an objective named by the raw directory matches its slug'},
    "refused-not-moved": {"TARGET escalation refuses a coord address and keeps it as refused",
                          "TARGET reply refuses a coord address and keeps it as refused",
                          "TARGET worker_done refuses a coord address and keeps it as refused",
                          "WRITE a refusal after the write moves it to refused"},
    "key-oldest": {"HEALTH the receiver sees one count alert of refused files keyed by the newest",
                   "HEALTH an acked count alert holds",
                   "HEALTH a new file alerts again under a new key"},
    "class-key-lost": {"HEALTH resolver alert files become outbox class keys in the receiving main checkout"},
    "mode-unchecked": {"HEALTH unknown-shape files alert in the receiving main checkout",
                       "HEALTH the receiving main checkout gets the inbound note"},
    "own-handle-shown": {"DRAIN shows pending and gone-handle files oldest first, nothing else",
                         "DRAIN never shows refused, live, own, old, drained or unknown-shape files",
                         "DRAIN each body sits between markers with its own nonce",
                         "DRAIN a failed terminal read shows every recent delivered file"},
    'ack-keeps-name': {"BOT a bot acks its repo's file", 'DRAIN ack moves pending and delivered files to drained'},
}

passed = failed = 0


def ok(m):
    global passed
    passed += 1


def miss(m):
    global failed
    failed += 1
    print("MISS " + m)


def run_check(paths):
    r = subprocess.run(["bash", CHECK] + [paths[k] for k in ORDER], capture_output=True, text=True, timeout=900)
    names = set()
    for l in r.stdout.splitlines():
        if l.startswith("MISS "):
            names.add(l[5:].split(": ", 1)[0])
    if not re.search(r"^-- \d+/\d+ checks passed --$", r.stdout, re.M) or "Traceback" in r.stderr:
        names.add("CRASHED")
    return r.returncode, names


tmp = tempfile.mkdtemp(prefix="cepa-outbox-controls-")
rc, names = run_check(FILES)
(ok if rc == 0 and not names else miss)("unmutated copies pass the check" + ("" if not names else ": %s" % sorted(names)))


def one(m):
    kind, name, old, new, want = m
    want = want if want is not None else EXPECT.get(name)
    text = open(FILES[kind]).read()
    if text.count(old) != 1:
        return name, None, "anchor found %d times" % text.count(old), want
    d = os.path.join(tmp, name)
    os.makedirs(d)
    p = os.path.join(d, os.path.basename(FILES[kind]))
    open(p, "w").write(text.replace(old, new))
    paths = dict(FILES)
    paths[kind] = p
    rc, got = run_check(paths)
    return name, got, None if rc else "check stayed green", want


results = {}
with concurrent.futures.ThreadPoolExecutor(max_workers=min(8, os.cpu_count() or 4)) as ex:
    for name, got, why, want in ex.map(one, MUTANTS + REASON_MUTANTS):
        results[name] = got
        if why:
            miss("%s: %s" % (name, why))
        elif got != want:
            miss("%s: MISS set %s, want %s" % (name, sorted(got), sorted(want or [])))
            if os.environ.get("CEPA_CONTROLS_DUMP"):
                print("GOT %r: %r" % (name, sorted(got)))
        else:
            ok(name)

for leg in LEGS:
    own = [n for n, got in results.items() if got and all(c.startswith(leg + " ") for c in got)]
    (ok if own else miss)("leg %s has a mutant only its cases kill" % leg)

shutil.rmtree(tmp, ignore_errors=True)
print("-- %d/%d controls passed --" % (passed, passed + failed))
sys.exit(1 if failed else 0)
PY
