"""S43: add varB_CanCreateAccountCase to SUB_Case_Create_Access_Check (Account-based Case, no Contact)."""
import sys
p = sys.argv[1]; t = open(p, encoding="utf-8").read()
def rep(old, new, count=1):
    global t
    assert t.count(old) == count, (old[:80], t.count(old))
    t = t.replace(old, new)
false_item = lambda n: f"""        <assignmentItems>
            <assignToReference>{n}</assignToReference>
            <operator>Assign</operator>
            <value>
                <booleanValue>false</booleanValue>
            </value>
        </assignmentItems>
"""
ref_item = lambda n, r: f"""        <assignmentItems>
            <assignToReference>{n}</assignToReference>
            <operator>Assign</operator>
            <value>
                <elementReference>{r}</elementReference>
            </value>
        </assignmentItems>
"""
# Set_Denied: also false for the Account-only output
rep(false_item("varB_CanLinkAccount") + "    </assignments>\n    <assignments>\n        <name>Set_Result</name>",
    false_item("varB_CanLinkAccount") + false_item("varB_CanCreateAccountCase") +
    "    </assignments>\n    <assignments>\n        <name>Set_Result</name>")
rep(ref_item("varB_CanLinkAccount", "forB_CanLinkAccount") + "    </assignments>",
    ref_item("varB_CanLinkAccount", "forB_CanLinkAccount") + ref_item("varB_CanCreateAccountCase", "forB_CanCreateAccountCase") + "    </assignments>")
# formula
anchor = "    <formulas>\n        <description>Account Read and Edit on Case.AccountId"
rep(anchor, """    <formulas>
        <description>S43: Account-based Case without a Contact: Case Create, Account Read and Edit on Case Subject, Description, Origin, Priority and AccountId</description>
        <name>forB_CanCreateAccountCase</name>
        <dataType>Boolean</dataType>
        <expression>AND(NOT(ISBLANK({!Get_Case_Create.Id})), NOT(ISBLANK({!Get_Account_Read.Id})), CONTAINS({!varT_EditableFields}, &quot;|Case.Subject|&quot;), CONTAINS({!varT_EditableFields}, &quot;|Case.Description|&quot;), CONTAINS({!varT_EditableFields}, &quot;|Case.Origin|&quot;), CONTAINS({!varT_EditableFields}, &quot;|Case.Priority|&quot;), CONTAINS({!varT_EditableFields}, &quot;|Case.AccountId|&quot;))</expression>
    </formulas>
""" + anchor)
# output variable
rep("""    <variables>
        <name>varB_CanLinkAccount</name>""", """    <variables>
        <name>varB_CanCreateAccountCase</name>
        <dataType>Boolean</dataType>
        <isCollection>false</isCollection>
        <isInput>false</isInput>
        <isOutput>true</isOutput>
        <value>
            <booleanValue>false</booleanValue>
        </value>
    </variables>
    <variables>
        <name>varB_CanLinkAccount</name>""")
rep("because an empty In filter would read every row.</description>",
    "because an empty In filter would read every row. v3 (S43): also returns varB_CanCreateAccountCase = Case Create, Account Read and Edit on Case Subject, Description, Origin, Priority and AccountId, for a Case on an Account without a Contact.</description>")
open(p, "w", encoding="utf-8").write(t); print("patched")
