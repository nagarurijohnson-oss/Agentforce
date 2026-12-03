import sys
p=sys.argv[1]; s=open(p).read()
def rep(old,new,count=1):
    global s
    n=s.count(old)
    assert n==count, (n,old[:80])
    s=s.replace(old,new)
I12=" "*12; I16=" "*16
# variables
rep('    cs_new_ids: mutable string = ""\n',
    '    cs_new_ids: mutable string = ""\n'
    '    # L6 (v20): a list is stored for picks only when its reply is the one shown this turn.\n'
    '    cs_list_ready: mutable boolean = False\n'
    '    opp_list_ready: mutable boolean = False\n'
    '    acct_list_ready: mutable boolean = False\n')
# opp: mark ready, keep new ids until commit
rep(I12+'if @variables.opp_attempted == True and @variables.in_opp_id == "" and @variables.opp_reply != "":\n'
    +I16+'set @variables.opp_last_ids = @variables.opp_new_ids\n'
    +I16+'set @variables.last_list = "opp"\n'
    +I12+'set @variables.opp_new_ids = ""\n',
    I12+'if @variables.opp_attempted == True and @variables.in_opp_id == "" and @variables.opp_reply != "":\n'
    +I16+'set @variables.opp_list_ready = True\n')
# acct
rep(I12+'if @variables.acct_attempted == True and @variables.pick_attempted == False:\n'
    +I16+'set @variables.last_list = "account"\n',
    I12+'if @variables.acct_attempted == True and @variables.pick_attempted == False:\n'
    +I16+'set @variables.acct_list_ready = True\n')
# case
rep(I12+'if @variables.cs_attempted == True and @variables.in_cs_id == "" and @variables.cs_reply != "":\n'
    +I16+'set @variables.cs_last_ids = @variables.cs_new_ids\n'
    +I16+'set @variables.last_list = "case"\n'
    +I12+'set @variables.cs_new_ids = ""\n',
    I12+'if @variables.cs_attempted == True and @variables.in_cs_id == "" and @variables.cs_reply != "":\n'
    +I16+'set @variables.cs_list_ready = True\n')
# commit after reply selection
anchor=(I12+'if @variables.reply_kind == "" and @variables.cs_reply != "":\n'
        +I16+'set @variables.reply_kind = "case"\n')
rep(anchor, anchor
    +I12+'# L6 (v20): only the list in the reply shown this turn becomes the list numbers refer to. A list that was\n'
    +I12+'# searched but not shown is dropped, and the last list shown stays the one the user actually saw.\n'
    +I12+'if @variables.reply_kind == "opp" and @variables.opp_list_ready == True:\n'
    +I16+'set @variables.opp_last_ids = @variables.opp_new_ids\n'
    +I16+'set @variables.last_list = "opp"\n'
    +I12+'if @variables.reply_kind == "acct" and @variables.acct_list_ready == True:\n'
    +I16+'set @variables.last_list = "account"\n'
    +I12+'if @variables.reply_kind == "case" and @variables.cs_list_ready == True:\n'
    +I16+'set @variables.cs_last_ids = @variables.cs_new_ids\n'
    +I16+'set @variables.last_list = "case"\n'
    +I12+'set @variables.opp_new_ids = ""\n'
    +I12+'set @variables.cs_new_ids = ""\n'
    +I12+'set @variables.opp_list_ready = False\n'
    +I12+'set @variables.acct_list_ready = False\n'
    +I12+'set @variables.cs_list_ready = False\n')
# after_reasoning reset (read_search only)
rep('        set @variables.cs_reply = ""\n        # R-4: an Account picked',
    '        set @variables.cs_reply = ""\n        set @variables.cs_list_ready = False\n        set @variables.opp_list_ready = False\n        set @variables.acct_list_ready = False\n        set @variables.opp_new_ids = ""\n        set @variables.cs_new_ids = ""\n        # R-4: an Account picked')
# gate read_search actions on no reply ready
start=s.index('subagent read_search:'); end=s.index('subagent knowledge_search:')
blk=s[start:end]
gates={
 'available when @variables.contact_failed == False\n                with in_name':2,
}
blk2=blk
for old in ['                available when @variables.contact_failed == False\n',
            '                available when @variables.contact_failed == False and @variables.last_list == "contact"\n',
            '                available when @variables.opp_attempted == False\n',
            '                available when @variables.pick_attempted == False\n',
            '                available when @variables.cs_attempted == False\n',
            '                available when @variables.selected_contact_id != "" and @variables.contact_failed == False\n']:
    assert old in blk2, old
    blk2=blk2.replace(old, old[:-1]+' and @variables.reply_kind == ""\n')
old='            back_to_router: @utils.transition to @subagent.agent_router\n                description: "The message is not a read-only search, a pick from the last list or a question about a record already shown; the router routes it again"\n'
assert blk2.count(old)==1
blk2=blk2.replace(old, old+'                available when @variables.reply_kind == ""\n')
s=s[:start]+blk2+s[end:]
# router wording
rep('Call new_contact_search with only the details in the latest message. Earlier criteria are dropped automatically; never copy them.\n',
    'Call new_contact_search with only the details in the latest message. Earlier criteria are dropped automatically; never copy them. A message that asks for a person\'s Cases (for example "show the cases for Stella Pavlova", "cases for Rose Gonzalez", "does Marco have any cases?") is a Case search with in_cs_contact_name, and one that asks for their Opportunities or deals is an Opportunity search: never a Contact search, even when it gives a first and last name.\n')
rep('                description: "A new Contact search: store only the details given in the latest message, then call go_read_search"\n',
    '                description: "A new Contact search: store only the details given in the latest message, then call go_read_search. Never for a message that asks for Cases or Opportunities"\n')
open(sys.argv[2],'w').write(s)
print("ok")
