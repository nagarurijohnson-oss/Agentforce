"""S43 (SCGOE-95): add an Account-based Case path and a Contact/Account relationship check to
SUB_Case_Draft_Validate and SUB_Case_Create_Confirmed. The Contact-based path is unchanged apart from the
relationship check, which only runs when an Account is also given (varT_AccountId)."""
import sys, re, xml.dom.minidom
from fb import Flow, lookalike

FOLDER = sys.argv[1]
ACCOUNT_NOT_FOUND = ("I couldn't find that Account among the Accounts you can access, so I can't create a Case for it. "
                     "Tell me the Account's name or Account record Id and I'll look again.")
MISMATCH = ("That Contact isn't linked to the Account you chose, so I haven't drafted the Case. I can create it for the "
            "Contact (with the Contact's own Account), or for the Account without a Contact.")


def pretty(snippet):
    # keep text content exactly as written (templates hold Markdown with line breaks)
    xml.dom.minidom.parseString(snippet.encode("utf-8"))  # well-formed check
    return "    " + snippet + "\n"


def insert(t, tag, snippets):
    i = t.find(f"    <{tag}>")
    if i < 0:  # no element of this type yet: put it before the next type in schema order
        order = ["assignments", "constants", "decisions", "description", "environments", "formulas",
                 "interviewLabel", "label", "loops", "processType", "recordCreates", "recordLookups", "runInMode",
                 "start", "status", "subflows", "textTemplates", "variables"]
        for nxt in order[order.index(tag) + 1:]:
            i = t.find(f"    <{nxt}>")
            if i >= 0:
                break
    return t[:i] + "".join(pretty(s) for s in snippets) + t[i:]


def rep(t, old, new, count=1):
    assert t.count(old) == count, (old[:100], t.count(old))
    return t.replace(old, new)


def common(t, f):
    """Shared formulas, input, access gate and validation for both flows."""
    f.var("varT_AccountId", "String", inp=True)
    f.formula("forT_AccountIdIn", "String", "TRIM({!varT_AccountId})", "S43: Account Id given, without spaces")
    f.formula("forB_IsAccountOnly", "Boolean", "AND(ISBLANK(TRIM({!varT_ContactId})), NOT(ISBLANK({!forT_AccountIdIn})))",
              "S43: a Case for an Account without a Contact")
    f.formula("forB_HasAccess", "Boolean", "IF({!forB_IsAccountOnly}, {!varB_CanCreateAccountCase}, {!varB_CanCreateCase})",
              "S43: the access needed for this kind of Case (Account only, or Contact)")
    f.formula("forB_AccountMatches", "Boolean", "LEFT({!Get_Contact.AccountId}, 15) = LEFT({!forT_AccountIdIn}, 15)",
              "S43: the Contact's own Account is the Account given")
    f.formula("forT_TargetAccountNameDisplay", "String", lookalike("{!Get_Target_Account.Name}"),
              "S43: name of the Account the Case is for, with look-alikes (L-1)")
    f.var("varB_CanCreateAccountCase", "Boolean", default=False)
    f.lookup("Get_Target_Account", "Account", [("Id", "EqualTo", "=forT_AccountIdIn")], ["Id", "Name"],
             "Target_Account_Found", "Set_Failed")
    f.decision("Route_Target", [("Account_Only", "and", [("forB_IsAccountOnly", "EqualTo", True)], "Get_Target_Account",
                                 "Account only")], "Get_Contact", default_label="Contact")
    f.decision("Check_Account_Match",
               [("Account_Mismatch", "and", [("forT_AccountIdIn", "IsBlank", False), ("forB_AccountMatches", "EqualTo", False)],
                 "Set_Mismatch", "Contact not on that Account")], None, default_label="Matches or no Account given")
    f.assign("Set_Account_Not_Found", [("varB_" + ("IsValid" if "Draft" in f.api else "Success"), "Assign", False),
                                       ("varT_OutcomeCode", "Assign", "ACCOUNT_NOT_FOUND"),
                                       ("varT_Message", "Assign", ACCOUNT_NOT_FOUND)])
    f.assign("Set_Mismatch", [("varB_" + ("IsValid" if "Draft" in f.api else "Success"), "Assign", False),
                              ("varT_OutcomeCode", "Assign", "CONTACT_ACCOUNT_MISMATCH"),
                              ("varT_Message", "Assign", MISMATCH)])
    # access gate: the decision now reads forB_HasAccess
    t = rep(t, """<leftValueReference>varB_CanCreateCase</leftValueReference>""",
            """<leftValueReference>forB_HasAccess</leftValueReference>""")
    # Check_Case_Access subflow also returns the Account-only access
    t = rep(t, """        <outputAssignments>
            <assignToReference>varB_CanLinkAccount</assignToReference>
            <name>varB_CanLinkAccount</name>
        </outputAssignments>""", """        <outputAssignments>
            <assignToReference>varB_CanLinkAccount</assignToReference>
            <name>varB_CanLinkAccount</name>
        </outputAssignments>
        <outputAssignments>
            <assignToReference>varB_CanCreateAccountCase</assignToReference>
            <name>varB_CanCreateAccountCase</name>
        </outputAssignments>""")
    # valid fields now route by target
    t = rep(t, """            <connector>
                <targetReference>Get_Contact</targetReference>
            </connector>
            <label>Yes</label>""", """            <connector>
                <targetReference>Route_Target</targetReference>
            </connector>
            <label>Yes</label>""")
    # validation: Account-only Cases check the Account Id instead of the Contact Id
    m = re.search(r"(<name>forT_ValidationCode</name>\s*<dataType>String</dataType>\s*<expression>)(.*?)(</expression>)", t, re.S)
    expr = m.group(2)
    head = "IF(NOT(AND(OR(LEN(TRIM({!varT_ContactId})) = 15, LEN(TRIM({!varT_ContactId})) = 18), BEGINS(TRIM({!varT_ContactId}), &quot;003&quot;))), &quot;CONTACT_NOT_FOUND&quot;, "
    assert expr.startswith(head), expr[:120]
    rest = expr[len(head):-1]  # drop the outer closing parenthesis
    new = ("IF({!forB_IsAccountOnly}, IF(NOT(AND(OR(LEN({!forT_AccountIdIn}) = 15, LEN({!forT_AccountIdIn}) = 18), "
           "BEGINS({!forT_AccountIdIn}, &quot;001&quot;))), &quot;ACCOUNT_NOT_FOUND&quot;, " + rest + "), " + expr + ")")
    t = t[:m.start(2)] + new + t[m.end(2):]
    t = rep(t, "<description>OK, or the first rule the draft breaks: Contact Id,",
            "<description>OK, or the first rule the draft breaks: Contact Id (or, S43, the Account Id for a Case on an Account only),")
    t = rep(t, "CASE({!forT_ValidationCode}, &quot;CONTACT_NOT_FOUND&quot;,",
            "CASE({!forT_ValidationCode}, &quot;ACCOUNT_NOT_FOUND&quot;, &quot;"
            + ACCOUNT_NOT_FOUND.replace("'", "&apos;") + "&quot;, &quot;CONTACT_NOT_FOUND&quot;,")
    # relationship check after the Contact is found
    t = rep(t, """            <connector>
                <targetReference>%s</targetReference>
            </connector>
            <label>Yes</label>
        </rules>
    </decisions>
    <decisions>
        <name>%s</name>""" % (("Has_Account", "Has_Account") if "Draft" in f.api else ("Can_Link_Account", "Created_Case_Found")),
            """            <connector>
                <targetReference>Check_Account_Match</targetReference>
            </connector>
            <label>Yes</label>
        </rules>
    </decisions>
    <decisions>
        <name>%s</name>""" % ("Has_Account" if "Draft" in f.api else "Created_Case_Found"))
    return t


def finish(t, f, default_after_match):
    # the default connector of Check_Account_Match continues the Contact path
    f.parts["decisions"] = [d.replace("<defaultConnectorLabel>Matches",
                                      f"<defaultConnector><targetReference>{default_after_match}</targetReference>"
                                      f"</defaultConnector><defaultConnectorLabel>Matches")
                            if "<name>Check_Account_Match</name>" in d else d for d in f.parts["decisions"]]
    for tag in ["assignments", "decisions", "formulas", "recordCreates", "recordLookups", "textTemplates", "variables"]:
        if f.parts[tag]:
            t = insert(t, tag, f.parts[tag])
    return t


# ------------------------------------------------------------------ Draft Validate
p = f"{FOLDER}/SUB_Case_Draft_Validate.flow-meta.xml"
t = open(p, encoding="utf-8").read()
f = Flow("SUB_Case_Draft_Validate", "x", "x")
for k in f.parts:
    f.parts[k] = []
t = common(t, f)
f.decision("Target_Account_Found", [("Target_Account_Is_Found", "and", [("Get_Target_Account", "IsNull", False)],
                                     "Set_Draft_Account", "Found")], "Set_Account_Not_Found", default_label="Not found")
f.template("textT_DraftSummaryAccount", """Here is the Case I will create. Nothing is saved yet.

- Contact: None (a Case for the Account only)
- Account: {!forT_TargetAccountNameDisplay}
- Subject: {!forT_SubjectDisplay}
- Description: {!forT_DescriptionDisplay}
- Origin: {!forT_Origin}
- Priority: {!forT_Priority}
- Status: New

Reply Confirm to create this Case, or Cancel to stop. Any other reply cancels it.""")
f.assign("Set_Draft_Account", [("varB_IsValid", "Assign", True), ("varT_OutcomeCode", "Assign", "DRAFT_READY"),
                               ("varT_Message", "Assign", "=textT_DraftSummaryAccount"),
                               ("varT_ContactIdOut", "Assign", ""), ("varT_ContactNameDisplay", "Assign", "None"),
                               ("varT_AccountNameDisplay", "Assign", "=forT_TargetAccountNameDisplay"),
                               ("varT_OriginOut", "Assign", "=forT_Origin"), ("varT_PriorityOut", "Assign", "=forT_Priority"),
                               ("varT_DraftToken", "Assign", "=forT_DraftToken")])
t = rep(t, "<expression>{!Get_Contact.Id} &amp; &quot;-&quot; &amp; TEXT({!$Flow.CurrentDateTime})</expression>",
        "<expression>IF({!forB_IsAccountOnly}, {!Get_Target_Account.Id}, {!Get_Contact.Id}) &amp; &quot;-&quot; &amp; TEXT({!$Flow.CurrentDateTime})</expression>")
t = rep(t, "read through SUB_Case_Create_Access_Check.</description>",
        "read through SUB_Case_Create_Access_Check. Update message v3 (S43): a Case can also be drafted for an Account "
        "without a Contact (varT_AccountId only): needs Case Create, Account Read and Edit on Case Subject, Description, "
        "Origin, Priority and AccountId, and the Account must be visible to the user (with sharing). When a Contact and an "
        "Account are both given, the Contact must belong to that Account (CONTACT_ACCOUNT_MISMATCH otherwise).</description>")
t = finish(t, f, "Has_Account")
open(p, "w", encoding="utf-8").write(t)

# ------------------------------------------------------------------ Create Confirmed
p = f"{FOLDER}/SUB_Case_Create_Confirmed.flow-meta.xml"
t = open(p, encoding="utf-8").read()
f = Flow("SUB_Case_Create_Confirmed", "x", "x")
for k in f.parts:
    f.parts[k] = []
t = common(t, f)
f.decision("Target_Account_Found", [("Target_Account_Is_Found", "and", [("Get_Target_Account", "IsNull", False)],
                                     "Get_Recent_Account_Duplicate", "Found")], "Set_Account_Not_Found",
           default_label="Not found")
f.lookup("Get_Recent_Account_Duplicate", "Case",
         [("AccountId", "EqualTo", "=Get_Target_Account.Id"), ("ContactId", "IsNull", True),
          ("Subject", "EqualTo", "=forT_SubjectTrimmed"), ("CreatedById", "EqualTo", "=$User.Id"),
          ("CreatedDate", "GreaterThanOrEqualTo", "=forDT_TenMinutesAgo")], ["Id", "CaseNumber"],
         "Is_Account_Duplicate", "Set_Failed")
f.decision("Is_Account_Duplicate", [("Is_Account_Duplicate_Yes", "and", [("Get_Recent_Account_Duplicate", "IsNull", False)],
                                     "Set_Account_Duplicate", "Yes")], "Create_Account_Case", default_label="No duplicate")
f.create("Create_Account_Case", "Case",
         [("AccountId", "=Get_Target_Account.Id"), ("Description", "=varT_Description"), ("Origin", "=forT_Origin"),
          ("Priority", "=forT_Priority"), ("Status", "New"), ("Subject", "=forT_SubjectTrimmed")],
         "Get_Created_Account_Case", "Set_Failed")
f.lookup("Get_Created_Account_Case", "Case", [("Id", "EqualTo", "=Create_Account_Case")], ["Id", "CaseNumber"],
         "Created_Account_Case_Found", "Set_Created_Account_No_Number")
f.decision("Created_Account_Case_Found", [("Created_Account_Case_Found_Yes", "and",
                                           [("Get_Created_Account_Case", "IsNull", False)], "Set_Created_Account", "Yes")],
           "Set_Created_Account_No_Number", default_label="No")
f.template("textT_CreatedAccount", """Case {!Get_Created_Account_Case.CaseNumber} was created for the Account {!forT_TargetAccountNameDisplay}.

[Open Case {!Get_Created_Account_Case.CaseNumber}](/lightning/r/Case/{!Create_Account_Case}/view)""")
f.template("textT_CreatedAccountNoNumber", """The Case was created, but I couldn't read its Case Number.

[Open the Case](/lightning/r/Case/{!Create_Account_Case}/view)""")
f.template("textT_AccountDuplicate", """I didn't create another Case: Case {!Get_Recent_Account_Duplicate.CaseNumber} with the same Subject was already created by you for this Account in the last 10 minutes.

[Open Case {!Get_Recent_Account_Duplicate.CaseNumber}](/lightning/r/Case/{!Get_Recent_Account_Duplicate.Id}/view)""")
f.assign("Set_Created_Account", [("varB_Success", "Assign", True), ("varT_OutcomeCode", "Assign", "CREATED"),
                                 ("varT_Message", "Assign", "=textT_CreatedAccount"),
                                 ("varT_CaseId", "Assign", "=Create_Account_Case"),
                                 ("varT_CaseNumber", "Assign", "=Get_Created_Account_Case.CaseNumber")])
f.assign("Set_Created_Account_No_Number", [("varB_Success", "Assign", True),
                                           ("varT_OutcomeCode", "Assign", "CREATED_NO_NUMBER"),
                                           ("varT_Message", "Assign", "=textT_CreatedAccountNoNumber"),
                                           ("varT_CaseId", "Assign", "=Create_Account_Case")])
f.assign("Set_Account_Duplicate", [("varB_Success", "Assign", False), ("varT_OutcomeCode", "Assign", "DUPLICATE"),
                                   ("varT_Message", "Assign", "=textT_AccountDuplicate"),
                                   ("varT_CaseId", "Assign", "=Get_Recent_Account_Duplicate.Id"),
                                   ("varT_CaseNumber", "Assign", "=Get_Recent_Account_Duplicate.CaseNumber")])
t = rep(t, "because system mode does not apply them.</description>",
        "because system mode does not apply them. Update message v3 (S43): a Case can also be created for an Account "
        "without a Contact (varT_AccountId only; Status New, AccountId set, ContactId empty): needs Case Create, Account "
        "Read and Edit on Case Subject, Description, Origin, Priority and AccountId, the Account must be visible to the "
        "user, and a duplicate (same user, Account with no Contact and Subject in the last 10 minutes) is refused. When a "
        "Contact and an Account are both given, the Contact must belong to that Account (CONTACT_ACCOUNT_MISMATCH "
        "otherwise).</description>")
t = finish(t, f, "Can_Link_Account")
open(p, "w", encoding="utf-8").write(t)
print("patched both")
