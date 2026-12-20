import json,glob,os,re,sys,collections
P='/home/evan/.local/share/orca/claude-profiles/*/home/projects/*/*.jsonl'
cnt=collections.Counter()
for f in glob.glob(P)+glob.glob('/home/evan/.claude/projects/*/*.jsonl'):
    try:
        if os.path.getmtime(f)<1764547200: continue  # since 2025-12-01 epoch guard (all recent)
        first=None;ts=None
        with open(f) as fh:
            for line in fh:
                if '"type": "user"' not in line and '"type":"user"' not in line: continue
                d=json.loads(line)
                if d.get('type')!='user': continue
                c=d['message']['content']; txt=c if isinstance(c,str) else ' '.join(x.get('text','') for x in c if isinstance(x,dict))
                first=txt[:400]; ts=d.get('timestamp','')[:7]; break
        if not first: continue
        if 'You are working inside Orca' in first and 'dispatched worker' in first: k='orca worker'
        elif re.search(r'\bcoord@main\b',first[:120]): k='terminal coord@main'
        elif re.search(r'\bcoord@[\w-]+',first[:120]): k='terminal coord@<wt>'
        elif re.search(r'\btab\d+@',first[:120]): k='terminal tabN worker'
        elif '/.orca/bots/' in f.replace('-','/') or '-orca-bots-' in f: k='bot'
        else: k='other/solo'
        cnt[(ts,k)]+=1
    except Exception as e: pass
for k in sorted(cnt): print(k,cnt[k])
