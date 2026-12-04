import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
def rep(old, new, count=1):
    global s
    n = s.count(old)
    assert n == count, (n, old[:120])
    s = s.replace(old, new)

V = "@variables."
# 1) Variables
rep('''    case_active: mutable boolean = False
''', '''    case_held: mutable boolean = False
        description: "H1 (2026-12-04): True while a shown Case draft is on hold because the user asked something else; its details and Contact are kept, it cannot be confirmed until the user asks to continue and the draft is checked and shown again"
    case_hold_age: mutable string = ""
        description: "H1: messages since the draft was put on hold (0 to 5); at 5 the draft expires"
    case_expired: mutable boolean = False
        description: "H1: True after a draft on hold expired, until the user's next Case request"
    case_active: mutable boolean = False
''')

# 2) Router before_reasoning: age, expiry, park instead of drop, window only on a new message
old_win = '''        if @variables.case_window == True:
            set @variables.case_active = False
            set @variables.case_draft_valid = False
            set @variables.case_token = ""
            set @variables.case_collecting = False
            set @variables.case_contact_id = ""
            set @variables.case_subject = ""
            set @variables.case_description = ""
            set @variables.case_origin = ""
            set @variables.case_priority = ""
            set @variables.case_target = ""
            set @variables.case_account_id = ""
        # CASE-1: a shown draft can be confirmed only in the very next message.
        set @variables.case_window = False
        if @variables.case_awaiting == True:
            set @variables.case_window = True
            set @variables.case_awaiting = False
'''
new_win = '''        # H1 (2026-12-04): a draft on hold ages by one per new message and expires at the fifth.
        if @variables.reentry_now == False and @variables.case_held == True and @variables.case_hold_age == "4":
            set @variables.case_hold_age = "5"
        if @variables.reentry_now == False and @variables.case_held == True and @variables.case_hold_age == "3":
            set @variables.case_hold_age = "4"
        if @variables.reentry_now == False and @variables.case_held == True and @variables.case_hold_age == "2":
            set @variables.case_hold_age = "3"
        if @variables.reentry_now == False and @variables.case_held == True and @variables.case_hold_age == "1":
            set @variables.case_hold_age = "2"
        if @variables.reentry_now == False and @variables.case_held == True and @variables.case_hold_age == "0":
            set @variables.case_hold_age = "1"
        if @variables.case_held == True and @variables.case_hold_age == "5":
            set @variables.case_held = False
            set @variables.case_hold_age = ""
            set @variables.case_expired = True
            set @variables.case_contact_id = ""
            set @variables.case_subject = ""
            set @variables.case_description = ""
            set @variables.case_origin = ""
            set @variables.case_priority = ""
            set @variables.case_target = ""
            set @variables.case_account_id = ""
        # H1: a shown draft whose one-message confirm window passed without Confirm, Cancel or a change is put on
        # hold, not dropped: its details and Contact are kept, its token is cleared, so it can never be confirmed
        # until the user asks to continue it and the draft is checked and shown again. Only on a new message.
        if @variables.reentry_now == False and @variables.case_window == True:
            set @variables.case_held = True
            set @variables.case_hold_age = "0"
            set @variables.case_active = False
            set @variables.case_draft_valid = False
            set @variables.case_token = ""
            set @variables.case_collecting = False
        # CASE-1: a shown draft can be confirmed only in the very next message.
        if @variables.reentry_now == False:
            set @variables.case_window = False
        if @variables.reentry_now == False and @variables.case_awaiting == True:
            set @variables.case_window = True
            set @variables.case_awaiting = False
'''
rep(old_win, new_win)

# 3) Router instructions
rep('''                | Check this before anything else: your last message showed a Case draft that is not saved yet. If the latest message replies to it (Confirm, Cancel, yes, no, a change to the Case details, or anything unclear about it), call go_case_create. Only a clearly new, unrelated request goes to another route, and then the draft is dropped.
''', '''                | Check this before anything else: your last message showed a Case draft that is not saved yet. If the latest message replies to it (Confirm, Cancel, yes, no, a change to the Case details, or anything unclear about it), call go_case_create. A question or request about something else (for example a scholarship policy question, or a search for a record) goes to its own route as usual: the draft is then kept on hold, not dropped, and is never confirmed by that message.
''')
rep('''            if @variables.read_pending == False and @variables.ck_pending == False and @variables.case_active == True and @variables.case_window == False:
''', '''            if @variables.read_pending == False and @variables.ck_pending == False and @variables.case_held == True and @variables.case_window == False and @variables.case_active == False:
                | Check this before anything else: a Case draft is on hold and not saved. Only if the latest message explicitly asks to continue, resume, finish, review or go back to that Case (for example "continue the case", "back to the case", "show me the case draft again", "let's finish the case"), or cancels or discards it, call go_case_create. Every other message is routed by its own words as usual and the draft stays on hold. A "yes" or "ok" that answers something else is never about the Case.
            if @variables.read_pending == False and @variables.ck_pending == False and @variables.case_active == True and @variables.case_window == False:
''')

# 4) Read search and contact_and_knowledge: a new search puts a shown draft on hold instead of dropping it
old_rs = '''            # S42: a new or narrowed Contact search drops any Case in progress, so later Case details can never attach to another Contact.
            if @variables.search_pending == True:
                set @variables.case_active = False
'''
new_rs = '''            # H1: a new search while a valid draft is shown puts it on hold (details and its Contact kept, token cleared).
            if @variables.search_pending == True and @variables.case_draft_valid == True and @variables.case_token != "" and @variables.case_held == False:
                set @variables.case_held = True
                set @variables.case_hold_age = "0"
                set @variables.case_active = False
                set @variables.case_window = False
                set @variables.case_awaiting = False
                set @variables.case_draft_valid = False
                set @variables.case_token = ""
                set @variables.case_collecting = False
            # S42: a new or narrowed Contact search drops any other Case in progress, so later Case details can never attach to another Contact.
            if @variables.search_pending == True and @variables.case_held == False:
                set @variables.case_active = False
'''
rep(old_rs, new_rs, 2)

# 5) Case create: confirm / cancel messages when a draft is on hold
rep('''            if @variables.case_decision == "confirm":
                set @variables.case_decision = ""
                set @variables.case_reply = "There's no Case draft waiting for confirmation, so I didn't create anything. Tell me what the Case is about and I'll show you a new draft first."
''', '''            if @variables.case_decision == "confirm" and @variables.case_held == True:
                set @variables.case_decision = ""
                set @variables.case_reply = "Your Case draft is on hold, so I didn't create anything. Say “continue the case” and I'll check it and show it again; then reply Confirm to create it."
            if @variables.case_decision == "confirm":
                set @variables.case_decision = ""
                set @variables.case_reply = "There's no Case draft waiting for confirmation, so I didn't create anything. Tell me what the Case is about and I'll show you a new draft first."
            # H1: an unclear reply to a shown draft keeps it and its confirm window open for one more message.
            if @variables.case_decision == "ask" and @variables.case_window == True and @variables.case_draft_valid == True and @variables.case_token != "":
                set @variables.case_decision = ""
                set @variables.case_awaiting = True
                set @variables.case_reply = "The Case draft above is still waiting and nothing is saved. Reply Confirm to create it, or Cancel to stop."
            if @variables.case_decision == "ask":
                set @variables.case_decision = ""
                set @variables.case_reply = "There's no Case draft waiting for confirmation, so I didn't create anything."
''')
rep('''            if @variables.case_decision == "cancel" and @variables.case_active == False and @variables.case_window == False:
''', '''            if @variables.case_decision == "cancel" and @variables.case_active == False and @variables.case_window == False and @variables.case_held == False:
''')
rep('''                set @variables.case_account_id = ""
                set @variables.case_reply = "OK, I didn't create the Case. Nothing was saved."
''', '''                set @variables.case_account_id = ""
                set @variables.case_held = False
                set @variables.case_hold_age = ""
                set @variables.case_reply = "OK, I didn't create the Case. Nothing was saved."
''')
# successful create step clears hold too
rep('''                set @variables.case_active = False
                set @variables.case_create_due = True
''', '''                set @variables.case_active = False
                set @variables.case_held = False
                set @variables.case_hold_age = ""
                set @variables.case_create_due = True
''')
# a new or changed Case request replaces a held draft
rep('''            if @variables.in_case_mode != "":
                set @variables.case_active = True
                set @variables.case_window = False
''', '''            if @variables.in_case_mode != "":
                set @variables.case_held = False
                set @variables.case_hold_age = ""
                set @variables.case_expired = False
                set @variables.case_active = True
                set @variables.case_window = False
''')
# 6) Resume: re-read the Contact in user mode, re-check the draft, show it with a new token
rep('''            # 4) A new or changed draft: re-read the selected Contact in user mode, then check the draft.
''', '''            # H1: continue a draft on hold. Its Contact is re-read in user mode and the draft checked again; the new
            # draft is shown with a new token and only the next message can confirm it.
            if @variables.case_decision == "resume" and @variables.case_held == False and @variables.case_expired == True:
                set @variables.case_decision = ""
                set @variables.case_expired = False
                set @variables.case_reply = "Your earlier Case draft expired after five messages without being continued, so it was dropped and nothing was created. Tell me the Case details again and I'll show you a new draft."
            if @variables.case_decision == "resume" and @variables.case_held == False:
                set @variables.case_decision = ""
                set @variables.case_reply = "There's no Case draft on hold, so there's nothing to continue. Nothing was created. Tell me what the Case is about and I'll show you a draft."
            if @variables.case_decision == "resume" and @variables.case_held == True and @variables.case_target != "account":
                set @variables.selected_contact_id = @variables.case_contact_id
            if @variables.case_decision == "resume" and @variables.case_held == True:
                set @variables.case_decision = ""
                set @variables.case_held = False
                set @variables.case_hold_age = ""
                set @variables.case_active = True
                set @variables.case_collecting = False
                set @variables.case_validate_pending = True
            # 4) A new or changed draft: re-read the selected Contact in user mode, then check the draft.
''')
# 7) Case create instructions
rep('''                | - Anything else, including Cancel, No, a question or a reply you are not sure about: call cancel_case. Never treat an unclear reply as a confirmation.
''', '''                | - Cancel, No, or a request to stop or discard the Case: call cancel_case.
                | - A question or request about something else, not about this Case (for example a scholarship policy question such as "What is the GPA requirement for Merit Excellence renewal?", or a search for a Contact, Account, Opportunity or Case): call back_to_router. The draft is kept on hold; never cancel or confirm it for such a message.
                | - A bare "yes", "ok" or "sure", or any reply about the draft you are not sure about: call ask_to_confirm. Never treat an unclear reply as a confirmation.
''')
rep('''                | - Only a confirmation (for example "Confirm", "Yes", "Go ahead"): reply exactly: "There's no Case draft waiting for confirmation, so I didn't create anything. Tell me what the Case is about and I'll show you a new draft first." Call no action, and never say whether a Case exists.
''', '''                | A Case draft is on hold now: {!@variables.case_held}
                | - A request to continue, resume, finish, review or go back to the Case (for example "continue the case", "back to the case", "show me the draft again"): call resume_case. Never confirm it: the draft is checked and shown again first.
                | - Only a confirmation (for example "Confirm", "Yes", "Go ahead"): if a Case draft is on hold, reply exactly: "Your Case draft is on hold, so I didn't create anything. Say “continue the case” and I'll check it and show it again; then reply Confirm to create it." Otherwise reply exactly: "There's no Case draft waiting for confirmation, so I didn't create anything. Tell me what the Case is about and I'll show you a new draft first." Call no action, and never say whether a Case exists.
''')
rep('''                | - Only Cancel, No, or a request to stop: if a Case is being prepared (shown below), call cancel_case;''',
    '''                | - Only Cancel, No, or a request to stop: if a Case is being prepared (shown below) or a Case draft is on hold, call cancel_case;''')
rep('''                | - A request to create, open, raise or log a Case: call new_case with the Contact and Case details from the latest message.
''', '''                | - A request to create, open, raise or log a new Case: call new_case with the Contact and Case details from the latest message. A draft on hold is then replaced.
''')
# window: explicit confirmation definition
rep('''                | - An explicit confirmation of that draft (for example "Confirm", "Yes, create it", "Go ahead"): call confirm_case.
''', '''                | - An explicit confirmation of that draft: "Confirm", or words that clearly say to create this Case (for example "Yes, create it", "Go ahead and create the case"): call confirm_case. A bare "yes", "ok" or "sure" is not enough.
''')
# 8) Actions
rep('''            cancel_case: @utils.setVariables
                description: "The user cancelled the Case, or replied to a draft with anything that is not an explicit confirmation"
                with case_decision = "cancel"
''', '''            cancel_case: @utils.setVariables
                description: "The user explicitly cancelled, stopped or discarded the Case (Cancel, No, stop)"
                with case_decision = "cancel"
            ask_to_confirm: @utils.setVariables
                description: "A bare yes, ok or sure, or an unclear reply to the draft shown in your last message: the draft is kept and the user is asked to reply Confirm or Cancel"
                available when @variables.case_window == True and @variables.case_draft_valid == True
                with case_decision = "ask"
            resume_case: @utils.setVariables
                description: "The user explicitly asks to continue, resume, finish or review the Case draft on hold; it is checked and shown again before it can be confirmed"
                available when @variables.case_window == False
                with case_decision = "resume"
''')
rep('''            back_to_router: @utils.transition to @subagent.agent_router
                description: "The user asks for something other than a Case"
''', '''            back_to_router: @utils.transition to @subagent.agent_router
                description: "The user asks for something other than a Case (a policy question or a record search); a shown draft is kept on hold"
''')
open(p, "w", encoding="utf-8").write(s)
print("ok", len(s.splitlines()))
