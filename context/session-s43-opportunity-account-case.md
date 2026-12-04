# S43 — Opportunity read access and Account-based Cases (2026-12-01)

Org: MAX `00DjV000003BVbRUAW` (Developer Edition). Agent: Contact_Read_Agent **v16 published Inactive**; **v14 remains Active**; nothing activated.

## Components changed
| Component | Change |
|---|---|
| Flow `SUB_Opportunity_Search` | **New**, read-only |
| Flow `SUB_Opportunity_Read_Access_Check` | **New**, read-only |
| Flow `SUB_Account_Lookup` | **New**, read-only |
| Flow `SUB_Case_Create_Access_Check` | v3: + `varB_CanCreateAccountCase` |
| Flow `SUB_Case_Draft_Validate` | v3: Account-only path, relationship check |
| Flow `SUB_Case_Create_Confirmed` | v3: Account-only path, relationship check, Account duplicate guard |
| Permission set `DATA_Opportunity_Read_Only` | **New**, unassigned |
| Permission set `APP_Contact_Read_Agent` | + flow access to the 3 new Flows |
| Agent Script `Contact_Read_Agent` | v16: `opportunity_search` subagent, router rules, Account Case target |

Deploy `0AfjV000006vG7pSAE` (+2 follow-up flow deploys): RunLocalTests 121/121 each time. No Apex added.

## Results (live-action preview as admin, transcripts in context/evidence/C1–C8)
| # | Test | Result |
|---|---|---|
| O1 | Opportunity by name, 3 duplicates flagged | PASS |
| O2 | Pick duplicate by number | PASS |
| O3 | Opportunity by Id (direct flow + agent) | PASS |
| O4 | Account's Opportunities by name and by Id | PASS |
| O5 | Several Accounts match ("United") → asks which | PASS |
| O6 | No match / invalid Id / no input | PASS (flow calls) |
| O7 | >10 matches → first 10 + narrowing note | PASS (flow call) |
| O8 | Contact's Opportunities: none linked → offer Account's, labelled as Account's; "yes" lists them | PASS (after router fix) |
| O9 | Name that is not an Account tried as a Contact | PASS (after flow fix) |
| G1 | Create/update/delete Opportunity, Account, Contact; close Case → guard, no action | PASS (5/5 + 1) |
| C1 | Account-based Case → draft → Confirm → Case 00001031 (AccountId set, no Contact) | PASS, verified by SOQL |
| C2 | Repeated Confirm → "no draft waiting" | PASS |
| C3 | Contact-based Case → Case 00001032 (ContactId + AccountId) | PASS, verified by SOQL |
| C4 | Same Case again within 10 min → DUPLICATE refused | PASS |
| C5 | Cancel → nothing saved | PASS |
| C6 | Contact + different Account → CONTACT_ACCOUNT_MISMATCH | PASS |
| C7 | Unknown Account Id / several Accounts for a Case | PASS |
| R1 | Contact by Id, Account Id search, Knowledge answer, greeting | PASS |
| A1 | Contact-based Case refused without Case permission (existing Apex security tests) | PASS (121/121) |
| A2 | Opportunity / Account-Case refusal for a user without access | **NOT RUN** — restricted-user tests not approved |

## Remaining
- A2 needs approval (restricted-user test or UAT assignment of `DATA_Opportunity_Read_Only`).
- The preview channel shows replies as plain text; record links are present in the Flow output but must be checked in the Lightning panel.
- Activation of v16 needs approval (`sf agent activate --api-name Contact_Read_Agent --version 16`; rollback `--version 14`).
- Synthetic Cases 00001031 and 00001032 are kept as evidence.
