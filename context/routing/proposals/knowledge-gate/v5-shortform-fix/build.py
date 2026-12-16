import re,sys,random,base64
src='/tmp/build-b51a6ffe-1162-447e-9b59-6e18e92c9462/work/Agentforce/context/routing/proposals/knowledge-gate/v4-g5-fix/CRA_Knowledge_Answer_Gated.genAiPromptTemplate-meta.xml'
x=open(src).read()
vers=re.findall(r'(<templateVersions>.*?</templateVersions>)',x,re.S)
v4=[v for v in vers if '=_4</versionIdentifier>' in v][0]
c4=re.search(r'<content>(.*?)</content>',v4,re.S).group(1)
Q='&quot;'
P={'Merit Excellence Scholarship':['merit','Merit','MERIT'],
 'Need-Based Opportunity Grant':['need-based','Need-Based','Need-based','NEED-BASED'],
 'STEM Futures Scholarship':['STEM','stem','Stem'],
 'Arts and Humanities Scholarship':['arts','Arts','ARTS','humanities','Humanities','HUMANITIES'],
 'Graduate Research Scholarship':['graduate','Graduate','GRADUATE'],
 'International Student Scholarship':['international','International','INTERNATIONAL'],
 'Athletic Scholarship':['athlet','Athlet','ATHLET']}
def cond(terms): return ' or '.join(f'{Q} {t}{Q} in qs' for t in terms)
allterms=[t for ts in P.values() for t in ts]
det='{% set qs = '+Q+' '+Q+' ~ Input.question %}'
named=('{% if '+cond(allterms)+' %}\n\nPROGRAMME NAMED IN THE QUESTION (found by exact text match, so Rule 3 does not apply and Rule 2 decides)'
 + ''.join('{% if '+cond(ts)+' %}\n- '+n+'{% endif %}' for n,ts in P.items()) + '{% endif %}')
a='\n\nRULES\n'
assert c4.count(a)==1
c5=c4.replace(a, named+a,1)
r3s=c5.index('Rule 3. Unnamed question.'); r4=c5.index('Rule 4. No match.')
c5=c5[:r3s]+'{% if '+cond(allterms)+' %}{% else %}'+c5[r3s:r4]+'{% endif %}'+c5[r4:]
# detection set placed at the very start of content
c5=det+c5
assert c5.count('Rule 3. Unnamed question.')==1
open('content_v4.txt','w').write(c4); open('content_v5.txt','w').write(c5)
def newver(c,ident):
    v=re.sub(r'<content>.*?</content>','<content>'+c.replace('\\','\\\\')+'</content>',v4,flags=re.S) if False else v4.replace(c4,c)
    return v.replace(re.search(r'<versionIdentifier>(.*?)</',v4).group(1),ident)
h='rUiywjdlN25v5tqsIb0jgsukj4E3xF288eJfL1NBTuo='
# 1) real _5 file: all 4 versions + _5 active
v5=newver(c5,h+'_5')
real=x.replace(vers[-1],vers[-1]+'\n    '+v5.strip(),1).replace(h+'_4</activeVersionIdentifier>',h+'_5</activeVersionIdentifier>')
real=real.replace('<description>Knowledge gate (proposal)','<description>Knowledge gate (proposal)',1)
open('CRA_Knowledge_Answer_Gated.genAiPromptTemplate-meta.xml','w').write(real)
# 2) test-only candidate: one version, new name
random.seed(5); ch=base64.b64encode(bytes(random.getrandbits(8) for _ in range(32))).decode()
cv=newver(c5,ch+'_1')
cand=x
for v in vers: cand=cand.replace(v,'',1)
cand=re.sub(r'(\s*)</GenAiPromptTemplate>', '\n    '+cv.strip()+r'\n</GenAiPromptTemplate>',cand)
cand=cand.replace(h+'_4</activeVersionIdentifier>',ch+'_1</activeVersionIdentifier>')
cand=cand.replace('<developerName>CRA_Knowledge_Answer_Gated</developerName>','<developerName>CRA_Knowledge_Answer_Gated_Cand5</developerName>')
cand=cand.replace('<masterLabel>Knowledge Answer (Gated)</masterLabel>','<masterLabel>Knowledge Answer (Gated) Candidate 5 TEST ONLY</masterLabel>')
cand=re.sub(r'<description>.*?</description>','<description>TEST ONLY: unreferenced copy of CRA_Knowledge_Answer_Gated candidate _5, used to execute the candidate through Prompt Builder before any change to the real template. Not called by any flow or agent. Safe to delete.</description>',cand,count=1,flags=re.S)
import os; os.makedirs('cand/force-app/main/default/genAiPromptTemplates',exist_ok=True)
open('cand/force-app/main/default/genAiPromptTemplates/CRA_Knowledge_Answer_Gated_Cand5.genAiPromptTemplate-meta.xml','w').write(cand)
print(len(c4),len(c5)); print(real.count('<templateVersions>'), cand.count('<templateVersions>'))
