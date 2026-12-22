"""December token spend by where it was spent (main session kind, subagent type, model).
Dedupes by (message id, requestId) across every profile copy and keeps the LAST usage seen for an id
(streaming writes several lines per message). Filters on each message's own timestamp.
Prints files read, lines that failed to parse, and messages with no id, so nothing drops silently."""
import json,glob,os,collections,re
H=os.path.expanduser('~'); SINCE='2026-12-01'
last={}; files=bad=noid=0
def scan(key,f):
    global files,bad,noid
    files+=1
    try: fh=open(f)
    except OSError: bad+=1; return
    for line in fh:
        if '"usage"' not in line: continue
        try: d=json.loads(line)
        except ValueError: bad+=1; continue
        if d.get('type')!='assistant' or (d.get('timestamp') or '')<SINCE: continue
        m=d.get('message') or {}; u=m.get('usage')
        if not u: continue
        mid=(m.get('id'),d.get('requestId'))
        if mid==(None,None): noid+=1; continue
        last[mid]=(key,m.get('model','?'),u)
for proj in glob.glob(H+'/.local/share/orca/claude-profiles/*/home/projects/*')+glob.glob(H+'/.claude/projects/*'):
    kind='bot' if '-orca-bots-' in proj else ('lane' if '-orca-workspaces-' in proj else 'other')
    for f in glob.glob(proj+'/*.jsonl'): scan(('main',kind),f)
    for f in glob.glob(proj+'/*/subagents/*.jsonl'):
        at='?'
        try: at=json.load(open(f[:-6]+'.meta.json')).get('agentType','?')
        except (OSError,ValueError): pass
        fam=at.rsplit(':',1)[0] if at.startswith('cepa:') else at.split(':')[0]
        scan(('sub:'+fam,kind),f)
grp=collections.defaultdict(lambda:[0.0,0,0])
for key,model,u in last.values():
    w=u.get('input_tokens',0)+1.25*u.get('cache_creation_input_tokens',0)+0.1*u.get('cache_read_input_tokens',0)
    g=('main '+key[1]) if key[0]=='main' else key[0][4:]
    grp[g][0]+=w; grp[g][1]+=u.get('output_tokens',0); grp[g][2]+=1
tw=sum(v[0] for v in grp.values()); to=sum(v[1] for v in grp.values())
print('files %d, unparsable lines %d, messages without id %d, unique messages %d'%(files,bad,noid,len(last)))
print('total weighted input %.0fM, output %.1fM'%(tw/1e6,to/1e6))
for k,v in sorted(grp.items(),key=lambda kv:-kv[1][0]): print('%-24s %5.1f%% in  %5.1f%% out  calls %d'%(k,100*v[0]/tw,100*v[1]/to,v[2]))
