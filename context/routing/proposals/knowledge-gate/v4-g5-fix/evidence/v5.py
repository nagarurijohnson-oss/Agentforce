import sys
OLD2='Rule 2. Named programme. If the question names a programme by its full name or a short form listed above, use only'
NEW2='Rule 2. Named programme. If the question contains a programme\'s full name or one of its short forms listed above, in any capitalisation and anywhere in the question, it names that programme: for example, When is the arts deadline? names the Arts and Humanities Scholarship, What are the graduate renewal rules? names the Graduate Research Scholarship, and What is the merit renewal GPA? names the Merit Excellence Scholarship. Then use only'
OLD3='Rule 3. Unnamed question. If the question names no programme, collect'
NEW3='Rule 3. Unnamed question. Apply this rule only when the question contains none of the full names or short forms listed in PROGRAMMES; otherwise Rule 2 applies and this rule is skipped. If the question names no programme, collect'
EX=[('the question How do I appeal? matches','the question How do I appeal?, which names no programme, matches'),
    ('The question What are the renewal requirements? matches','The question What are the renewal requirements?, which names no programme, matches'),
    ('The question When is the deadline? matches','The question When is the deadline?, which names no programme, matches')]
def v4(p):
    p=p.replace('/viewText:','/view\nText:').replace('--- Passage','\n--- Passage')
    for o,n in [(OLD2,NEW2),(OLD3,NEW3)]+EX:
        assert p.count(o)==1,o; p=p.replace(o,n)
    return p
for f in sys.argv[1:]:
    open(f.replace('.ctl.','.v5.'),'w').write(v4(open(f).read()))
