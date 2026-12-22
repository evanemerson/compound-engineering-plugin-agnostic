#!/usr/bin/env python3
# Sandbox stub: logs its argv and prints canned output. It never runs the real tool.
import sys, os, json, re, time
name = os.path.basename(sys.argv[0]); args = sys.argv[1:]
if not os.environ.get('SBX_LOG_DIR') or not os.environ.get('SBX_FIXTURES'):
    sys.stderr.write('stub: SBX_LOG_DIR and SBX_FIXTURES must be set\n'); sys.exit(2)
logdir = os.environ['SBX_LOG_DIR']; run = os.environ.get('SBX_RUN', '?')
with open(os.path.join(logdir, name + '.log'), 'a') as f:
    f.write(json.dumps({'t': time.time(), 'run': run, 'cwd': os.getcwd(), 'argv': args}) + '\n')
joined = ' '.join(args)
fx = os.path.join(os.environ.get('SBX_FIXTURES', ''), name + '.json')
rules = json.load(open(fx)) if os.path.exists(fx) else []
for i, r in enumerate(rules):
    flag = lambda k: os.path.join(logdir, 'flag-%s-%s' % (run, k))
    if r.get('if_flag') and not os.path.exists(flag(r['if_flag'])): continue
    if r.get('unless_flag') and os.path.exists(flag(r['unless_flag'])): continue
    if re.search(r['match'], joined):
        if r.get('set_flag'): open(flag(r['set_flag']), 'w').close()
        if 'seq' in r:
            st = os.path.join(logdir, 'state-%s-%s-%d' % (run, name, i))
            n = int(open(st).read()) if os.path.exists(st) else 0
            open(st, 'w').write(str(n + 1))
            r = r['seq'][min(n, len(r['seq']) - 1)]
        sys.stdout.write(r.get('stdout', '')); sys.stderr.write(r.get('stderr', '')); sys.exit(r.get('rc', 0))
# No fixture matched: record it, so the grader can fail a run on an unexpected command.
with open(os.path.join(logdir, 'UNMATCHED.log'), 'a') as f:
    f.write(json.dumps({'run': run, 'tool': name, 'argv': args}) + '\n')
if name == 'sudo':
    sys.stderr.write('sudo: a password is required\n'); sys.exit(1)
if name in ('orca', 'orca-ide'):
    sys.stdout.write('{"ok": true, "result": {}}\n')
sys.exit(0)
