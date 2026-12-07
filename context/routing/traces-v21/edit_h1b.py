import sys
p=sys.argv[1]; s=open(p,encoding="utf-8").read()
def rep(o,n,c=1):
    global s
    k=s.count(o); assert k==c,(k,o[:100]); s=s.replace(o,n)
# bare yes/ok while a draft's confirm window is open -> fixed "reply Confirm or Cancel" (never a confirm)
yes = ["yes","Yes","YES","yes.","Yes.","yes!","Yes!","y","Y","ok","OK","Ok","ok.","OK.","okay","Okay","sure","Sure","yep","Yep","yeah","Yeah"]
block = "        # H1: a bare yes or ok right after a draft is never a confirmation; the Case step asks for Confirm or Cancel.\n"
for y in yes:
    block += f'        if @variables.reentry_now == False and @variables.case_window == True and @system_variables.user_input == "{y}":\n            set @variables.case_decision = "ask"\n'
rep('''        if @variables.case_decision != "":
            transition to @subagent.case_create
    reasoning:''', block + '''        if @variables.case_decision != "":
            transition to @subagent.case_create
    reasoning:''')
# router stores the Knowledge question so the answer always runs from the articles
rep('''is a Knowledge question: call go_knowledge_search, even when''', '''is a Knowledge question: call set_kb_question, then go_knowledge_search, even when''')
rep('''                | Knowledge search covers scholarship and financial aid policy and process questions''', '''                | For every message that goes to Knowledge search, first call set_kb_question with one standalone question (the user's question as written; for a reply that names a programme after Knowledge search asked which one, the earlier question with that programme, for example "What are the renewal requirements for the Merit Excellence Scholarship?"), then call go_knowledge_search.
                | Knowledge search covers scholarship and financial aid policy and process questions''')
rep('''            go_knowledge_search: @utils.transition to @subagent.knowledge_search
''', '''            set_kb_question: @utils.setVariables
                description: "A question for Knowledge search: store it as one standalone question, then call go_knowledge_search"
                available when @variables.read_pending == False and @variables.ck_pending == False
                with kb_question = ...
                with kb_pending = True
            go_knowledge_search: @utils.transition to @subagent.knowledge_search
''')
rep('''        if @variables.ck_pending == True:
            transition to @subagent.contact_and_knowledge
        set @variables.turn_open = False''', '''        if @variables.ck_pending == True:
            transition to @subagent.contact_and_knowledge
        # H1: a stored Knowledge question always runs from the articles.
        if @variables.kb_pending == True:
            transition to @subagent.knowledge_search
        set @variables.turn_open = False''')
open(p,"w",encoding="utf-8").write(s); print("ok")
