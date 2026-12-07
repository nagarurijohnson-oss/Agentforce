# 2026-12-07 — Flow access fix for restricted agent users

## Problem
`cra.uat.restricted` (Prompt Template User already assigned) got "I couldn't run the Contact search / look up the Account / run the Opportunity search just now" in the Lightning panel on v21.

## Evidence
- The user has no Run Flows permission. Their Flow access came only from `APP_Contact_Read_Agent`, which grants each CRA Flow by name.
- All CRA read Flows had "restrict access to enabled profiles or permission sets" off, so the per-Flow grants did not apply.
- A 30-minute trace on the user covered their panel search at about 12:41 UTC: no transaction was logged, so no Flow started. The admin's identical search logs `/support/functions` -> `FLOW_START_INTERVIEW SUB_Contact_Search`.
- Check-only probe (validation 0AfjV0000074EbRSAU, throwaway test class, not deployed) with the restriction on: an agent user with `APP_Contact_Read_Agent` ran all 7 Flows and found the Contact; Opportunity came back NO_ACCESS; users without the grant were refused; a System Administrator WITHOUT the grant was refused by all 7 (`NoAccessException`); with the grant, it ran them.
- Callers checked: subflow calls come only from other CRA Flows; the only Apex that starts a Flow is `CRA_CaseCreateFlowSecurityTest` (Case Flows, unchanged); the agent versions are the only other callers. No profile grants these Flows.

## Change (approved by Nagaruri Johnson)
1. `APP_Contact_Read_Agent` assigned to both System Administrators (johnsteve…, epic…) before the Flow change.
2. `isAdditionalPermissionRequiredToRun=true` on 7 Flows: SUB_Contact_Search, SUB_Contact_Read_Access_Check, SUB_Account_Lookup, SUB_Opportunity_Search, SUB_Case_Search, SUB_Case_Read_Access_Check, SUB_List_Pick.
3. Unchanged: SUB_Opportunity_Read_Access_Check (called only as a subflow), the 3 Case-create Flows, Run Flows (not granted), sharing, CRUD/FLS, Apex, agent versions.

| Flow | Before (rollback) | Now Active |
|---|---|---|
| SUB_Contact_Search | v3 | v5 |
| SUB_Contact_Read_Access_Check | v1 | v2 |
| SUB_Account_Lookup | v1 | v2 |
| SUB_Opportunity_Search | v2 | v3 |
| SUB_Case_Search | v2 | v3 |
| SUB_Case_Read_Access_Check | v1 | v2 |
| SUB_List_Pick | v2 | v3 |

Validation 0AfjV0000074ErZSAU (7/7, RunLocalTests 121/121) -> deploy 0AfjV0000074F4TSAU.

### Carriage-return correction (SUB_Contact_Search)
The retrieved file stored two constants (`con_CarriageReturn`, `con_CarriageReturnLineFeed`) as raw CR characters. XML parsing turns a raw CR into LF, so v4 lost them. Corrected by writing them as `&#13;` and redeploying (validation 0AfjV0000074FHNSA2, 121/121; deploy 0AfjV0000074FUHSA2) -> v5. Retrieved v5 differs from v3 by exactly the one added line; the constants are `\r` and `\r\n` again. Always keep `&#13;` in this file.

## Verification
- Each retrieved Flow differs from its previous version by the one added line only.
- Admin on active v21 (published preview, real Flows): Contact "Find Stella Pavlova", Account "Northwind", Opportunity "United" (lists matching Accounts), Case search for Stella and "number 2" all return records with Lightning links.
- New trace 7tfjV000001OCCLQA4 on `cra.uat.restricted`, 13:06-13:36 UTC, for the panel re-test.

## Still to verify
- The restricted user's panel re-test (Contact, Account, Opportunity refusal, Case refusal).
- Every future agent user needs `APP_Contact_Read_Agent`; admins included.
