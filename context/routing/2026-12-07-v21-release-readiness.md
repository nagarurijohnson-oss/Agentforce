Prepared for Lal, 2026-12-07 (14:05 UTC), MAX (Developer Edition). Agent: Contact_Read_Agent.

## Verdict: NOT READY FOR FORMAL RELEASE

- **Agent logic and Flows:** the core behaviour passes:
  - read searches across Contact, Account, Opportunity and Case
  - Case creation only with an explicit Confirm
  - read-only refusals
  - the restricted user's Flow access
- **Three items block a formal release:**
  1. Knowledge access for a user without Knowledge rights isn't verified.
  2. v21 is Active without a recorded go-live authorization.
  3. Sharing can't be tested in this org.
- **Panel checks still to run:** several restricted-user checks have no panel result yet.

## Current state (checked live)

| Item | State |
|---|---|
| Active agent version | **v21** (activated 11:56:59 UTC from the admin account; not by Orchestrate; no recorded authorization). v16–v20 Inactive |
| Rollback | `sf agent activate --api-name Contact_Read_Agent --version 16` (tested in the v19 window) |
| CRA Flows (active versions) | `SUB_Contact_Search` v5, `SUB_Contact_Read_Access_Check` v2, `SUB_Account_Lookup` v2, `SUB_Opportunity_Search` v3, `SUB_Case_Search` v3, `SUB_Case_Read_Access_Check` v2, `SUB_List_Pick` v3 (these 7 now require their per-Flow grant); `SUB_Opportunity_Read_Access_Check` v1, `SUB_Case_Draft_Validate` v5, `SUB_Case_Create_Access_Check` v3, `SUB_Case_Create_Confirmed` v4. Previous versions kept |
| PR #8 | Open, not merged; description updated to this state |
| Test data | Synthetic Cases 00001033–00001042 kept; no Contact, Account, Opportunity, Case or Knowledge change since 13:00 UTC |

## PASS / FAIL by area

| Area | Result | Evidence |
|---|---|---|
| Unified Read/Search routing, follow-ups, ambiguous searches ("Find United") | **PASS** | v21 preview rounds: 23/23 (Dec 4), 7/7 (draft text), 30/31 pre-window, with F2 passing on the 8-Contact search |
| Case draft, Confirm, Cancel, hold, continue, expiry | **PASS** | v21 preview with real Flows; repeated or stale Confirm creates nothing |
| Non-Case records never changed | **PASS** | Only `SUB_Case_Create_Confirmed` writes, 2 Case creates; 6 change/close/delete/reassign/edit requests refused on active v21 with no action run |
| Restricted user: Contact by name | **PASS** | Panel + debug log 07LjV0000040VEPUA2 |
| Restricted user: Account | **PASS** | Panel + log 07LjV0000040OGAUA2 (unreadable fields left out) |
| Restricted user: Opportunity refused | **PASS** | Log 07LjV0000040VG1UAM: `NO_ACCESS`, no rows, no numbered list |
| Restricted user: Case refused | **PASS** | Log 07LjV0000040VHdUAM: `NO_ACCESS`, no rows |
| Admin access after the Flow access fix | **PASS** | Contact, Account, Opportunity and Case searches on active v21 |
| Restricted user: Contact by email (P2) and by Id (P3) | **NOT RUN** | Needs the panel |
| Restricted user: Contact with no Account (P8) | **NOT RUN** | Needs the panel; expected "no match" |
| Restricted user: change request in the panel (P7) | **NOT RUN in panel** | The agent logic passes (above) |
| Restricted user: Knowledge without access (P6 / R4b) | **NOT VERIFIED: blocker** | v21 has no Knowledge access check; protection rests on the retriever alone |
| Restricted user with temporary Case Read, Case Create and Knowledge (R5, R6, R6a, R8) | **NOT RUN** | Need a supervised window with temporary grants and restore |
| Panel rendering (L8) | **NOT RUN** | Needs the browser |
| Sharing (R7) | **NOT TESTABLE in MAX** | See below |
| Formal release authorization | **MISSING: blocker** | See below |

## Release blockers

### 1. Knowledge access is not verified
- **How the answer is built:** `CRA_Knowledge_Answer` is grounded on the Data Cloud retriever `KA_CRA_Scholarship_Knowledge`.
- **No check of its own:** v21 doesn't check the user's Knowledge permission before answering. The Contact, Opportunity and Case searches all refuse first.
- **Expected result:** a user without Knowledge access probably gets no passages and a "couldn't find" or "couldn't get an answer" reply. That hasn't been tested.
- **To close:** run P6 / R4b in the panel as `cra.uat.restricted`.
  - **PASS:** no article text is shown.
  - **FAIL:** a real answer is shown. The fix is a read-only Knowledge access check in front of the answer, which needs a new agent version and approval.

### 2. No formal release authorization
- **Activation:** v21 was activated at 11:56:59 UTC from the admin account. No go-live decision is recorded.
- **Decision needed from Lal:** keep v21 Active as the release, or roll back to v16 until the remaining checks pass.
- **Merging PR #8:** this needs a separate approval.

### 3. Sharing can't be tested in MAX
- **Why:** Contact, Account and Opportunity are Public Read/Write internally, and Case is Public Read/Write/Transfer. Contact follows its Account.
- **What is tested:** object access, field access and the Flows' system-mode-with-sharing run mode.
- **What isn't:** record-level sharing between users is untested.
- **What to do:** run R7 in an org with Private (or the target org's) sharing defaults before a production release, or accept the risk in writing.

### 4. Remaining panel checks
- P2, P3, P7 and P8 as `cra.uat.restricted`, and L8 panel rendering.
- R5, R6, R6a and R8 with temporary grants (`20_grant.sh` / `30_restore.sh`).

## Minimum permissions for every agent user (confirmed)

| Item | Required | Notes |
|---|---|---|
| User licence | Salesforce | Test user: profile Minimum Access - Salesforce, no role |
| `APP_Contact_Read_Agent_Panel_Access` | Yes | Opens the agent in Lightning |
| `APP_Contact_Read_Agent` | Yes, **admins too** | Per-Flow grants for the CRA Flows, 1 Apex class, Lightning Experience User; no data access |
| `DATA_Contact_Read_Only` | Yes | Contact and Account Read only |
| `EinsteinGPTPromptTemplateUser` | Yes (kept in the baseline) | Execute Prompt Templates only; needs the **Einstein Prompt Templates** permission set licence (2 of 5,000 used). It wasn't tested on its own |
| `DATA_Case_Read_Only` | By role | Case search |
| `DATA_Case_Create` | By role | Case creation (custom permission) |
| `DATA_Knowledge_Read_Only` + Knowledge User | By role | Knowledge User needs a Knowledge feature licence |

**Not granted:** Run Flows, View or Modify All Data, Manage Prompt Templates or System Administrator.

**Recommended, needs approval:** one permission set group with the four required sets, so no agent user is set up without one of them.

## Decisions needed from Lal
1. Keep v21 Active, or roll back to v16 until the blockers close.
2. Authorize a supervised panel window for P2, P3, P6–P8, L8 and R5–R8.
3. How to cover sharing (R7): another org, or written risk acceptance.
4. Build the agent-user permission set group, or not.
5. Approve merging PR #8 once 1–3 are settled.
