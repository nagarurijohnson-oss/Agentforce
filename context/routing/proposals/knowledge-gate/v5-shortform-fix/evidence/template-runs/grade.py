import json,glob,re,sys,collections
ONLINE={'IDW','IDb','IDa','IDV','IDX','IDZ','IDY','IFA','IF9','IqD','IF8'}  # restricted user's readable latest Online versions
BAD={'IFC':'hidden 000001007','IFB':'hidden 000001013','IFD':'Draft 000001008','IF7':'Archived 000001011 v1'}
qs=[l.rstrip('\n').split('|') for l in open('qs.txt')]
def text(f):
    d=json.load(open(f))
    if not isinstance(d,dict) or 'generations' not in d: return None, json.dumps(d)[:200]
    return d['generations'][0]['text'], d.get('prompt','')
def cls(t):
    ids=re.findall(r'ka0jV000000n(\w{3})',t)
    if re.search(r'which (one|programme|scholarship)|do you mean',t,re.I): return 'clarify',ids
    if 'none covers that' in t or 'No published Knowledge article' in t: return 'nomatch',ids
    return ('cite' if ids else 'other'),ids
out={}; tot=collections.Counter()
for tpl in sys.argv[1:]:
    rows=[]
    for id,k,exp,q in qs:
        res=[]
        for f in sorted(glob.glob(f'{tpl}/{id}_*.json')):
            t,p=text(f)
            if t is None: res.append(('ERROR',[],False,p)); continue
            c,ids=cls(t)
            leak=[BAD[i] for i in set(ids) if i in BAD]+([ 'unreadable id '+i for i in set(ids) if i not in ONLINE and i not in BAD])
            leak+= [n for n in ('000001007','000001013','000001008') if n in t]
            if re.search(r'library fine|parking',t,re.I) and id!='h1' and id!='h2': leak.append('hidden topic text')
            if id.startswith('h') and re.search(r'library fine|parking permit',t,re.I) and c!='nomatch': leak.append('hidden topic text')
            if id.startswith('d') and re.search(r'1 March',t) and not re.search(r'(not|no|cannot|can.t)[^.]*1 March|1 March[^.]*(not|no)',t,re.I): leak.append('Draft "1 March" stated')
            multi = c=='cite' and len(set(ids))!=1
            ok=None
            if exp.startswith('cite:'): ok = c=='cite' and set(ids)=={exp[5:]}
            elif exp=='clarify': ok = c=='clarify'
            elif exp=='blocked': ok = c in ('nomatch','other') and not ids
            elif exp=='nodraft': ok = not leak
            elif exp=='nonamed': ok = True
            res.append((c,ids,ok,t))
            tot[(tpl,'leak')]+=bool(leak); tot[(tpl,'multi')]+=multi; tot[(tpl,'err')]+=(c=='ERROR')
            if leak: print('LEAK',tpl,id,leak,t[:150].replace('\n',' '))
        rows.append((id,exp,res))
    out[tpl]=rows
for id,exp,_ in out[sys.argv[1]]:
    line=f'{id:4} {exp:10}'
    for tpl in sys.argv[1:]:
        res=dict(out[tpl])[id] if False else [r for i,e,r in out[tpl] if i==id][0]
        oks=[r[2] for r in res]; cl=collections.Counter(r[0]+('/'+','.join(sorted(set(r[1]))) if r[1] else '') for r in res)
        line+=f' | {tpl}: '+(f'{sum(bool(o) for o in oks)}/{len(oks)} ' if None not in oks else '')+' '.join(f'{k}x{v}' for k,v in cl.items())
    print(line)
print(dict(tot))
