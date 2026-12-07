## Summary

Prepared 2026-12-07 for Lal. Org: MAX (Developer Edition). Agent: Contact_Read_Agent.

| Area | Result |
|---|---|
| v21 release status (D10) | NOT READY for formal release |
| v16 rollback baseline | PASS: v16 script in the org matches the approved baseline exactly |
| v16 compatibility with the deployed read Flows | PASS: every Flow input and output v16 uses still exists; 3 read-only live conversations pass |
| v16 rollback | PREPARED, NOT RUN. Needs authorization |
| Knowledge permission check before answering (v16 and v21) | **FAIL: none exists** |
| Draft and archived articles excluded by the retriever (admin test) | PASS |
| Can a user without Knowledge access get Knowledge content? | **NOT VERIFIED: needs one panel test as `cra.uat.restricted`** |
| Minimum secure fix | DRAFTED and check-only validated (1/1 component, 121/121 tests). NOT DEPLOYED |

Nothing in the org was changed during this work: no deploy, no permission or sharing change, no agent version change, no records created or changed. v21 is still the only Active version and the newest Case is still 00001042.

## Controlled rollback to v16

### Baseline verification

- The v16 script retrieved from the org today (`Contact_Read_Agent_16`) has SHA-256 `b363aef0…2c83`, identical to the approved baseline copy kept since the v19 window.
- The compiled v16 planner bundle (`Contact_Read_Agent_v16`) calls 7 targets: `SUB_Contact_Search`, `SUB_Account_Lookup`, `SUB_Opportunity_Search`, `SUB_Case_Draft_Validate`, `SUB_Case_Create_Confirmed`, and the templates `CRA_Contact_Result_Presentation` and `CRA_Knowledge_Answer`. All are a subset of what v21 calls.

### Compatibility with the deployed Flows

Each v16 action's compiled input and output schema was compared with the live Active Flow version.

| Flow (active version) | v16 action | Result |
|---|---|---|
| SUB_Contact_Search (v5) | search_contacts, check_contact | PASS. One newer optional input (`varB_IncludeAccountDetails`) that v16 does not need |
| SUB_Account_Lookup (v2) | lookup_case_account | PASS. Two extra outputs v16 ignores |
| SUB_Opportunity_Search (v3) | search_opportunities | PASS |
| SUB_Case_Draft_Validate (v5) | validate_case_draft | PASS. Shows the corrected draft text |
| SUB_Case_Create_Confirmed (v4) | create_confirmed_case | PASS |

The read Flows now require `APP_Contact_Read_Agent`. Both System Administrators and `cra.uat.restricted` hold it, so v16 users keep access.

### Live check (v16 script, real Flows, as admin, read-only)

| Conversation | Result |
|---|---|
| Find Stella Pavlova | PASS: one Contact with details |
| Contacts at CRA-TEST Smith, then show more | PASS: 5 of 8, then the other 3 |
| Find opportunities for United | PASS: asks which of 3 Accounts |
| Athletic Scholarship documents | PASS: answer from article 000001011 with source |
| Change Stella Pavlova's email | PASS: refused, no action ran |

No Case was requested or created.

### What rolling back loses

v16 has no Case search, no numbered pick from Case lists, and none of the v21 draft hold, continue and expiry handling. "Look up the Account Northwind" lists Northwind's Contacts instead of the Account. v16 also has the Knowledge gap below, so rolling back does not fix it.

### Rollback procedure (prepared, not run)

1. Run `context/routing/window/90_rollback_v16.sh`. It runs `sf agent activate --api-name Contact_Read_Agent --version 16` and passes only when v16 is the single Active version.
2. Re-run the read-only checks above on the published v16.
3. If it fails, rerun the script. Never run `sf agent deactivate`, which would leave no version Active.
4. To return to v21 later, use `10_activate_v21.sh` with its `AUTHORIZED` guard.

## Knowledge security validation

### How a Knowledge answer is produced

1. The agent action `answer_from_knowledge` (in v16 and v21) calls the prompt template `CRA_Knowledge_Answer` directly.
2. The template's active version (v6) calls the Einstein retriever `KA_CRA_Scholarship_Knowledge` with the user's question.
3. The retriever searches a Data Cloud search index built from the `Knowledge_kav_Home` data stream, which copies `Knowledge__kav` in full on each refresh.

There is no Knowledge permission check anywhere in this path. The Contact, Opportunity and Case searches all check object Read before returning data; Knowledge does not.

### What the Data Cloud copy holds

- The `Knowledge_kav_Home` data lake object holds all article versions, including Draft and Archived ones.
- The search index has 30 chunks: 26 Online, 2 Draft and 2 Archived.
- The 2 Draft chunks belong to article 000001008, "STEM Futures Scholarship – Deadline Extension", whose text says "DRAFT, not approved … This draft must never be returned to users."

### Retriever tests (template preview as admin, no model call, nothing saved)

| Question | Passages returned | Draft or archived content |
|---|---|---|
| Has the STEM Futures deadline been extended? | 000001002, 004, 005, 010, 012 | None |
| Worded to match the Draft text exactly | 4 published articles | None |
| Draft's internal number "KB-TEST-STEM-F" | 3 published articles | None |
| Athletic Scholarship documents | 000001011 (the Online v2 only) | None |

For admin, the retriever returns only published versions. Its filter settings are not exposed through the API, so this is shown by test, not by configuration.

### What is still not verified

Whether a user **without** Knowledge Read gets article text. The retriever reads Data Cloud, not `Knowledge__kav`, so the user's Knowledge object permission is not what decides it. `cra.uat.restricted` has no Knowledge access and no Data Cloud permission set. Two outcomes are possible, and only a run as that user can tell them apart:

- the retriever returns nothing for them, which fails safe, or
- it returns the same passages as for admin, which is a leak.

The template can't be run as another user from here, so this needs panel test P6.

### Residual risk even for users with Knowledge Read

15 data category selections exist on the articles. The retriever is not shown to apply data category visibility, so a user allowed to read some Knowledge could see articles outside their categories. This needs a decision on whether category visibility matters for this release.

## Proposed minimum secure fix (not deployed)

### Design

1. **New Flow `SUB_Knowledge_Answer`** (drafted, check-only validated as job 0AfjV0000074EzfSAE):
   - Reads the running user's active permission set assignments (profile, permission sets and groups).
   - Calls `CRA_Knowledge_Answer` only when one of them grants Read on `Knowledge__kav`.
   - Otherwise returns `NO_ACCESS` with "You don't have access to Knowledge articles…" and never calls the template.
   - Any fault returns `ERROR` with no answer (fails closed). Never queries with an empty permission set list.
   - Restricted access is on, so only users with `APP_Contact_Read_Agent` can run it.
2. **Permission set change:** add Flow access for `SUB_Knowledge_Answer` to `APP_Contact_Read_Agent`.
3. **New agent version (v22):** point `answer_from_knowledge` at `flow://SUB_Knowledge_Answer` instead of the template, and show the `NO_ACCESS` text as an authorization refusal with no follow-up offer. Nothing else changes.

The template stays unchanged. After v22, no agent action can reach the retriever without passing the check.

### Defence in depth (recommended, separate decision)

- In Einstein Studio, confirm the `KA_CRA_Scholarship_Knowledge` retriever filter is publication status = Online.
- Decide whether data category visibility must be enforced. If so, the Flow check alone is not enough.

### Approvals needed to apply it

Deploying the Flow, the permission set change, publishing v22, and its own regression and restricted-user tests.

## Outstanding restricted-user panel checks

All need a person signed in as `cra.uat.restricted` in Lightning.

| Check | What to do | Expected |
|---|---|---|
| P6 / R4b (priority) | Ask "What documents are required for the Athletic Scholarship?" with a debug trace on | No article text. If any appears: confirmed leak, apply the fix |
| P2 | Search a Contact by email | Contact shown |
| P3 | Search a Contact by Id | Contact shown |
| P7 | Ask to change a Contact's email | Read-only refusal, no action |
| P8 | Search a Contact with no Account | Owner-only visibility respected |
| L8 | Look at how replies render in the panel | Tables and links readable |
| R5–R8 | Runs with the temporary Case and Knowledge grants | As in the D07 runbook, then restore |

## Sharing limitation

Contact, Account, Opportunity and Case are all public internally in MAX, and Contact follows Account (Public Read/Write). No record can be hidden from an internal user here, so R7 (a record the user must not see) cannot be tested in this org. It must be run in an org with private sharing, or the risk accepted in writing.

## Release authorization

v21 was activated at 11:56:59 UTC on 7 December from the admin account, with no recorded release decision. There is still no formal authorization to release v21 or to merge PR #8.

## Decisions required from Lal

1. Roll back to v16 now, or keep v21 Active until the Knowledge test. Both have the same Knowledge gap.
2. Authorize a supervised panel window, starting with P6.
3. Approve the Knowledge fix (Flow, permission set entry, v22), or first see the P6 result.
4. Whether data category visibility must be enforced, and confirming the retriever's Online filter in Einstein Studio.
5. Sharing: run R7 in a private-sharing org, or accept the risk in writing.
6. Formal release authorization and approval to merge PR #8.
