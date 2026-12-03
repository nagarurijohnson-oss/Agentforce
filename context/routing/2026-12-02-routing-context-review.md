# Contact_Read_Agent routing and context review (Lal's feedback) — 2026-12-02

**Org:** MAX Developer Edition 00DjV000003BVbRUAW · **Active:** v16 (unchanged) · **Candidate:** v17, published **Inactive**.
**Script:** `force-app/main/default/aiAuthoringBundles/Contact_Read_Agent/Contact_Read_Agent.agent`. sha256 f66cd0b3…ad70 is byte-identical to the published and tested file.
**Baseline:** `Contact_Read_Agent_v16_active.agent`.

## Changes (minimum)
| Id | Change |
|---|---|
| R-1 | contact_search + contact_page + opportunity_search merged into `read_search`. Same Flows, bindings and fail-closed messages; adds Account lookup through the existing SUB_Account_Lookup. The router has a single read route (`go_read_search`). |
| R-2 | Loop guard: the router detects being re-entered in the same turn (`turn_open` + `turn_text`). It re-routes once, never to the subagent that handed the message back, and a second bounce goes to clarify. Guard and clarify have no transitions. |
| R-3 | A term that does not say what it is searches all three objects and shows them grouped: Accounts, Contacts (by name, falling back to Account name), Opportunities. |
| R-4 | Latest-intent routing. `last_list` scopes numbers, "show more" and narrowing. Picking from a grouped reply needs "Contact N" / "Opportunity N" / "Account N"; a bare number gets one targeted question. "Contacts at X" is a Contact search; "the account X" shows the Account. |
| — | Unchanged: knowledge_search, contact_and_knowledge (they only record `last_list` / `active_sub`), case_create and its Flows, permissions, sharing, CRUD/FLS, the Case-only write. |

## Live trace results (real Flows, `--use-live-actions`, run as the admin user)
v16 live baseline defects reproduced: "Find United" and "Find Zzqxv" were treated as Contact searches (B-T1, E-T2); "Opportunity 2" with no list sent the Id "2" to the Flow (B-T3); "find the account Edge Communications" listed Contacts instead of the Account (E-T4).

| Scenario | Candidate result |
|---|---|
| Contact → Opportunity → Contact (A, I2) | Pass. Each turn is routed on its own words; "his/her" resolve to the selected Contact. |
| Ambiguous "Find United", "Find Zzqxv", "show me Dickenson" (B, E, K) | Pass. Grouped Accounts / Contacts / Opportunities; the Account-name fallback ran for Zzqxv and Dickenson. |
| Follow-ups after a grouped reply (J2, L1, L2) | Pass. A bare number gets the targeted question; Contact 1, Opportunity 2/3/5 and Account 1/3 resolve to the right records. |
| Number after an Opportunity list (I2-T7, L2-T5) | Pass (it failed in the first candidate run, I-T7, and was fixed). |
| show more / narrowing (C, J2, M) | Pass. Paging 6–8; "only the engineers" narrows 8 → 4; a second "show more" gets the no-more reply; "show more" after an Opportunity list does not page Contacts. |
| No matches (E) | Pass. Fixed no-match replies; nothing invented. |
| Knowledge vs CRM (D, K, N-T5) | Pass. Policy and website questions go to Knowledge; record searches never do; combined request → contact_and_knowledge. |
| Account follow-ups (G) | Pass. "its opportunities" / "its contacts" / "who works there?" use the Account just shown. |
| Case create (F) | Pass. Draft → Confirm → **Case 00001033** created for Rose Gonzalez (Subject "[ROUTING TEST] Portal access"); the next turn routes back to search. Cancel path (H) creates nothing. |
| Read-only guard / clarify (H) | Pass. Phone update refused; "what can you do" → clarify. |
| Loop guard (N-T4) | Pass. case_create handed "open her latest case" back; the router re-routed once with go_case_create disabled; the turn ended with no loop. |

## Open items
- Markdown (bold, links) is stripped in the **authoring-bundle preview channel**. The model's raw output keeps it, and the unchanged v16 script is stripped the same way, so this is not a script change. Check rendering in the Lightning panel before activation.
- No read-only Case search exists ("open her latest case" cannot list Cases); it needs a new Flow and approval.
- After a grouped reply and then "Opportunity 2", "the third one" picked Opportunity 3 instead of asking which list (L1-T5). This is acceptable but not strictly the rule.
- "is number 2 eligible for merit renewal?" shows the Contact only; a pick plus a policy question in one message is not combined (same as v16).
- Tests ran as the admin user; a restricted-user run is still needed before activation.
- Test Case 00001033 (Subject "[ROUTING TEST] Portal access") can be deleted.
