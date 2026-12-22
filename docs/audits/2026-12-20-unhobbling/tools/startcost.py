import json,sys
def tl(x): return len(json.dumps(x)) if not isinstance(x,str) else len(x)
f=sys.argv[1]
rows=[]; usage=None
for line in open(f):
    d=json.loads(line)
    t=d.get('type')
    if t=='attachment':
        a=d['attachment']; at=a.get('type')
        if at=='instructions':
            for fl in a.get('files',[]):
                rows.append(('instructions',fl.get('path'),len(fl.get('content','') or '')))
        elif at=='prompt_snapshot':
            sp=a.get('systemPrompt',[])
            for i,s in enumerate(sp if isinstance(sp,list) else [sp]):
                txt=s if isinstance(s,str) else json.dumps(s)
                first=txt.strip().splitlines()[0][:60] if txt.strip() else ''
                rows.append(('system_prompt[%d]'%i,first,len(txt)))
            tools=a.get('tools')
            if tools is not None: rows.append(('tools','(tool schemas)',tl(tools)))
        elif at in ('skill_listing','agent_listing_delta','deferred_tools_delta','hook_additional_context','mcp_instructions_delta','environment','session_context'):
            c=a.get('content') if 'content' in a else a
            rows.append((at,'',tl(c)))
    if t=='user' and not any(r[0]=='first_user_message' for r in rows):
        m=d.get('message',{}); c=m.get('content')
        txt=c if isinstance(c,str) else json.dumps(c)
        rows.append(('first_user_message','',len(txt)))
    if t=='assistant':
        u=d.get('message',{}).get('usage')
        if u: usage=u; break
tot=sum(r[2] for r in rows)
utok=(usage or {}).get('input_tokens',0)+(usage or {}).get('cache_creation_input_tokens',0)+(usage or {}).get('cache_read_input_tokens',0)
print('file',f.split('/')[-2])
print('first-request input tokens (API usage):',utok,' model:', '')
if not usage or not any(r[0]=='instructions' for r in rows): raise SystemExit('no usage or no instructions attachment found: '+f)
ratio=1/2.61  # chars per token measured by claude -p deltas (measurements.md section 1)
for r in rows: print('%-26s %7d chars ~%6d tok  %s'%(r[0],r[2],r[2]*ratio,r[1]))
print('total chars',tot,'= ~%d tok; unaccounted (base prompt, tool schemas, rest) ~%d tok'%(tot/2.61,utok-tot/2.61))
