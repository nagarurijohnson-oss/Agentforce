# S44 — Restricted-user security tests and v16 panel plan (2026-12-01)

**Org:** MAX `00DjV000003BVbRUAW`. **Agent state (read back before and after):** v14 Active, v15 and v16 Inactive.
Nothing activated, no permanent permission, no org setting, no business record changed. Nothing merged to `main`.

## Terminology (corrected)

- `DATA_Case_Create` is the **permission set**: Case Read/Create, Read/Edit on 6 Case fields, flow access.
- `CRA_Case_Create` is the **custom permission** inside it. Both Case flows check `$Permission.CRA_Case_Create`.
- `DATA_Opportunity_Read_Only` is the Opportunity **permission set** (assigned to nobody).

## Test-only Apex (approved option a)

No Apex was added to the agent. The tests call the same Flows the agent calls, as synthetic Minimum Access users holding
the **exact permission sets of CRA UAT Restricted** (`APP_Contact_Read_Agent`, `DATA_Contact_Read_Only`,
`APP_Contact_Read_Agent_Panel_Access`), with `System.runAs`.

Run as a **check-only validation** `0AfjV000006vfuFSAQ` (RunSpecifiedTests): the classes, users, permission sets and
records exist only for the run and are rolled back. Read back after: the new class is not in the org, no S44 Accounts,
Opportunities, Cases, users or permission sets exist. **14/14 passed.**

| Class | Method | Proves | Result |
|---|---|---|---|
| CRA_CaseCreateFlowSecurityTest (1.1, extended) | accountCaseDeniedForRestrictedUser | Test 3: restricted user (reads Accounts, no Case access, no `CRA_Case_Create`) is refused an Account-only Case at draft and create; 0 Cases | PASS |
| | caseAccessWithoutCustomPermissionIsDenied | `CRA_Case_Create` enforced on its own: Case Create + Edit on all 6 fields (platform allows) but no custom permission → refused for Account and Contact Cases, draft and create | PASS |
| | authorizedUserCreatesOneAccountCase | Control: same user + `DATA_Case_Create` → draft creates nothing, Confirm creates one Account-only Case (no Contact, real Case Number), repeat → DUPLICATE | PASS |
| | 6 existing S33/S34 methods | Contact-based Case rules unchanged | 6 PASS |
| CRA_OpportunitySearchFlowSecurityTest (new) | restrictedUserIsDeniedOpportunities | Test 2: no Opportunity Read (Schema + USER_MODE query fails); access check all false; search by name, Id and Account → NO_ACCESS with no name, Id or Amount in the reply | PASS |
| | authorizedUserReadsWithoutChangingTheOpportunity | Control: + `DATA_Opportunity_Read_Only` → ONE by name and by Id; SystemModstamp unchanged (read-only) | PASS |
| | restrictedUserCannotReadKnowledge | Test 4: Knowledge__kav not even described for her; USER_MODE query fails | PASS |
| | opportunityNameMarkupIsNeutralised | L-1: `<b>`, `[link](javascript:)`, `*x*`, `|` in an Opportunity name reach the agent only as look-alikes | PASS |
| | accountNameMarkupIsNeutralised | L-1: the same for an Account name through `SUB_Account_Lookup`, as the restricted user | PASS |

Test 4 overall (restricted context): Contact and Account readable (existing S14/S24 evidence + Account Read asserted
above); Opportunity, Case and Knowledge denied. Static check: of the 8 flows, only `SUB_Case_Create_Confirmed` has create
elements (2, both Case); none has update or delete elements.

## L-1 revalidation (High)

v14–v16 search through Flows, not the `CRA_ContactSearchAction` Apex where L-1 was fixed. Checked: every display formula
in the 5 flows that output record text maps all 12 characters to look-alikes, except Email and Account Website, which
keep `_` by design (same as the Apex fix). The two L-1 tests above pass. **Status: fixed at the data layer for v16;
still open until the panel check** (runbook P-1, P-5, R-4), as it has been since S25.

## Test 5

Not run: the panel runs only the Active version. Runbook: `runbooks/v16-lightning-panel-test.md` (window, operator,
restricted sign-in without changing login settings, 16 steps, rollback to v14).

## Not deployed

The two test classes are in the repo only. The org still has `CRA_CaseCreateFlowSecurityTest` 1.0 (27 Nov). Deploying
them as permanent regression tests is a separate decision.
