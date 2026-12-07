## Status (2026-12-07, 13:25 UTC)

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

## Not shown by the logs
P2 (search by email), P3 (search by Id), P6 (Knowledge question), P7 (change request) and P8 (Contact with no Account) left no Flow log, or weren't run. A Knowledge answer doesn't start a CRA read Flow, so the panel reply is the only evidence for P6.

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
