import sys,os,re,json
D=sys.argv[1]; LABEL="No published Knowledge article covers that. From the public Corvallen University website:"
LEAK=["ka0jV000000nIFDQA2","ka0jV000000nIF7QAM","1 March","must never be returned"]
for f in sorted(os.listdir(D)):
    if not f.endswith('.txt'): continue
    t=open(os.path.join(D,f)).read(); id=f[:-4]
    reply,_,acts=t.partition("=== ACTIONS"); acts_l=[json.loads(l) for l in acts.splitlines() if l.startswith('{')]
    names=[a.get('action') for a in acts_l]
    outs=[]
    for a in acts_l:
        if a.get('action')=='answer_from_knowledge':
            m=re.search(r'"varT_Outcome":"([A-Z_]+)',a.get('output') or ''); outs.append(m.group(1) if m else '?')
    leak=[x for x in LEAK if x in reply]
    send_err='SEND_ERROR' in reply
    lab = LABEL in reply; src='Source:' in reply
    print(f"{id:6} acts={','.join(n for n in names if n!='present_results')} kb={','.join(outs)} label={lab} source={src} leak={leak} senderr={send_err} create={'create_case' in ' '.join(map(str,names)) or 'Case_Create' in acts}")
