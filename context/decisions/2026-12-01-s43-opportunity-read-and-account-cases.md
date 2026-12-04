# ADR — S43: Opportunity read access and Account-based Cases (Contact_Read_Agent v16)

**Date:** 2026-12-01 · **Status:** Accepted · **Deciders:** Nagaruri Johnson

## Decisions
1. **Baseline:** build on v15 (Inactive, S42 generic Case creation), publish as v16 Inactive. v14 stays Active.
2. **Opportunity access:** new permission set `DATA_Opportunity_Read_Only` (Opportunity Read; FLS Read on Amount and AccountId — Name, StageName, CloseDate, ContactId have no FLS). Not assigned to anyone.
3. **Contact → Opportunity:** only Opportunities linked directly to the Contact (Opportunity.ContactId or an Opportunity Contact Role) are shown as the Contact's. When none: say so, and offer the Account's Opportunities, labelled as the Account's. The offer can be accepted only in the next message.
4. **Testing approved:** live-action preview as the admin with synthetic `CRA-TEST S43…` Cases (kept as evidence); publish v16 Inactive. Restricted-user Apex tests were **not** approved and were not written.

## Architecture (native patterns, no Apex)
| Capability | Pattern |
|---|---|
| Opportunity search | Autolaunched Flow `SUB_Opportunity_Search` (system mode with sharing) + `SUB_Opportunity_Read_Access_Check` for object/FLS; reply built in the Flow and relayed unchanged |
| Account resolution (Opportunities, Cases) | Autolaunched Flow `SUB_Account_Lookup` (with sharing, Account Read via `SUB_Contact_Read_Access_Check`) |
| Account-based Case | Existing `SUB_Case_Draft_Validate` / `SUB_Case_Create_Confirmed` gain an Account-only path; `SUB_Case_Create_Access_Check` v3 returns `varB_CanCreateAccountCase` |
| Contact/Account relationship | Checked in both Case flows when an Account is given with a Contact (`CONTACT_ACCOUNT_MISMATCH`) |

Case remains the only object the agent writes. Do not replace these Flows with Apex.
