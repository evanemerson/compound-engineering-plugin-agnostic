import json,glob,os,collections,re,sys
P='/home/evan/.local/share/orca/claude-profiles/*/home/projects/*'
since=1796112000  # 2026-12-01T00:00Z
agg=collections.defaultdict(lambda:[0,0,0,0])  # weighted_in, out, calls, files
SEEN=set()
def add(key,f):
    try:
        for line in open(f):
            if '"usage"' not in line: continue
            d=json.loads(line)
            if d.get('type')!='assistant': continue
            m=d.get('message',{}); u=m.get('usage') or {}
            mid=m.get('id') or d.get('requestId')
            if mid in SEEN: continue
            SEEN.add(mid)
            w=u.get('input_tokens',0)+1.25*u.get('cache_creation_input_tokens',0)+0.1*u.get('cache_read_input_tokens',0)
            k=(key, m.get('model','?'))
            agg[k][0]+=w; agg[k][1]+=u.get('output_tokens',0); agg[k][2]+=1
    except Exception: pass
for proj in glob.glob(P):
    kind='bot' if '-orca-bots-' in proj else ('lane' if '-orca-workspaces-' in proj else 'other')
    for f in glob.glob(proj+'/*.jsonl'):
        if os.path.getmtime(f)<since: continue
        add(('main',kind),f)
    for f in glob.glob(proj+'/*/subagents/*.jsonl'):
        if os.path.getmtime(f)<since: continue
        meta=f[:-6]+'.meta.json'
        at='?'
        try: at=json.load(open(meta)).get('agentType','?')
        except Exception: pass
        fam=re.sub(r':[^:]+$','',at) if at.startswith('cepa:') else at
        add(('sub:'+fam,kind),f)
rows=sorted(agg.items(),key=lambda kv:-kv[1][0])
tot_w=sum(v[0] for v in agg.values()); tot_o=sum(v[1] for v in agg.values())
print('total weighted input %.1fM, output %.1fM'%(tot_w/1e6,tot_o/1e6))
for (k,model),v in rows[:30]:
    print('%-45s %-8s %-18s win=%7.1fM (%4.1f%%) out=%6.2fM (%4.1f%%) calls=%d'%(k[0][:45],k[1],model.replace('claude-',''),v[0]/1e6,100*v[0]/tot_w,v[1]/1e6,100*v[1]/tot_o,v[2]))
