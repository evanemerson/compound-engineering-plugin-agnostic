"""Classify transcripts by session role from the first real user message.
Strips <system-reminder> blocks (they carry CLAUDE.md, whose own example reads 'You are tab1@...'),
then searches the rest of the first user message.
Prints files with no user message and parse errors, so nothing drops silently."""
import json,glob,os,re,sys,collections
H=os.path.expanduser('~')
FILES=glob.glob(H+'/.local/share/orca/claude-profiles/*/home/projects/*/*.jsonl')+glob.glob(H+'/.claude/projects/*/*.jsonl')
cnt=collections.Counter(); seen=set(); nouser=errs=dups=0
for f in FILES:
    sid=os.path.basename(f)
    if sid in seen: dups+=1; continue
    seen.add(sid)
    first=None;ts=None
    try:
        with open(f) as fh:
            for line in fh:
                if '"user"' not in line: continue
                try: d=json.loads(line)
                except ValueError: errs+=1; continue
                if d.get('type')!='user': continue
                c=(d.get('message') or {}).get('content')
                txt=c if isinstance(c,str) else ' '.join(x.get('text','') for x in (c or []) if isinstance(x,dict))
                if not txt.strip(): continue
                first=txt; ts=(d.get('timestamp') or '')[:7]; break
    except OSError: errs+=1; continue
    if not first: nouser+=1; continue
    # drop injected context (CLAUDE.md, memory, hook text) so its examples do not count as a role
    first=re.sub(r'<system-reminder>.*?</system-reminder>','',first,flags=re.S).strip()
    if not first: nouser+=1; continue
    if '-orca-bots-' in f: k='bot'   # bot chats quote worker prompts ("You are tab214@..."), so path first
    elif 'You are working inside Orca' in first and 'dispatched worker' in first: k='orca worker'
    elif re.search(r'\bYou are coord@main\b',first): k='terminal coord@main'
    elif re.search(r'\bYou are coord@[\w.-]+',first): k='terminal coord@<wt>'
    elif re.search(r'\bYou are tab\d+@',first): k='terminal tabN worker'
    else: k='other/solo'
    cnt[(ts or 'no-ts',k)]+=1
for k in sorted(cnt):
    if k[0]>='2026-10' or k[0]=='no-ts': print(k,cnt[k])
print('files',len(FILES),'duplicate session ids skipped',dups,'no user message',nouser,'parse errors',errs)
