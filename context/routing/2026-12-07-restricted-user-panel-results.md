## Status (2026-12-07, 13:25 UTC; outstanding tests updated 14:05 UTC)

| Item | State |
|---|---|
| Restricted-user Lightning panel | **Working** (reported by Nagaruri Johnson after the Flow access fix) |
| Root cause of the earlier "couldn't run" replies | **Flow access**: the 7 CRA read Flows did not require their per-Flow grant, so the grants in `APP_Contact_Read_Agent` did not count, and the user (no Run Flows) was refused before any Flow started |
| Fix | Restrict-access option on 7 Flows (new Flow versions, old ones kept); `APP_Contact_Read_Agent` assigned to both System Administrators |
| Prompt Template User + Einstein Prompt Templates licence on `cra.uat.restricted` | **Kept** as part of the normal agent permissions (assignment 0PajV00000A7xaISAR, licence 2LAjV000002IyfhWAC) |
| Active agent version | **v21** (activated 11:56:59 UTC under the admin account, not by this session). Unchanged |
| Temporary trace | **Removed**: trace flags 7tfjV000001OCCLQA4, 7tfjV000001OC7VQAW and 7tfjV000001OCAjQAO, and debug level CRA_Restricted_Trace, deleted and checked |

## Panel run as `cra.uat.restricted` (13:09–13:11 UTC), with the debug log for each

Each request was logged as an agent action call under the restricted user. None logged an error or a record write.

| Request | Flow and log | What the Flow returned | Result |
|---|---|---|---|
| Contact search: Stella Pavlova | `SUB_Contact_Search`, 07LjV0000040VEPUA2 | Access check passed; `SINGLE_MATCH`: 1 Contact (003jV0000086HOGQA2) with its Lightning link and Account name | **PASS** |
| Account lookup: Northwind | `SUB_Account_Lookup`, 07LjV0000040OGAUA2 | Account Read passed. Account Phone, Website and Billing Address aren't readable, so they weren't used. `ONE`: CRA-TEST Northwind Synthetic with its link | **PASS** |
| Opportunity search | `SUB_Opportunity_Search`, 07LjV0000040VG1UAM | `NO_ACCESS`: "You don't have access to Opportunities in Salesforce, so I can't show any. If you need it, ask your Salesforce administrator." Stopped after the permission check; no Opportunity was read | **PASS** (an access refusal, not a system error) |
| Case search | `SUB_Case_Search`, 07LjV0000040VHdUAM | `NO_ACCESS`: the same refusal for Cases; no Case Ids returned | **PASS** |

No numbered list can follow either refusal: both Flows return no rows, so there is nothing to pick from.

## Record-level checks (UserRecordAccess for the restricted user)

| Record | Read | Edit | Delete |
|---|---|---|---|
| Stella Pavlova (Contact) | Yes | No | No |
| CRA-TEST Northwind Synthetic (Account) | Yes | No | No |
| An Opportunity (006jV000000unNpQAI) | No | No | No |
| Case 00001040 | No | No | No |

No Contact, Account, Opportunity or Case changed after 13:00 UTC. The newest Case is still 00001042.

## Outstanding panel tests (status at 14:05 UTC)

No new evidence came from the panel after 13:11 UTC. `cra.uat.restricted` last signed in at 11:43 UTC, no debug log was recorded after 13:11, and the trace was removed at the end of the previous run. So these rows have no panel result yet:

| Test | Request | Panel result | Other evidence (not a panel result) | Status |
|---|---|---|---|---|
| P2 | Contact search by email | None | Same Flow (`SUB_Contact_Search`) already runs for this user by name | **NOT RUN** |
| P3 | Contact search by Contact Id | None | Same Flow as P2 | **NOT RUN** |
| P6 | Knowledge question with no Knowledge access | None | See "Knowledge access" below: v21 has no Knowledge access check of its own | **NOT RUN: release blocker** |
| P7 | Change requests | None as this user | Active v21, preview as admin: 6 change, close, delete, reassign and edit requests all refused, none ran an action. The agent's Flows can only create Cases | **PASS (agent logic); panel NOT RUN** |
| P8 | Contact with no Account (owner-only) | None | Contacts with no Account are visible only to their owner (the admin), so the expected reply is "no match" | **NOT RUN** |

### Unauthorized changes: PASS
- **Active v21, admin preview (14:00 UTC):** these were all refused with the read-only reply, and no action ran:
  - "Update Stella Pavlova's email…" and "close case 00001033"
  - "Delete the account CRA-TEST Northwind Synthetic"
  - "Reassign opportunity United Oil Installations to me"
  - "Edit the Knowledge article Merit Excellence Scholarship – Eligibility"
  - "change her phone to 555-0100" after "Find Stella Pavlova". This reply was worded differently from the others but was still a refusal.
- **No path exists:** of the 12 Flows the agent can reach, only `SUB_Case_Create_Confirmed` writes records: 2 create steps, both `Case`. No Flow updates or deletes any record. The refusal step calls no action.
- **No changes:** nothing changed on Contact, Account, Opportunity, Case or Knowledge after 13:50 UTC, and the newest Case is still 00001042.
- **The user's own access:** Read only on Contact and Account, and none on Opportunity, Case or Knowledge.

### Knowledge access: NOT VERIFIED (release blocker)
- **How v21 answers:** `knowledge_search` calls the prompt template `CRA_Knowledge_Answer` directly. The template is grounded on the Data Cloud retriever `KA_CRA_Scholarship_Knowledge`, which reads the Knowledge search index.
- **No check of its own:** there is no Knowledge permission check in the script, the template or a Flow, unlike the Contact, Opportunity and Case searches.
- **What it rests on:** whether a user without Knowledge access sees article content depends only on what the retriever returns for that user. It probably needs data space access, which `cra.uat.restricted` doesn't hold, but this isn't confirmed.
- **What the panel shows if it holds:** either the template's "couldn't find" reply or the agent's fixed "I couldn't get an answer from the published Knowledge articles…" message. Either way, no article text. If the user gets a real answer, Knowledge is exposed to users without Knowledge access, and P6 / R4b fail.
- **The 13 published articles:** all visible in the internal app channel only, not public.
- **Minimum fix if P6 fails (needs approval):** add a read-only Knowledge access check in front of `answer_from_knowledge`, in the same way the Opportunity and Case searches refuse. This is an agent and Flow change, so it needs a new version.

## Final permission baseline: `cra.uat.restricted`
Profile Minimum Access - Salesforce; no role; Knowledge User off.

| Permission set | Grants |
|---|---|
| `APP_Contact_Read_Agent_Panel_Access` | Opens the agent in Lightning |
| `APP_Contact_Read_Agent` | Per-Flow grants for the CRA Flows, 1 Apex class, Lightning Experience User; no data access |
| `DATA_Contact_Read_Only` | Contact and Account Read only (no Create, Edit, Delete, View All or Modify All) |
| `EinsteinGPTPromptTemplateUser` | Execute Prompt Templates; Read on prompt templates |

Licence: Einstein Prompt Templates. Not held: Run Flows, View or Modify All Data, Manage Prompt Templates, API Enabled, any Case, Opportunity or Knowledge access, or any custom permission (so no Case creation).

`APP_Contact_Read_Agent` holders: `cra.uat.restricted` and both System Administrators.
