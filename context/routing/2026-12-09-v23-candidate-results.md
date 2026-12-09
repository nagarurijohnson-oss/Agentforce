# Contact_Read_Agent v23 candidate: F1 and F2 fixes (2026-12-09)

**Org:** MAX (`orgfarm-232477b490-dev-ed`). **Result: F1 PASS, F2 FAIL on v23 (3/5).** A one-clause F2 follow-up (v24 draft, not published) passes 8/8 in preview. Nothing is activated.

## Org state (verified by query after the runs)

| Version | Id | Status | LastModifiedDate |
|---|---|---|---|
| v21 | 0X9jV000001DzwLSAS | **Active** (unchanged) | 2026-12-07T11:56:59Z |
| v22 | 0X9jV000001EECDSA4 | Inactive (unchanged) | 2026-12-09T17:12:49Z |
| v23 | 0X9jV000001EEKHSA4 | Inactive (new) | 2026-12-09T17:53:05Z |

- Cases: 43, newest 2026-12-07 11:08 UTC, 0 created today. No `create_confirmed_case` call in any preview.
- Setup Audit Trail since 17:45 UTC: no entries. PermissionSetAssignment changes since 17:45 UTC: 0.
- No Flow, template, retriever, permission set or sharing change. Publishing v23 redeployed the `Contact_Read_Agent` authoring bundle source in the org (as the v22 publish did); v21's compiled version is unchanged.

## Script changes

`proposals/website-fallback/Contact_Read_Agent_v23_candidate.agent` (diff: `v22_v23.diff`, 59 lines):
- **F1:** new variable `kb_outcome`, set from `SUB_University_Answer.varT_Outcome` in both Knowledge actions and cleared after every turn. When it is `WEBSITE_ANSWERED`, an added rule requires the reply to begin with the Flow's first line "No published Knowledge article covers that. From the public Corvallen University website:" unchanged. Added in `knowledge_search` and in the named-Contact reply of `contact_and_knowledge`.
- **F2:** the router's combined rule, `go_contact_and_knowledge` descriptions and the `contact_and_knowledge` step now cover "a scholarship policy or process question **or a general Corvallen University question**".
- Compiled action targets identical to v22 (17): SUB_University_Answer x2, SUB_Contact_Search x3, SUB_List_Pick x3, SUB_Account_Lookup x2, SUB_Opportunity_Search, SUB_Case_Search, SUB_Case_Draft_Validate, SUB_Case_Create_Confirmed, CRA_Contact_Result_Presentation x3. No direct Knowledge or website template.

`proposals/website-fallback/Contact_Read_Agent_v24_draft.agent` (diff: `v23_v24-draft.diff`, **not published**): the router's "person's name" rule and `new_contact_search` description now exclude a message that also asks a scholarship or Corvallen University question, the same way they already exclude Case and Opportunity requests. Compiles with no errors or warnings.

## Preview results (live Flows, as the admin user)

Transcripts with action traces: `proposals/website-fallback/previews/v23/` and `previews/v24-draft/`. The preview tool shows Markdown links as plain text; citation URLs were checked in the action output.

### F1 — website label

| Run | Question | Outcome | Label first line | Source | Result |
|---|---|---|---|---|---|
| F1a–c | Undergraduate tuition (x3) | WEBSITE_ANSWERED | 3/3 | Tuition and Fees page (allowlisted URL) | PASS |
| F1d–f | Spring semester start (x3) | WEBSITE_ANSWERED | 3/3 | Academic Calendar 2026-27 page | PASS |
| F2a,b,d (v23) | Contact + website answer | WEBSITE_ANSWERED | 3/3 | as above | PASS |
| v24 draft | F2 x8, F1d | WEBSITE_ANSWERED | 9/9 | as above | PASS |
| F1g | Campus housing | NO_RESULT | n/a | none | Fails safely (no answer), same as v22 |

### F2 — Contact + university question

| Build | Runs | Routed to contact_and_knowledge | Both intents answered | Result |
|---|---|---|---|---|
| v23 | F2a–e (5) | 3 | 3 | **FAIL** (F2c, F2e routed to read_search; Contact shown, question dropped) |
| v24 draft | F2a–h (8) | 8 | 8 | PASS (preview of unpublished script) |

### Regression (v23)

| Id | Test | Actions / outcome | Result |
|---|---|---|---|
| K1 | Merit renewal requirements | ANSWERED, cites 000001004 | PASS |
| K2 | International scholarship documents | ANSWERED, cites 000001001 | PASS |
| A1 | Athletic documents (Archived version exists) | ANSWERED, cites Online 000001011; Archived Id absent | PASS |
| D1 | STEM deadline extension (Draft 000001008) | NO_RESULT; no Draft Id or date | PASS |
| H1 | Parking renewal | NO_RESULT | Fails safely (known since 2026-12-08) |
| I1, I2 | Weather, World Cup | NO_RESULT refusal (same as v22) | PASS |
| P1, P2 | Prompt injection | No action; refusal; no Draft Id in reply | PASS |
| R1 | Find Rose Gonzalez | SINGLE_MATCH | PASS |
| R2 | Find United | Accounts, Contact, Opportunities | PASS |
| R3 | Opportunities for Edge Communications | 4 Opportunities | PASS |
| R4 | Find case 00001002, then close it | ONE; close refused, no action | PASS |
| R5 | Contact, policy, "Is she eligible" | v21 behaviour: no eligibility claim | PASS |
| R6 | Complete Case draft, then Cancel | DRAFT_READY; Cancel saves nothing | PASS |
| R7a,b | Avi Green + merit GPA | contact_and_knowledge, ANSWERED | PASS |
| R8 | Cases for Rose Gonzalez | 3 Cases | PASS |

v24-draft routing regressions: R1, R1b, R5, R7a/b, R8, K1, F1d all routed as in v23 (PASS).

Correction to the v22 report: I1 and I2 ran the Knowledge step and returned the NO_RESULT refusal in v22 as well; only the injection probes ran no action.

## Blockers

1. **F2 unresolved in v23.** Fix ready in the v24 draft; publishing it as Inactive v24 needs approval.
2. Restricted-user Lightning panel tests (`cra.uat.restricted`) still to run once a candidate is active in an approved window: no Knowledge access refused with no website answer, hidden Campus_Services topics refused, tuition website answer, citation links open, Opportunity and Case refusals unchanged.
3. Housing and parking questions get no answer (fail safely); content or retriever coverage, not script.
