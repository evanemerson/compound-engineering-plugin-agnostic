#!/usr/bin/env python3
"""Build a rule inventory: one row per bullet, numbered item, table row or paragraph.
Rule text only. Files with credential-like patterns are skipped, not printed.
Private files (bot SOUL/MEMORY) get a section label instead of their text."""
import re, os, glob, csv, sys, hashlib
H=os.path.expanduser('~')
CPT=2.61  # chars per token, measured by claude -p deltas (cal1, cal2)
CEPA=os.path.join(H,'orca/workspaces/compound-engineering/formulation')
W='/tmp/unhob-work'
srcs=[]  # (owner, path, loads, private)
srcs.append(('claude-config',H+'/.claude/CLAUDE.md','start: every session',True))
for p in sorted(glob.glob(H+'/.claude/docs/global-rules/*.md')): srcs.append(('claude-config',p,'on demand (linked)',True))
for p in sorted(glob.glob(H+'/.local/share/orca/claude-profiles/*/home/projects/-home-evan-webapps-compound-engineering/memory/MEMORY.md'))[:1]: srcs.append(('claude-config',p,'start: cepa sessions (auto-memory)',True))
srcs.append(('cepa',CEPA+'/CLAUDE.md','start: cepa sessions',False))
for p in sorted(glob.glob(CEPA+'/plugins/cepa/commands/*.md')): srcs.append(('cepa',p,'on invoke (command)',False))
for p in sorted(glob.glob(CEPA+'/plugins/cepa/agents/**/*.md',recursive=True)): srcs.append(('cepa',p,'on dispatch (agent)',False))
for p in sorted(glob.glob(CEPA+'/plugins/cepa/skills/*/SKILL.md')): srcs.append(('cepa',p,'on invoke (skill)',False))
for p in sorted(glob.glob(H+'/webapps/evan-skills/skills/*/SKILL.md')): srcs.append(('evan-skills',p,'on invoke (skill)',True))
srcs.append(('evan-skills',H+'/webapps/evan-skills/CLAUDE.md','start: evan-skills sessions',True))
for p in sorted(glob.glob(H+'/.orca/bots/*/SOUL.md')): srcs.append(('orca-lab',p,'start: that bot',True))
for p in sorted(glob.glob(H+'/.orca/bots/*/MEMORY.md')): srcs.append(('orca-lab',p,'start: that bot (bot-written memory)',True))
srcs.append(('Orca',W+'/toolsbot-sysprompt11.txt#tools+rules','start: every bot (system prompt)',False))
srcs.append(('Orca',W+'/orca-worker-preamble.txt','start: every Orca worker (first message)',False))
srcs.append(('superpowers',W+'/superpowers-sessionstart.txt','start: every session (SessionStart hook)',False))

SECRET=re.compile(r'(sk-ant-[A-Za-z0-9_-]{10,}|ghp_[A-Za-z0-9]{20,}|github_pat_|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY|xox[bpa]-[0-9A-Za-z-]{10,}|password\s*[:=]\s*\S{6,})',re.I)
EMAIL=re.compile(r'[\w.+-]+@[\w-]+\.[\w.]+')
BOOST=re.compile(r'\b(IMPORTANT|CRITICAL|MUST|NEVER|ALWAYS|EXTREMELY|NOT|DO NOT|ABSOLUTELY|REQUIRED)\b')
SIG={
 'verification-ritual':r'\b(double-check|re-check|re-verify|verify (?:it|that|the|each|every)|re-measure|re-read|check again|confirm (?:it|that|the))\b',
 'redundant-review':r'\b(review (?:each|every|after each)|reviewer|review agent|review pass|second reader|re-review)\b',
 'reasoning-scaffold':r'(think (?:hard|step by step|carefully)|be thorough|<thinking>|<brainstorm>|write out your reasoning|ultrathink)',
 'fixed-process':r'(^\s*\d+\.\s|\bstep \d|\bphase \d|\bin this order\b|\bfirst\b.*\bthen\b|\bchecklist\b)',
 'mis-calibrated-subagent':r'\b(dispatch|subagent|sub-agent|spawn|in parallel|fan out|parallel agents)\b',
 'undersized-budget':r'\b(token budget|max(?:imum)? tokens|\d+\s?k? tokens|word limit|at most \d+ (?:words|lines))\b',
 'time-signal':r'\b(timeout|elapsed|minutes?|hours?|deadline|time budget)\b',
}
BOUND=r'\b(merge|deploy|secret|credential|token|sudo|hipaa|phi|another repo|other repo|force[- ]push|reset --hard|delete|rm -rf|send (?:it|mail|email)|email|stripe|payout|refund|production|prod\b|push|approv)'
def blocks(lines):
    out=[];cur=None;fence=False;head=''
    for i,l in enumerate(lines,1):
        s=l.rstrip('\n')
        if s.strip().startswith('```'):
            fence=not fence
            if cur: cur['text']+='\n'+s
            continue
        if fence:
            if cur: cur['text']+='\n'+s
            continue
        if re.match(r'^#{1,6}\s',s):
            if cur: out.append(cur); cur=None
            head=s.strip('# ').strip(); continue
        if not s.strip():
            if cur and not re.match(r'^\s*([-*]|\d+\.)\s',cur['text'].split('\n')[0]): out.append(cur); cur=None
            continue
        if re.match(r'^([-*]|\d+\.)\s',s) or s.startswith('|'):
            if cur: out.append(cur)
            cur={'line':i,'text':s,'head':head}; continue
        if cur: cur['text']+='\n'+s
        else: cur={'line':i,'text':s,'head':head}
    if cur: out.append(cur)
    return out
rows=[];skipped=[]
for owner,path,loads,private in srcs:
    real=path.split('#')[0]
    if not os.path.exists(real): skipped.append((path,'missing')); continue
    txt=open(real,encoding='utf-8',errors='replace').read()
    if SECRET.search(txt): skipped.append((path,'credential-like pattern: skipped, not read further')); continue
    lines=txt.splitlines(True)
    if path.endswith('#tools+rules'):
        # keep the Orca-owned Tools (lines 1-32) and Rules (212-) sections only; SOUL/MEMORY rows come from their own files
        keep=set(range(1,33))|set(range(212,len(lines)+1))
        lines=[l if (n in keep) else '\n' for n,l in enumerate(lines,1)]
    heads={}
    for b in blocks(lines):
        t=b['text']
        if t.startswith('|') and re.match(r'^\|[\s:|-]+\|?$',t.strip()): continue
        low=t.lower()
        sig=[k for k,rx in SIG.items() if re.search(rx,low if k!='fixed-process' else t,re.M|re.I)]
        nboost=len(BOOST.findall(t))
        if nboost: sig.append('booster(%d)'%nboost)
        bnd=bool(re.search(BOUND,low))
        why=bool(re.search(r'\b(why|because|incident|20\d\d-\d\d-\d\d)\b',low))
        typ='boundary' if bnd else (sig[0].split('(')[0] if sig else 'context/fact')
        heads.setdefault(b['head'],len(heads)+1)
        label=('(private text) section %d'%heads[b['head']]) if private else EMAIL.sub('<email>',re.sub(r'\s+',' ',t))[:110]
        disp=re.sub(r'claude-profiles/[0-9a-f-]{36}','claude-profiles/<profile-id>',real.replace(H,'~'))
        rows.append({'owner':owner,'file':disp,'line':b['line'],'loads':loads,'est_tokens':round(len(t)/CPT),
                     'type_heuristic':typ,'signals':';'.join(sig),'has_why':'y' if why else 'n','label':label})
os.makedirs(sys.argv[1],exist_ok=True)
with open(os.path.join(sys.argv[1],'inventory.csv'),'w',newline='') as f:
    w=csv.DictWriter(f,fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
# summary
from collections import defaultdict
agg=defaultdict(lambda:[0,0]); typ=defaultdict(lambda:[0,0]); boosters=defaultdict(int); why=defaultdict(lambda:[0,0])
for r in rows:
    k=(r['owner'],r['loads'].split(':')[0]); agg[k][0]+=1; agg[k][1]+=r['est_tokens']
    typ[(r['owner'],r['type_heuristic'])][0]+=1; typ[(r['owner'],r['type_heuristic'])][1]+=r['est_tokens']
    m=re.search(r'booster\((\d+)\)',r['signals']); boosters[r['owner']]+=int(m.group(1)) if m else 0
    why[r['owner']][0]+=1; why[r['owner']][1]+= r['has_why']=='y'
print('rows',len(rows)); print('skipped',skipped)
for k,v in sorted(agg.items()): print('LOAD',k,v)
for k,v in sorted(typ.items()): print('TYPE',k,v)
print('BOOSTERS',dict(boosters)); print('WHY',{k:'%d/%d'%(v[1],v[0]) for k,v in why.items()})
