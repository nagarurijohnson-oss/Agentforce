"""S43 (SCGOE-95): read-only Opportunity and Account flows for Contact_Read_Agent. No DML."""
import sys
from fb import Flow, lookalike

OUT = sys.argv[1]
FAIL_MSG = ("I couldn't run the search just now, so I'm not showing any Opportunity details. Please try again in a "
            "moment. If it keeps happening, contact your Salesforce administrator.")

# ---------------------------------------------------------------- F1 access check
f = Flow("SUB_Opportunity_Read_Access_Check", "SUB – Opportunity Read Access Check",
         "SCGOE-95 S43. Read-only access check for SUB_Opportunity_Search, which runs in system mode with sharing and so "
         "does not apply object and field permissions itself. Reads the running user's active permission set assignments "
         "(profile, permission sets and permission set groups) and returns Read on Opportunity and on Opportunity.Amount "
         "and Opportunity.AccountId. Name, StageName, CloseDate and ContactId have no field-level security and are "
         "readable with the object. Every output is strictly true or false. Any fault returns varB_AccessCheckFailed = "
         "true and false for every access output (fails closed). Never queries permissions with an empty permission set "
         "list (an empty In filter is ignored and would read every row). Update message v1: initial version.")
f.start("Get_User_Assignments")
f.lookup("Get_User_Assignments", "PermissionSetAssignment",
         [("AssigneeId", "EqualTo", "=$User.Id"), ("IsActive", "EqualTo", True)],
         ["Id", "PermissionSetId"], "Loop_Through_Assignments", "Set_Failed", first=False,
         output="varR_Assignments", limit=2000)
f.loop("Loop_Through_Assignments", "varR_Assignments", "Add_Permission_Set_Id", "Count_Permission_Sets")
f.assign("Add_Permission_Set_Id", [("varT_PermissionSetIds", "Add", "=Loop_Through_Assignments.PermissionSetId")],
         "Loop_Through_Assignments")
f.assign("Count_Permission_Sets", [("varN_PermissionSetCount", "AssignCount", "=varT_PermissionSetIds")],
         "Has_Permission_Sets")
f.formula("forB_HasPermissionSets", "Boolean", "IF({!varN_PermissionSetCount} > 0, true, false)",
          "The user has at least one active permission set assignment (strict true or false)")
f.decision("Has_Permission_Sets",
           [("Permission_Sets_Found", "and", [("forB_HasPermissionSets", "EqualTo", True)], "Set_Checked_Fields",
             "Permission Sets Found")], "Set_Result", default_label="None")
f.assign("Set_Checked_Fields", [("varT_CheckedFields", "Add", "Opportunity.Amount"),
                                ("varT_CheckedFields", "Add", "Opportunity.AccountId")], "Get_Opportunity_Read")
f.lookup("Get_Opportunity_Read", "ObjectPermissions",
         [("ParentId", "In", "=varT_PermissionSetIds"), ("SobjectType", "EqualTo", "Opportunity"),
          ("PermissionsRead", "EqualTo", True)], ["Id"], "Get_Readable_Fields", "Set_Failed")
f.lookup("Get_Readable_Fields", "FieldPermissions",
         [("ParentId", "In", "=varT_PermissionSetIds"), ("Field", "In", "=varT_CheckedFields"),
          ("PermissionsRead", "EqualTo", True)], ["Id", "Field"], "Loop_Through_Readable_Fields", "Set_Failed",
         first=False, output="varR_ReadableFields", limit=2000)
f.loop("Loop_Through_Readable_Fields", "varR_ReadableFields", "Add_Readable_Field", "Set_Result")
f.formula("forT_FieldToken", "String", '"|" & TEXT({!Loop_Through_Readable_Fields.Field}) & "|"',
          "Delimited token for one readable field")
f.assign("Add_Readable_Field", [("varT_ReadableFields", "Add", "=forT_FieldToken")], "Loop_Through_Readable_Fields")
f.formula("forB_OpportunityRead", "Boolean", "NOT(ISBLANK({!Get_Opportunity_Read.Id}))", "Read on Opportunity")
f.formula("forB_AmountRead", "Boolean",
          'AND({!forB_OpportunityRead}, CONTAINS({!varT_ReadableFields}, "|Opportunity.Amount|"))',
          "Read on Opportunity.Amount (and on its object)")
f.formula("forB_AccountIdRead", "Boolean",
          'AND({!forB_OpportunityRead}, CONTAINS({!varT_ReadableFields}, "|Opportunity.AccountId|"))',
          "Read on Opportunity.AccountId (and on its object)")
f.assign("Set_Result", [("varB_OpportunityRead", "Assign", "=forB_OpportunityRead"),
                        ("varB_OpportunityAmountRead", "Assign", "=forB_AmountRead"),
                        ("varB_OpportunityAccountIdRead", "Assign", "=forB_AccountIdRead"),
                        ("varB_AccessCheckFailed", "Assign", False)])
f.assign("Set_Failed", [("varB_OpportunityRead", "Assign", False), ("varB_OpportunityAmountRead", "Assign", False),
                        ("varB_OpportunityAccountIdRead", "Assign", False), ("varB_AccessCheckFailed", "Assign", True)])
for n in ["varB_OpportunityRead", "varB_OpportunityAmountRead", "varB_OpportunityAccountIdRead"]:
    f.var(n, "Boolean", out=True, default=False)
f.var("varB_AccessCheckFailed", "Boolean", out=True, default=True)
f.var("varN_PermissionSetCount", "Number", default=0)
f.var("varR_Assignments", "SObject", coll=True, obj="PermissionSetAssignment")
f.var("varR_ReadableFields", "SObject", coll=True, obj="FieldPermissions")
f.var("varT_PermissionSetIds", "String", coll=True)
f.var("varT_CheckedFields", "String", coll=True)
f.var("varT_ReadableFields", "String", default="")
f.write(OUT)

# ---------------------------------------------------------------- F2 account lookup
a = Flow("SUB_Account_Lookup", "SUB – Account Lookup",
         "SCGOE-95 S43. Read-only: finds one Account the running user can see, by Account record Id or by name, for "
         "Contact_Read_Agent (Account-based Cases and Account-related Opportunities). Runs in system mode with sharing, "
         "so an Account the user cannot see is not found; requires Account Read through SUB_Contact_Read_Access_Check. "
         "Outcomes: ONE, MANY (2-5 listed with links and Ids), TOO_MANY (more than 5), NO_MATCH, INVALID_ID, NO_INPUT, "
         "NO_ACCESS, FAILED. Names are shown with Markdown characters replaced by look-alikes (L-1). No DML. "
         "Update message v1: initial version.")
a.start("Check_Read_Access")
a.subflow("Check_Read_Access", "SUB_Contact_Read_Access_Check",
          [("varB_AccountRead", "varB_AccountRead"), ("varB_AccessCheckFailed", "varB_AccessCheckFailed")],
          "Can_Read_Accounts")
a.decision("Can_Read_Accounts",
           [("Access_Check_Failed", "and", [("varB_AccessCheckFailed", "EqualTo", True)], "Set_Failed", "Check failed"),
            ("Account_Read", "and", [("varB_AccountRead", "EqualTo", True)], "Which_Input", "Account Read")],
           "Set_No_Access", default_label="No Account Read")
a.formula("forT_AccountIdIn", "String", "TRIM({!varT_AccountId})", "Account Id as typed, without spaces")
a.formula("forT_AccountNameIn", "String", "TRIM({!varT_AccountName})", "Account name as typed, without spaces")
a.formula("forB_ValidAccountId", "Boolean",
          'AND(OR(LEN({!forT_AccountIdIn}) = 15, LEN({!forT_AccountIdIn}) = 18), BEGINS({!forT_AccountIdIn}, "001"), '
          'REGEX({!forT_AccountIdIn}, "[a-zA-Z0-9]+"))',
          "The Id is 15 or 18 letters and digits and starts with 001")
a.decision("Which_Input",
           [("By_Id", "and", [("forT_AccountIdIn", "IsBlank", False)], "Is_Valid_Id", "Account Id"),
            ("By_Name", "and", [("forT_AccountNameIn", "IsBlank", False)], "Get_Accounts_By_Name", "Account name")],
           "Set_No_Input", default_label="Nothing given")
a.decision("Is_Valid_Id", [("Valid_Account_Id", "and", [("forB_ValidAccountId", "EqualTo", True)], "Get_Account_By_Id", "Valid")],
           "Set_Invalid_Id", default_label="Not an Account Id")
a.lookup("Get_Account_By_Id", "Account", [("Id", "EqualTo", "=forT_AccountIdIn")], ["Id", "Name"],
         "Loop_Through_Accounts", "Set_Failed", first=False, output="varR_Accounts", limit=2)
a.lookup("Get_Accounts_By_Name", "Account", [("Name", "Contains", "=forT_AccountNameIn")], ["Id", "Name"],
         "Loop_Through_Accounts", "Set_Failed", first=False, output="varR_Accounts", limit=6, sort=("Name", "Asc"))
a.loop("Loop_Through_Accounts", "varR_Accounts", "Add_Account_Row", "Count_Accounts")
a.formula("forT_LoopAccountName", "String", lookalike("{!Loop_Through_Accounts.Name}"),
          "Account name with look-alikes (L-1)")
a.formula("forT_AccountRow", "String",
          'TEXT({!varN_Count} + 1) & ". [" & {!forT_LoopAccountName} & "](/lightning/r/Account/" & '
          '{!Loop_Through_Accounts.Id} & "/view) – Account Id: " & {!Loop_Through_Accounts.Id} & {!con_NewLine}',
          "One numbered Account line with its record link and Id")
a.constant("con_NewLine", "String", "\n", "Line feed character")
a.assign("Add_Account_Row", [("varT_Rows", "Add", "=forT_AccountRow"),
                             ("varT_ResultAccountIds", "Add", "=forT_IdToken"), ("varN_Count", "Add", 1),
                             ("varT_SingleAccountId", "Assign", "=Loop_Through_Accounts.Id"),
                             ("varT_SingleAccountName", "Assign", "=forT_LoopAccountName")], "Loop_Through_Accounts")
a.formula("forT_IdToken", "String", 'IF({!varN_Count} = 0, "", ",") & {!Loop_Through_Accounts.Id}',
          "Comma-separated Account Ids, in list order")
a.decision("Count_Accounts",
           [("None_Found", "and", [("varN_Count", "EqualTo", 0)], "Set_No_Match", "None"),
            ("One_Found", "and", [("varN_Count", "EqualTo", 1)], "Set_One", "One"),
            ("Too_Many", "and", [("varN_Count", "GreaterThan", 5)], "Set_Too_Many", "More than 5")],
           "Set_Many", default_label="2 to 5")
a.assign("Set_One", [("varT_OutcomeCode", "Assign", "ONE"), ("varT_Message", "Assign", "")])
a.template("textT_Many", "Several Accounts you can access match \"{!forT_NameDisplay}\":\n\n{!varT_Rows}\n"
                         "Which Account do you mean? Give me its Account record Id or its full name.")
a.formula("forT_NameDisplay", "String", lookalike("{!forT_AccountNameIn}"), "Name typed, with look-alikes (L-1)")
a.assign("Set_Many", [("varT_OutcomeCode", "Assign", "MANY"), ("varT_Message", "Assign", "=textT_Many"),
                      ("varT_SingleAccountId", "Assign", ""), ("varT_SingleAccountName", "Assign", "")])
a.assign("Set_Too_Many", [("varT_OutcomeCode", "Assign", "TOO_MANY"),
                          ("varT_Message", "Assign",
                           "More than 5 Accounts you can access match that name. Give me more of the Account name, or "
                           "its Account record Id."),
                          ("varT_ResultAccountIds", "Assign", ""),
                          ("varT_SingleAccountId", "Assign", ""), ("varT_SingleAccountName", "Assign", "")])
a.assign("Set_No_Match", [("varT_OutcomeCode", "Assign", "NO_MATCH"),
                          ("varT_Message", "Assign",
                           "I couldn't find an Account with those details among the Accounts you can access.")])
a.assign("Set_Invalid_Id", [("varT_OutcomeCode", "Assign", "INVALID_ID"),
                            ("varT_Message", "Assign",
                             "That doesn't look like an Account record Id. An Account Id has 15 or 18 letters and "
                             "digits and starts with 001.")])
a.assign("Set_No_Input", [("varT_OutcomeCode", "Assign", "NO_INPUT"),
                          ("varT_Message", "Assign", "Which Account do you mean? Give me its name or Account record Id.")])
a.assign("Set_No_Access", [("varT_OutcomeCode", "Assign", "NO_ACCESS"),
                           ("varT_Message", "Assign",
                            "You don't have access to Accounts in Salesforce, so I can't look one up. If you need it, "
                            "ask your Salesforce administrator.")])
a.assign("Set_Failed", [("varT_OutcomeCode", "Assign", "FAILED"), ("varT_SingleAccountId", "Assign", ""),
                        ("varT_Message", "Assign",
                         "I couldn't look up the Account just now. Please try again in a moment. If it keeps "
                         "happening, contact your Salesforce administrator.")])
for n, d in [("varB_AccountRead", False), ("varB_AccessCheckFailed", True)]:
    a.var(n, "Boolean", default=d)
a.var("varN_Count", "Number", default=0)
a.var("varR_Accounts", "SObject", coll=True, obj="Account")
a.var("varT_AccountId", "String", inp=True)
a.var("varT_AccountName", "String", inp=True)
for n in ["varT_OutcomeCode", "varT_Message", "varT_SingleAccountId", "varT_SingleAccountName", "varT_ResultAccountIds"]:
    a.var(n, "String", out=True, default="")
a.var("varT_Rows", "String", default="")
a.write(OUT)

# ---------------------------------------------------------------- F3 opportunity search
s = Flow("SUB_Opportunity_Search", "SUB – Opportunity Search",
         "SCGOE-95 S43. Read-only Opportunity search for Contact_Read_Agent: by Opportunity record Id, by name, by Account "
         "(Account Id or name, through SUB_Account_Lookup), or the Opportunities linked directly to one Contact "
         "(Opportunity.ContactId or an Opportunity Contact Role). An Opportunity is never attributed to a Contact because "
         "it belongs to the Contact's Account: when none is linked, the reply says so and offers the Account's "
         "Opportunities, labelled as the Account's (varT_OfferedAccountId). An Account name that matches no Account is tried as a Contact name. Runs in system mode with sharing, so records "
         "the user cannot see are not found; object and field Read come from SUB_Opportunity_Read_Access_Check and "
         "SUB_Contact_Read_Access_Check. A field the user cannot read shows as Not available and is never filtered on. "
         "Up to 10 rows are shown with record links; duplicates by name are flagged. Names are shown with Markdown "
         "characters replaced by look-alikes (L-1). Returns the whole reply in varT_Message. No DML. "
         "Update message v1: initial version.")
s.constant("con_NewLine", "String", "\n", "Line feed character")
s.constant("con_NoMatchId", "String", "000000000000000AAA",
           "Placeholder Id that matches no record: keeps an In filter from being empty (an empty In filter is ignored)")
s.start("Check_Opportunity_Access")
s.subflow("Check_Opportunity_Access", "SUB_Opportunity_Read_Access_Check",
          [("varB_OpportunityRead", "varB_OppRead"), ("varB_OpportunityAmountRead", "varB_AmountRead"),
           ("varB_OpportunityAccountIdRead", "varB_OppAccountRead"), ("varB_AccessCheckFailed", "varB_OppAccessFailed")],
          "Check_Related_Access")
s.subflow("Check_Related_Access", "SUB_Contact_Read_Access_Check",
          [("varB_AccountRead", "varB_AccountRead"), ("varB_ContactRead", "varB_ContactRead"),
           ("varB_ContactAccountIdRead", "varB_ContactAccountIdRead"),
           ("varB_AccessCheckFailed", "varB_RelatedAccessFailed")], "Can_Search")
s.decision("Can_Search",
           [("Check_Failed", "or", [("varB_OppAccessFailed", "EqualTo", True), ("varB_RelatedAccessFailed", "EqualTo", True)],
             "Set_Failed", "Check failed"),
            ("Opportunity_Read", "and", [("varB_OppRead", "EqualTo", True)], "Which_Search", "Opportunity Read")],
           "Set_No_Access", default_label="No Opportunity Read")
for n, src in [("forT_OppIdIn", "varT_OpportunityId"), ("forT_OppNameIn", "varT_OpportunityName"),
               ("forT_AccountIdIn", "varT_AccountId"), ("forT_AccountNameIn", "varT_AccountName"),
               ("forT_ContactIdIn", "varT_ContactId"), ("forT_ContactNameIn", "varT_ContactName")]:
    s.formula(n, "String", f"TRIM({{!{src}}})", f"{src} without leading or trailing spaces")
s.decision("Which_Search",
           [("By_Opportunity_Id", "and", [("forT_OppIdIn", "IsBlank", False)], "Is_Valid_Opportunity_Id", "Opportunity Id"),
            ("By_Opportunity_Name", "and", [("forT_OppNameIn", "IsBlank", False)], "Get_Opps_By_Name", "Opportunity name"),
            ("By_Account", "or", [("forT_AccountIdIn", "IsBlank", False), ("forT_AccountNameIn", "IsBlank", False)],
             "Can_Filter_By_Account", "Account"),
            ("By_Contact", "or", [("forT_ContactIdIn", "IsBlank", False), ("forT_ContactNameIn", "IsBlank", False)],
             "Can_Read_Contacts", "Contact")],
           "Set_No_Input", default_label="Nothing given")
OPP_FIELDS = ["Id", "Name", "StageName", "Amount", "CloseDate", "AccountId"]
# --- by Id
s.formula("forB_ValidOppId", "Boolean",
          'AND(OR(LEN({!forT_OppIdIn}) = 15, LEN({!forT_OppIdIn}) = 18), BEGINS({!forT_OppIdIn}, "006"), '
          'REGEX({!forT_OppIdIn}, "[a-zA-Z0-9]+"))', "The Id is 15 or 18 letters and digits and starts with 006")
s.decision("Is_Valid_Opportunity_Id", [("Valid_Opportunity_Id", "and", [("forB_ValidOppId", "EqualTo", True)], "Get_Opps_By_Id", "Valid")],
           "Set_Invalid_Opp_Id", default_label="Not an Opportunity Id")
s.lookup("Get_Opps_By_Id", "Opportunity", [("Id", "EqualTo", "=forT_OppIdIn")], OPP_FIELDS, "Set_Scope_Id", "Set_Failed",
         first=False, output="varR_Opps", limit=2)
s.assign("Set_Scope_Id", [("varT_Scope", "Assign", "ID")], "Count_Opportunities")
# --- by name
s.lookup("Get_Opps_By_Name", "Opportunity", [("Name", "Contains", "=forT_OppNameIn")], OPP_FIELDS, "Set_Scope_Name",
         "Set_Failed", first=False, output="varR_Opps", limit=51, sort=("Name", "Asc"))
s.assign("Set_Scope_Name", [("varT_Scope", "Assign", "NAME")], "Count_Opportunities")
# --- by Account
s.decision("Can_Filter_By_Account",
           [("Account_Fields_Read", "and", [("varB_OppAccountRead", "EqualTo", True), ("varB_AccountRead", "EqualTo", True)],
             "Lookup_Account", "Readable")], "Set_No_Account_Access", default_label="Not readable")
s.subflow("Lookup_Account", "SUB_Account_Lookup",
          [("varT_OutcomeCode", "varT_AccountOutcome"), ("varT_Message", "varT_AccountMessage"),
           ("varT_SingleAccountId", "varT_ScopeAccountId"), ("varT_SingleAccountName", "varT_ScopeAccountName")],
          "Account_Found", inputs=[("varT_AccountId", "=forT_AccountIdIn"), ("varT_AccountName", "=forT_AccountNameIn")])
s.decision("Account_Found", [("One_Account", "and", [("varT_AccountOutcome", "EqualTo", "ONE")], "Get_Opps_By_Account",
                              "One Account"),
                             ("Name_Not_An_Account", "and", [("varT_AccountOutcome", "EqualTo", "NO_MATCH"),
                                                             ("forT_AccountIdIn", "IsBlank", True),
                                                             ("forT_AccountNameIn", "IsBlank", False),
                                                             ("varB_ContactRead", "EqualTo", True)],
                              "Try_As_Contact", "No Account by that name: try it as a Contact")],
           "Set_Account_Message", default_label="Not one Account")
s.assign("Try_As_Contact", [("varT_ContactName", "Assign", "=forT_AccountNameIn"), ("varB_TriedAsContact", "Assign", True)],
         "Get_Contacts_By_Name")
s.lookup("Get_Opps_By_Account", "Opportunity", [("AccountId", "EqualTo", "=varT_ScopeAccountId")], OPP_FIELDS,
         "Set_Scope_Account", "Set_Failed", first=False, output="varR_Opps", limit=51, sort=("Name", "Asc"))
s.assign("Set_Scope_Account", [("varT_Scope", "Assign", "ACCOUNT")], "Count_Opportunities")
s.assign("Set_Account_Message", [("varT_OutcomeCode", "Assign", "=forT_AccountOutcomeCode"),
                                 ("varT_Message", "Assign", "=varT_AccountMessage")])
s.formula("forT_AccountOutcomeCode", "String", '"ACCOUNT_" & {!varT_AccountOutcome}',
          "Outcome code for an Account that was not resolved to one")
# --- by Contact
s.decision("Can_Read_Contacts", [("Contact_Read", "and", [("varB_ContactRead", "EqualTo", True)], "Contact_Input",
                                  "Contact Read")], "Set_No_Contact_Access", default_label="No Contact Read")
s.formula("forB_ValidContactId", "Boolean",
          'AND(OR(LEN({!forT_ContactIdIn}) = 15, LEN({!forT_ContactIdIn}) = 18), BEGINS({!forT_ContactIdIn}, "003"), '
          'REGEX({!forT_ContactIdIn}, "[a-zA-Z0-9]+"))', "The Id is 15 or 18 letters and digits and starts with 003")
s.decision("Contact_Input",
           [("Contact_Id_Given", "and", [("forT_ContactIdIn", "IsBlank", False)], "Is_Valid_Contact_Id", "Contact Id")],
           "Get_Contacts_By_Name", default_label="Contact name")
s.decision("Is_Valid_Contact_Id", [("Valid_Contact_Id", "and", [("forB_ValidContactId", "EqualTo", True)], "Get_Contacts_By_Id",
                                    "Valid")], "Set_Invalid_Contact_Id", default_label="Not a Contact Id")
CON_FIELDS = ["Id", "Name", "AccountId"]
s.lookup("Get_Contacts_By_Id", "Contact", [("Id", "EqualTo", "=forT_ContactIdIn")], CON_FIELDS, "Loop_Through_Contacts",
         "Set_Failed", first=False, output="varR_Contacts", limit=2)
s.lookup("Get_Contacts_By_Name", "Contact", [("Name", "Contains", "=forT_ContactNameIn")], CON_FIELDS,
         "Loop_Through_Contacts", "Set_Failed", first=False, output="varR_Contacts", limit=6, sort=("Name", "Asc"))
s.loop("Loop_Through_Contacts", "varR_Contacts", "Add_Contact_Row", "Count_Contacts")
s.formula("forT_LoopContactName", "String", lookalike("{!Loop_Through_Contacts.Name}"), "Contact name with look-alikes (L-1)")
s.formula("forT_ContactRow", "String",
          'TEXT({!varN_ContactCount} + 1) & ". [" & {!forT_LoopContactName} & "](/lightning/r/Contact/" & '
          '{!Loop_Through_Contacts.Id} & "/view) – Contact Id: " & {!Loop_Through_Contacts.Id} & {!con_NewLine}',
          "One numbered Contact line with its record link and Id")
s.formula("forT_LoopContactAccountId", "String",
          'IF({!varB_ContactAccountIdRead}, {!Loop_Through_Contacts.AccountId}, "")',
          "The Contact's Account Id, only when the user can read Contact.AccountId")
s.assign("Add_Contact_Row", [("varT_ContactRows", "Add", "=forT_ContactRow"), ("varN_ContactCount", "Add", 1),
                             ("varT_ContactId", "Assign", "=Loop_Through_Contacts.Id"),
                             ("varT_ContactNameDisplay", "Assign", "=forT_LoopContactName"),
                             ("varT_ContactAccountId", "Assign", "=forT_LoopContactAccountId")], "Loop_Through_Contacts")
s.decision("Count_Contacts",
           [("No_Contact", "and", [("varN_ContactCount", "EqualTo", 0)], "Set_Contact_No_Match", "None"),
            ("One_Contact", "and", [("varN_ContactCount", "EqualTo", 1)], "Get_Contact_Roles", "One"),
            ("Too_Many_Contacts", "and", [("varN_ContactCount", "GreaterThan", 5)], "Set_Contact_Too_Many", "More than 5")],
           "Set_Contact_Many", default_label="2 to 5")
s.lookup("Get_Contact_Roles", "OpportunityContactRole", [("ContactId", "EqualTo", "=varT_ContactId")],
         ["Id", "OpportunityId"], "Loop_Through_Roles", "Set_Failed", first=False, output="varR_Roles", limit=50)
s.loop("Loop_Through_Roles", "varR_Roles", "Add_Role_Opportunity_Id", "Add_Placeholder_Id")
s.assign("Add_Role_Opportunity_Id", [("varT_RoleOppIds", "Add", "=Loop_Through_Roles.OpportunityId")], "Loop_Through_Roles")
s.assign("Add_Placeholder_Id", [("varT_RoleOppIds", "Add", "=con_NoMatchId")], "Get_Opps_By_Contact")
s.lookup("Get_Opps_By_Contact", "Opportunity",
         [("ContactId", "EqualTo", "=varT_ContactId"), ("Id", "In", "=varT_RoleOppIds")], OPP_FIELDS,
         "Set_Scope_Contact", "Set_Failed", first=False, output="varR_Opps", limit=51, sort=("Name", "Asc"), logic="or")
s.assign("Set_Scope_Contact", [("varT_Scope", "Assign", "CONTACT")], "Count_Opportunities")
s.decision("Has_Contact_Account",
           [("Account_Readable", "and", [("varT_ContactAccountId", "IsBlank", False), ("varB_AccountRead", "EqualTo", True)],
             "Get_Contact_Account", "Has a readable Account")], "Set_Contact_No_Account", default_label="No Account")
s.lookup("Get_Contact_Account", "Account", [("Id", "EqualTo", "=varT_ContactAccountId")], ["Id", "Name"],
         "Contact_Account_Visible", "Set_Failed")
s.decision("Contact_Account_Visible", [("Contact_Account_Is_Visible", "and", [("Get_Contact_Account", "IsNull", False)], "Set_Offer_Account",
                                        "Visible")], "Set_Contact_No_Account", default_label="Not visible")
s.formula("forT_ContactLink", "String",
          '"[" & {!varT_ContactNameDisplay} & "](/lightning/r/Contact/" & {!varT_ContactId} & "/view)"',
          "Link to the Contact")
s.formula("forT_ContactAccountLink", "String",
          '"[" & ' + lookalike("{!Get_Contact_Account.Name}") + ' & "](/lightning/r/Account/" & {!Get_Contact_Account.Id} & "/view)"',
          "Link to the Contact's Account")
s.template("textT_OfferAccount",
           "No Opportunity is linked directly to the Contact {!forT_ContactLink}. Opportunities belong to Accounts, and "
           "this Contact's Account is {!forT_ContactAccountLink}.\n\nDo you want me to list that Account's Opportunities? "
           "They belong to the Account, not necessarily to this Contact.")
s.template("textT_ContactNoAccount",
           "No Opportunity is linked directly to the Contact {!forT_ContactLink}, and the Contact isn't linked to an "
           "Account you can access, so there are no Account Opportunities to offer.")
s.assign("Set_Offer_Account", [("varT_OutcomeCode", "Assign", "CONTACT_NONE_ACCOUNT_OFFERED"),
                               ("varT_Message", "Assign", "=textT_OfferAccount"),
                               ("varT_OfferedAccountId", "Assign", "=Get_Contact_Account.Id")])
s.assign("Set_Contact_No_Account", [("varT_OutcomeCode", "Assign", "CONTACT_NONE"),
                                    ("varT_Message", "Assign", "=textT_ContactNoAccount")])
s.formula("forT_ContactNameTyped", "String", lookalike("{!forT_ContactNameIn}"), "Contact name typed, with look-alikes")
s.template("textT_ContactMany", "Several Contacts you can access match \"{!forT_ContactNameTyped}\":\n\n{!varT_ContactRows}\n"
                                "Which Contact do you mean? Give me their Contact record Id.")
s.assign("Set_Contact_Many", [("varT_OutcomeCode", "Assign", "CONTACT_MANY"), ("varT_Message", "Assign", "=textT_ContactMany")])
s.assign("Set_Contact_Too_Many", [("varT_OutcomeCode", "Assign", "CONTACT_TOO_MANY"),
                                  ("varT_Message", "Assign",
                                   "More than 5 Contacts you can access match that name. Give me more of the name, or "
                                   "the Contact record Id.")])
s.formula("forT_ContactNoMatchMessage", "String",
          'IF({!varB_TriedAsContact}, "I couldn\'t find an Account or a Contact with that name among the records you can '
          'access.", "I couldn\'t find a Contact with those details among the Contacts you can access.")',
          "No-match message; names both when the name was tried as an Account and as a Contact")
s.assign("Set_Contact_No_Match", [("varT_OutcomeCode", "Assign", "=forT_ContactNoMatchCode"),
                                  ("varT_Message", "Assign", "=forT_ContactNoMatchMessage")])
s.formula("forT_ContactNoMatchCode", "String", 'IF({!varB_TriedAsContact}, "NO_MATCH", "CONTACT_NO_MATCH")',
          "Outcome code when no Contact matched")
s.assign("Set_Invalid_Contact_Id", [("varT_OutcomeCode", "Assign", "CONTACT_INVALID_ID"),
                                    ("varT_Message", "Assign",
                                     "That doesn't look like a Contact record Id. A Contact Id has 15 or 18 letters and "
                                     "digits and starts with 003.")])
# --- counting and routing
s.assign("Count_Opportunities", [("varN_Total", "AssignCount", "=varR_Opps")], "Route_Count")
s.decision("Route_Count",
           [("None_For_Contact", "and", [("varN_Total", "EqualTo", 0), ("varT_Scope", "EqualTo", "CONTACT")],
             "Has_Contact_Account", "None linked to the Contact"),
            ("None_Found", "and", [("varN_Total", "EqualTo", 0)], "Set_No_Match", "None")],
           "Loop_Collect_Account_Ids", default_label="Found")
s.formula("forB_ShowAccount", "Boolean", "AND({!varB_OppAccountRead}, {!varB_AccountRead})",
          "The Account column can be shown: Read on Opportunity.AccountId and on Account")
s.loop("Loop_Collect_Account_Ids", "varR_Opps", "Has_Account_Id", "Count_Account_Ids")
s.decision("Has_Account_Id",
           [("Account_Id_Shown", "and", [("Loop_Collect_Account_Ids.AccountId", "IsNull", False),
                                         ("forB_ShowAccount", "EqualTo", True)], "Add_Account_Id", "Yes")],
           "Loop_Collect_Account_Ids", default_label="No")
s.assign("Add_Account_Id", [("varT_AccountIds", "Add", "=Loop_Collect_Account_Ids.AccountId")], "Loop_Collect_Account_Ids")
s.assign("Count_Account_Ids", [("varN_AccountIdCount", "AssignCount", "=varT_AccountIds")], "Any_Account_Ids")
s.decision("Any_Account_Ids", [("Some", "and", [("varN_AccountIdCount", "GreaterThan", 0)], "Get_Row_Accounts", "Some")],
           "Loop_Rows", default_label="None")
s.lookup("Get_Row_Accounts", "Account", [("Id", "In", "=varT_AccountIds")], ["Id", "Name"], "Loop_Rows", "Set_Failed",
         first=False, output="varR_RowAccounts", limit=51)
s.loop("Loop_Rows", "varR_Opps", "Track_Name", "Set_Result")
s.formula("forB_DuplicateSoFar", "Boolean", "OR({!varB_HasDuplicates}, {!Loop_Rows.Name} = {!varT_PrevName})",
          "True once two Opportunities in the result share a name (the result is sorted by name)")
s.assign("Track_Name", [("varB_HasDuplicates", "Assign", "=forB_DuplicateSoFar"),
                        ("varT_PrevName", "Assign", "=Loop_Rows.Name")], "Within_Page")
s.decision("Within_Page", [("Shown", "and", [("varN_Row", "LessThan", 10)], "Reset_Row_Account", "Row shown")],
           "Loop_Rows", default_label="Beyond the first 10")
s.formula("forT_RowAccountDefault", "String",
          'IF(NOT({!forB_ShowAccount}), "Not available", IF(ISBLANK({!Loop_Rows.AccountId}), "None", "Not available"))',
          "Account cell before the visible Accounts are matched")
s.assign("Reset_Row_Account", [("varT_RowAccount", "Assign", "=forT_RowAccountDefault")], "Loop_Row_Accounts")
s.loop("Loop_Row_Accounts", "varR_RowAccounts", "Is_Row_Account", "Add_Row")
s.formula("forB_IsRowAccount", "Boolean", "{!Loop_Row_Accounts.Id} = {!Loop_Rows.AccountId}",
          "This visible Account is the row's Account")
s.decision("Is_Row_Account", [("Match", "and", [("forB_IsRowAccount", "EqualTo", True)], "Set_Row_Account", "Match")],
           "Loop_Row_Accounts", default_label="No match")
s.formula("forT_RowAccountLink", "String",
          '"[" & ' + lookalike("{!Loop_Row_Accounts.Name}") + ' & "](/lightning/r/Account/" & {!Loop_Row_Accounts.Id} & "/view)"',
          "Link to the row's Account")
s.assign("Set_Row_Account", [("varT_RowAccount", "Assign", "=forT_RowAccountLink")], "Loop_Row_Accounts")
s.formula("forT_AmountDigits", "String", "TEXT(FLOOR(ABS({!Loop_Rows.Amount})))", "Whole part of the Amount, as digits")
s.formula("forT_AmountGrouped", "String",
          'IF(LEN({!forT_AmountDigits}) > 9, LEFT({!forT_AmountDigits}, LEN({!forT_AmountDigits}) - 9) & "," & '
          'MID({!forT_AmountDigits}, LEN({!forT_AmountDigits}) - 8, 3) & "," & MID({!forT_AmountDigits}, '
          'LEN({!forT_AmountDigits}) - 5, 3) & "," & RIGHT({!forT_AmountDigits}, 3), '
          'IF(LEN({!forT_AmountDigits}) > 6, LEFT({!forT_AmountDigits}, LEN({!forT_AmountDigits}) - 6) & "," & '
          'MID({!forT_AmountDigits}, LEN({!forT_AmountDigits}) - 5, 3) & "," & RIGHT({!forT_AmountDigits}, 3), '
          'IF(LEN({!forT_AmountDigits}) > 3, LEFT({!forT_AmountDigits}, LEN({!forT_AmountDigits}) - 3) & "," & '
          'RIGHT({!forT_AmountDigits}, 3), {!forT_AmountDigits})))',
          "Whole part of the Amount with thousands separators")
s.formula("forT_Amount", "String",
          'IF(NOT({!varB_AmountRead}), "Not available", IF(ISBLANK({!Loop_Rows.Amount}), "None", '
          'IF({!Loop_Rows.Amount} < 0, "-", "") & {!forT_AmountGrouped} & "." & '
          'RIGHT("0" & TEXT(ROUND(MOD(ABS({!Loop_Rows.Amount}), 1) * 100, 0)), 2)))',
          "Amount for display: Not available without Read on Amount, None when empty")
s.formula("forT_Row", "String",
          '"| " & TEXT({!varN_Row} + 1) & " | [" & ' + lookalike("{!Loop_Rows.Name}") + ' & "](/lightning/r/Opportunity/" & '
          '{!Loop_Rows.Id} & "/view) | " & ' + lookalike("TEXT({!Loop_Rows.StageName})") + ' & " | " & {!forT_Amount} & '
          '" | " & TEXT({!Loop_Rows.CloseDate}) & " | " & {!varT_RowAccount} & " |" & {!con_NewLine}',
          "One table row: number, linked name, Stage, Amount, Close Date, Account")
s.formula("forT_OppIdToken", "String", 'IF({!varN_Row} = 0, "", ",") & {!Loop_Rows.Id}',
          "Comma-separated Opportunity Ids shown, in table order")
s.assign("Add_Row", [("varT_Rows", "Add", "=forT_Row"), ("varT_ResultIds", "Add", "=forT_OppIdToken"),
                     ("varN_Row", "Add", 1)], "Loop_Rows")
s.formula("forT_TotalLabel", "String", 'IF({!varN_Total} > 50, "more than 50", TEXT({!varN_Total}))', "Number of matches")
s.formula("forT_OppNameTyped", "String", lookalike("{!forT_OppNameIn}"), "Opportunity name typed, with look-alikes")
s.formula("forT_ScopeAccountLink", "String",
          '"[" & {!varT_ScopeAccountName} & "](/lightning/r/Account/" & {!varT_ScopeAccountId} & "/view)"',
          "Link to the Account searched")
s.formula("forT_Header", "String",
          'CASE({!varT_Scope}, "ID", "Here is the Opportunity with that Id:", '
          '"NAME", IF({!varN_Total} = 1, "I found 1 Opportunity matching \\"" & {!forT_OppNameTyped} & "\\":", '
          '"I found " & {!forT_TotalLabel} & " Opportunities matching \\"" & {!forT_OppNameTyped} & "\\":"), '
          '"ACCOUNT", "Opportunities of the Account " & {!forT_ScopeAccountLink} & " (" & {!forT_TotalLabel} & "). '
          'They belong to the Account:", '
          '"CONTACT", "Opportunities linked directly to the Contact " & {!forT_ContactLink} & " (" & {!forT_TotalLabel} & "):", '
          '"")', "First line of the result, by search type")
s.formula("forT_Footer", "String",
          'IF({!varN_Total} > 10, "I\'m showing the first 10. Give more of the Opportunity name, or the Account, to '
          'narrow the list. ", "") & IF({!varB_HasDuplicates}, "Some of these Opportunities have the same name: use the '
          'Stage, Amount, Close Date or the record link to tell them apart, or give me the Opportunity record Id.", "")',
          "Notes after the table: more than 10 matches, duplicate names")
s.template("textT_Result",
           "{!forT_Header}\n\n| # | Opportunity | Stage | Amount | Close Date | Account |\n|---|---|---|---|---|---|\n"
           "{!varT_Rows}\n{!forT_Footer}")
s.assign("Set_Result", [("varT_OutcomeCode", "Assign", "=forT_FoundCode"), ("varT_Message", "Assign", "=textT_Result"),
                        ("varT_ResultOpportunityIds", "Assign", "=varT_ResultIds")])
s.formula("forT_FoundCode", "String", 'IF({!varN_Total} = 1, "ONE", "MANY")', "Outcome code for a result with matches")
s.formula("forT_NoMatchMessage", "String",
          'CASE({!varT_Scope}, "ID", "I couldn\'t find an Opportunity with that Id among the Opportunities you can access.", '
          '"NAME", "I couldn\'t find an Opportunity matching \\"" & {!forT_OppNameTyped} & "\\" among the Opportunities you '
          'can access.", "ACCOUNT", "The Account " & {!forT_ScopeAccountLink} & " has no Opportunities you can access.", '
          '"I couldn\'t find any Opportunities you can access.")', "Fixed no-match message, by search type")
s.assign("Set_No_Match", [("varT_OutcomeCode", "Assign", "NO_MATCH"), ("varT_Message", "Assign", "=forT_NoMatchMessage")])
s.assign("Set_Invalid_Opp_Id", [("varT_OutcomeCode", "Assign", "INVALID_ID"),
                                ("varT_Message", "Assign",
                                 "That doesn't look like an Opportunity record Id. An Opportunity Id has 15 or 18 "
                                 "letters and digits and starts with 006.")])
s.assign("Set_No_Input", [("varT_OutcomeCode", "Assign", "NO_INPUT"),
                          ("varT_Message", "Assign",
                           "Which Opportunities do you want? Give me an Opportunity name or record Id, or an Account to "
                           "list its Opportunities.")])
s.assign("Set_No_Access", [("varT_OutcomeCode", "Assign", "NO_ACCESS"),
                           ("varT_Message", "Assign",
                            "You don't have access to Opportunities in Salesforce, so I can't show any. If you need it, "
                            "ask your Salesforce administrator.")])
s.assign("Set_No_Account_Access", [("varT_OutcomeCode", "Assign", "NO_ACCOUNT_ACCESS"),
                                   ("varT_Message", "Assign",
                                    "You can't see Accounts or the Account of an Opportunity in Salesforce, so I can't "
                                    "list an Account's Opportunities. If you need it, ask your Salesforce administrator.")])
s.assign("Set_No_Contact_Access", [("varT_OutcomeCode", "Assign", "NO_CONTACT_ACCESS"),
                                   ("varT_Message", "Assign",
                                    "You don't have access to Contacts in Salesforce, so I can't look up a Contact's "
                                    "Opportunities. If you need it, ask your Salesforce administrator.")])
s.assign("Set_Failed", [("varT_OutcomeCode", "Assign", "FAILED"), ("varT_Message", "Assign", FAIL_MSG),
                        ("varT_ResultOpportunityIds", "Assign", ""), ("varT_OfferedAccountId", "Assign", "")])
for n, d in [("varB_OppRead", False), ("varB_AmountRead", False), ("varB_OppAccountRead", False),
             ("varB_OppAccessFailed", True), ("varB_AccountRead", False), ("varB_ContactRead", False),
             ("varB_ContactAccountIdRead", False), ("varB_RelatedAccessFailed", True), ("varB_HasDuplicates", False), ("varB_TriedAsContact", False)]:
    s.var(n, "Boolean", default=d)
for n in ["varN_Total", "varN_Row", "varN_ContactCount", "varN_AccountIdCount"]:
    s.var(n, "Number", default=0)
s.var("varR_Opps", "SObject", coll=True, obj="Opportunity")
s.var("varR_RowAccounts", "SObject", coll=True, obj="Account")
s.var("varR_Contacts", "SObject", coll=True, obj="Contact")
s.var("varR_Roles", "SObject", coll=True, obj="OpportunityContactRole")
s.var("varT_AccountIds", "String", coll=True)
s.var("varT_RoleOppIds", "String", coll=True)
for n in ["varT_OpportunityId", "varT_OpportunityName", "varT_AccountId", "varT_AccountName", "varT_ContactId",
          "varT_ContactName"]:
    s.var(n, "String", inp=True)
for n in ["varT_OutcomeCode", "varT_Message", "varT_ResultOpportunityIds", "varT_OfferedAccountId"]:
    s.var(n, "String", out=True, default="")
for n in ["varT_Scope", "varT_Rows", "varT_ResultIds", "varT_PrevName", "varT_RowAccount", "varT_AccountOutcome",
          "varT_AccountMessage", "varT_ScopeAccountId", "varT_ScopeAccountName", "varT_ContactRows",
          "varT_ContactNameDisplay", "varT_ContactAccountId"]:
    s.var(n, "String", default="")
s.write(OUT)
print("ok")
