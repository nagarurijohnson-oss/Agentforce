# Contact_Read_Agent: permissions every agent user needs

Status: **confirmed in the Lightning panel** as `cra.uat.restricted` on 2026-12-07 (13:09–13:11 UTC), after the Flow access fix. Results: context/routing/2026-12-07-restricted-user-panel-results.md.

Note: the panel failure itself was caused by Flow access (context/routing/2026-12-07-flow-access-fix.md). Prompt Template User was already assigned when the panel was confirmed, so it wasn't tested on its own. Keep it: the agent shows results through prompt templates.

## Why
The agent shows every Contact search result and every Knowledge answer through a prompt template
(`CRA_Contact_Result_Presentation`, `CRA_Knowledge_Answer`). A user who cannot run prompt templates gets
past the Flow search, but the reply step returns nothing and the agent shows its fixed
"couldn't display its result" message. Admins never hit this because they hold Prompt Template Manager.

## Required for each agent user

| Permission set | Purpose | Notes |
|---|---|---|
| `APP_Contact_Read_Agent_Panel_Access` | Opens the agent in Lightning | existing |
| `APP_Contact_Read_Agent` | Runs the CRA Flows; includes Lightning Experience User | existing; Lightning Experience User was added in the org on 2026-12-07 and is now in this repository |
| `DATA_Contact_Read_Only` | Contact and Account Read | existing |
| **`EinsteinGPTPromptTemplateUser` (Prompt Template User)** | Runs the agent's prompt templates | **new requirement**; assign the Einstein Prompt Templates permission set licence first |

Optional, by role: `DATA_Case_Read_Only`, `DATA_Case_Create`, `DATA_Knowledge_Read_Only` with Knowledge User.

## What Prompt Template User grants (checked in MAX)
- System permissions: **Execute Prompt Templates only**. No Manage Prompt Templates, View or Modify All Data, or Customize Application.
- Object permissions: Read on `GenAiPromptTemplate` only. No field permissions and no Apex class, Flow or setup access.
- Licence: Einstein Prompt Templates (5,000 seats in MAX).

## Data access through the templates (corrected 2026-12-07, 14:05 UTC)
- **`CRA_Contact_Result_Presentation`** takes only text input (`searchResultJson`) and has no data provider. It can only reword what `SUB_Contact_Search` already returned under the user's own object access, field access and sharing.
- **`CRA_Knowledge_Answer` reads data itself.** Its data provider is the Data Cloud retriever `KA_CRA_Scholarship_Knowledge`, which reads the Knowledge search index. v21 runs no Knowledge permission check before calling it. Whether a user without Knowledge access gets article text therefore depends on the retriever alone. This is not yet verified (test P6 / R4b, a release blocker).
- An earlier version of this note said neither template had a data provider. That was wrong for `CRA_Knowledge_Answer`.

## Licences (checked in MAX, 2026-12-07)
- **User licence:** Salesforce. The test user's profile is Minimum Access - Salesforce.
- **Einstein Prompt Templates permission set licence:** required by `EinsteinGPTPromptTemplateUser`; assign it first. 2 of 5,000 in use.
- **Other permission sets:** the three CRA sets and the optional Case and Knowledge sets need no permission set licence.
- **Knowledge User:** the optional Knowledge access also needs Knowledge User, which uses a Knowledge feature licence.

## Admins
- Admins need `APP_Contact_Read_Agent` too. Since the Flow access fix, the 7 CRA read Flows refuse anyone without it, System Administrators included. Both MAX admins hold it.

## Do not grant instead
Prompt Template Manager (it lets the user edit templates), System Administrator, or extra object permissions.

## Recommended for release
Put the three CRA permission sets and Prompt Template User in one permission set group, so no agent
user is set up without it. Not built yet; needs approval.
