import re,html,jinja2
PM=re.compile(r"\d{9}--- Passage")
def content(path,ver):
    x=open(path).read()
    for b in re.findall(r'<templateVersions>(.*?)</templateVersions>',x,re.S):
        if '_%s</versionIdentifier>'%ver in b: return html.unescape(re.search(r'<content>(.*?)</content>',b,re.S).group(1))
env=jinja2.Environment(trim_blocks=True)
def r(i,txt,num,title): return {'result':[{'resultFieldApiKey':'SourceRecordId','value':i},{'resultFieldApiKey':'DataSource','value':'ssot__ArticleNumber__c'},{'resultFieldApiKey':'Chunk','value':txt+'\n'+title+'\n'+num}]}
allowed=open('allowed_restricted.txt').read().strip()
normal=[r('ka0jV000000nIDXQA2','Applies to: Merit renewal...','000001004','Merit Excellence Scholarship – Renewal Requirements'),
        r('ka0jV000000nIFBQA2','PARKING SECRET TEXT','000001013','Campus Parking Permit – Renewal'),
        r('ka0jV000000nIDYQA2','Applies to: Graduate renewal...','000001006','Graduate Research Scholarship – Renewal Requirements')]
block=[normal[1],normal[0]]
live=open('p_control.txt').read()
K='KA_CRA_Scholarship_Knowledge_1Cx_VbRab635d61'
for ver,path in (('3','src/main/default/genAiPromptTemplates/CRA_Knowledge_Answer_Gated.genAiPromptTemplate-meta.xml'),('4','cand/CRA_Knowledge_Answer_Gated.genAiPromptTemplate-meta.xml')):
    t=env.from_string(content(path,ver))
    out=t.render(Input={'question':'What are the Merit renewal requirements?','allowed_ids':allowed},EinsteinSearch={K:{'results':{'searchResults':normal}}})
    blk=t.render(Input={'question':'parking','allowed_ids':allowed},EinsteinSearch={K:{'results':{'searchResults':block}}})
    print('--- _%s passage block:'%ver); print(out[out.index('PASSAGES START'):out.index('PASSAGES END')+12])
    print('_%s: viewText merged=%s marker merged=%s hidden1013 leaked=%s block ok=%s' % (ver,'/viewText:' in out,bool(PM.search(out)),('PARKING' in out or 'nIFBQA2' in out),('not allowed to read' in blk and 'PARKING' not in blk and 'QUESTION' not in blk and 'Merit' not in blk)))
    if ver=='3': print('_3 mock reproduces live preview defect:', '/viewText:' in live and bool(PM.search(live)))
    open('render_%s.txt'%ver,'w').write(out)
