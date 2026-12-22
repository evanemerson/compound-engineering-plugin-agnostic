import json,glob,os,re,collections
# Lower bound: sees only top-level Skill and Read tool calls, not cat/sed/grep or subagent loads.
P=os.path.expanduser('~/.local/share/orca/claude-profiles/*/home/projects/*')
since=1796112000
sess=0; done=set(); hit=collections.Counter(); offs=collections.Counter()
for proj in glob.glob(P):
    for f in glob.glob(proj+'/*.jsonl'):
        if os.path.getmtime(f)<since or os.path.basename(f) in done: continue
        done.add(os.path.basename(f)); sess+=1; seen=set()
        for line in open(f):
            if 'autonomy' not in line: continue
            d=json.loads(line)
            if d.get('type')!='assistant': continue
            for c in d.get('message',{}).get('content',[]) or []:
                if c.get('type')!='tool_use': continue
                i=c.get('input',{})
                if c.get('name')=='Skill' and 'autonomy' in str(i.get('skill','')): seen.add('Skill:cepa:autonomy')
                if c.get('name')=='Read' and 'autonomy/SKILL.md' in str(i.get('file_path','')):
                    seen.add('Read:autonomy'); offs['full' if not i.get('offset') and not i.get('limit') else 'partial']+=1
        for s in seen: hit[s]+=1
print('main sessions since 12-01:',sess, dict(hit), 'read calls:',dict(offs))
