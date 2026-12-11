# Contact_Read_Agent — design decisions (binding across sessions)

- 2026-12-02 (Nagaruri Johnson): Lal's routing/context review is built as a candidate version only (v17, Inactive). v16 stays Active. Do not activate without approval.
- 2026-12-02 (Nagaruri Johnson): contact_search, contact_page and opportunity_search are merged into one `read_search` subagent. It uses the same Flows (SUB_Contact_Search, SUB_Opportunity_Search) and the presentation template unchanged, and adds the existing SUB_Account_Lookup for Accounts. Do not split them back into separate subagents.
- 2026-12-02 (Nagaruri Johnson): a search term that does not say what it is ("Find United") searches Accounts, Contacts and Opportunities and shows the results grouped. Never assume Contact. The Contacts part searches by name and falls back to Account name when no Contact has that name, so there is only one numbered Contact list.
- 2026-12-02: loop guard (R-2). A subagent that cannot handle a message hands it back to the router once. The router never sends it back to the same subagent, and a second hand-back in the same turn goes to clarify. read_only_guard and clarify no longer transition anywhere.
- 2026-12-02: context (R-4). Routing follows the latest message. `last_list` (contact / opp / account / mixed) decides what a number, "show more" or a narrowing refers to. Opening one Opportunity by number keeps the list. Account follow-ups ("its contacts") are allowed only while an Account list is the last thing shown.
- Native patterns: every action is an existing Flow or prompt template. No Apex is called by this agent (S37). Case creation (SUB_Case_Draft_Validate + SUB_Case_Create_Confirmed, CRA_Case_Create permission) is unchanged and is the only write.
- ~~Known gap: no read-only Case search Flow exists~~ Closed 2026-12-02 by CRA-CS1 (below).
- 2026-12-02 (Nagaruri Johnson, approved plan): v17 is finalized as candidate v18 (Inactive). v16 stays Active. Do not activate without approval.
- 2026-12-02 CRA-CS1: existing Cases are searched read-only inside `read_search` through the native Flow `SUB_Case_Search` (Case Number, Case Id, Subject words, Contact name/Id/selected Contact, Account name/Id/Account just shown). It runs in system mode with sharing and gets object and field Read from `SUB_Case_Read_Access_Check` (fails closed). A request to close, change, escalate, reassign or delete a Case goes to read_only_guard. Case creation stays only in case_create. Do not replace these Flows with Apex.
- 2026-12-02 CRA-PK1: the model never turns a number into a record Id or decides which list it refers to. The router stores only the number; the Flow `SUB_List_Pick` reads the user's message for the list it names (contact/person, opportunity/deal, account/company, case), else uses `last_list`, and returns the Id. A bare number after a grouped reply, or a message naming several lists, gets a fixed question. Reason: in live tests the model dropped the list name ("Opportunity 1" opened Contact 1) and inferred it from history ("the third one" after "Opportunity 2"). Do not move this choice back into the prompt.
- 2026-12-02 CRA-CK1: a message that picks a Contact already shown (number, or "she"/"this contact") and asks a policy question goes to contact_and_knowledge via `pick_and_ask`. The reply shows the Contact, states that eligibility cannot be checked from Salesforce, and gives the Knowledge answer. Never claim a Contact is or is not eligible.
- 2026-12-02 (Nagaruri Johnson): restricted-user tests are a manual Login As script (no test sign-in app is created). Case sharing stays Public Read/Write. DATA_Case_Read_Only is not auto-assigned; it was assigned to cra.uat.restricted only for the admin-side access check and then removed.
- Case create in case_create still lets the model pick the Contact Id for "number 2" from the last result (in_case_pick). Moving it to SUB_List_Pick is a possible follow-up, not done in v18.
- 2026-12-03 (Nagaruri Johnson, approved plan) CRA-CP1: Case creation picks a Contact or Account by number through `SUB_List_Pick`, from `in_case_pick` (the number) and `in_case_pick_text` (the user's own pointing words only, never the Case details). The model never chooses the Id. Closes the v18 follow-up above. Published as v19 (Inactive); v16 stays Active.
- 2026-12-03 CRA-KB2: a policy question that names no person, number or pronoun goes to knowledge_search, even right after a Contact pick plus policy question. Never reuse a number or Contact from an earlier message for it (live defect: "What is the GPA requirement…?" re-showed Contact 7).

## 2026-12-03 — v19 validation window approved with conditions (Nagaruri Johnson)
- Lightning panel is the only release channel for v19; multi-channel is out of scope.
- Temporary DATA_Case_Read_Only, DATA_Case_Create, DATA_Knowledge_Read_Only and Knowledge User for cra.uat.restricted, window only; restore to the captured baseline afterwards (context/routing/window/30_restore.sh).
- Supervised 60-minute window (L1–L8, F1–F12, R1–R8). Do not activate v19 before an explicit start; always end with `sf agent activate --version 16` and verify.
- PR #8 is updated for v19 but not merged. Test Cases are never deleted without approval.

## 2026-12-03 — L6 fix (v20)
- A selectable list (Contact, Opportunity, Account, Case) is stored for number picks ONLY when its reply is the one shown that turn. Never store a list a search returned but the reply did not show.
- The Read subagent runs at most one search per turn: once a reply is ready (`reply_kind != ""`), no search, pick or hand-back action is offered.
- "Cases for <person>" is a Case search and "<person>'s deals" an Opportunity search, never a Contact search.
- L7: asking which scholarship when the renewal question names none is correct (two renewal articles with different rules); do not change it.

## 2026-12-03 — v20 release validation scoring
- L7 is scored PASS when the agent shows the Contact, says eligibility can't be checked from Salesforce, and asks which scholarship is meant. The request is ambiguous (two renewal articles). Decided by Nagaruri Johnson.
- v16 stays Active and v20 Inactive until a separate start authorization; the approved rollback, security and restricted-user procedures are unchanged.

## 2026-12-04 — H1 fix (v21), approved by Nagaruri Johnson
- A shown Case draft is put on hold, never dropped, when the user asks something else; it keeps its details and Contact/Account but has no token, so it cannot be confirmed until the user explicitly asks to continue and it is re-checked and shown again.
- A draft is cleared only by explicit Cancel, a create step, expiry (fifth message on hold) or a new Case request.
- A bare yes/ok is never a Case confirmation; only "Confirm" or words that clearly say to create the Case.
- Knowledge questions are stored by the router before hand-over so the answer always comes from the articles.

## 2026-12-07 — Draft text in SUB_Case_Draft_Validate, approved by Nagaruri Johnson
- Both draft templates end "Reply Confirm to create this Case, or Cancel to stop. Nothing is saved until you reply Confirm." Never say "Any other reply cancels it" (false since v21's draft hold).
- The Flow is shared by v16 and v21, so its text must be true for both; v21 explains the hold itself in its own replies.
- Only the two template lines changed (Flow v5); v4 is the rollback.

## 2026-12-07 — Agent users need Prompt Template User
- Contact results and Knowledge answers are shown through prompt templates, so every Contact_Read_Agent user needs Prompt Template User (`EinsteinGPTPromptTemplateUser`) with the Einstein Prompt Templates licence. It grants Execute Prompt Templates only.
- Never fix this with Prompt Template Manager, System Administrator or extra object permissions.
- Keep Lightning Experience User in `APP_Contact_Read_Agent` (added in the org on 2026-12-07, now in source).
- Details: context/routing/2026-12-07-agent-user-permissions.md.

## 2026-12-07 — CRA Flows require their per-Flow grant, approved by Nagaruri Johnson
- The 7 CRA read Flows the agent calls have "restrict access to enabled profiles or permission sets" on; only `APP_Contact_Read_Agent` holders can run them. Never fix agent Flow access with Run Flows.
- Every agent user, System Administrators included, needs `APP_Contact_Read_Agent`.
- SUB_Contact_Search stores its carriage-return constants as `&#13;`; never let a raw CR into that file.
- Details: context/routing/2026-12-07-flow-access-fix.md.

## 2026-12-07 — Restricted-user panel confirmed; agent user baseline
- Confirmed in Lightning as `cra.uat.restricted`: Contact and Account found; Opportunity and Case return the NO_ACCESS refusal with no rows. No writes.
- Baseline for every agent user: `APP_Contact_Read_Agent_Panel_Access`, `APP_Contact_Read_Agent`, `DATA_Contact_Read_Only`, `EinsteinGPTPromptTemplateUser` (with the Einstein Prompt Templates licence). Case and Knowledge permission sets only by role.
- Details: context/routing/2026-12-07-restricted-user-panel-results.md.

## 2026-12-07 — Knowledge answers need an access gate (proposed, not deployed)
- Finding: v16 and v21 call CRA_Knowledge_Answer directly; its Einstein retriever reads Knowledge from Data Cloud and the agent checks no Knowledge permission first. Do NOT assume the retriever enforces Knowledge permissions.
- Retriever returns only Online article versions for admin (Draft 000001008 and archived versions are indexed but were never returned in 4 tests).
- Proposed fix: route answer_from_knowledge through flow SUB_Knowledge_Answer (Knowledge__kav Read check, fail closed, restricted access via APP_Contact_Read_Agent) in a new agent version. Draft in context/routing/proposals/knowledge-gate/; check-only validated 0AfjV0000074EzfSAE. Needs approval.
- Rollback to v16 is verified compatible with the deployed read Flows but does not close the Knowledge gap.

## 2026-12-07 — Knowledge security correction design (prepared, not deployed)
- A Knowledge object Read check alone is NOT sufficient: with Read, cra.uat.restricted sees 11 of 13 Online articles (Campus_Services hidden by default category visibility), and the retriever index holds Draft and Archived chunks.
- Knowledge answers must go through SUB_Knowledge_Answer only: Read + Allow View Knowledge gate, Online versions fetched with sharing (platform applies category visibility), CRA_Knowledge_Answer_Gated drops passages outside that set, deterministic reply check, fail closed.
- Keep CRA_Knowledge_Answer unchanged while v16/v21 may be active; v22 must have no direct Knowledge template target.
- Native pattern kept (Flow + Prompt Template + retriever); no Apex beyond the security test class.
- Deploy in two steps (template before Flow). v22 publish and activation each need separate approval. Preparation approved in session 2026-12-07; deployment not approved.

## 2026-12-07 — Website fallback (decided by Nagaruri Johnson)
- A user without Knowledge access (NO_ACCESS) is refused and never gets a website answer.
- v22 is one inactive version: the Knowledge gate plus the website fallback.
- This round is draft and validate only: no org change; retriever not created.
- Source on branch feature/cra-website-fallback, draft PR into feature/cra-routing-context; PR #8 unchanged.

## 2026-12-08 — Hidden-topic fallback (decided by Nagaruri Johnson)
- Block website fallback for hidden topics: when the Knowledge retriever's top result is an article the user cannot read, the gate returns RESTRICTED and no website answer is given. NO_ARTICLES also never falls back.
- Implemented deterministically in CRA_Knowledge_Answer_Gated _3 (no restricted text reaches the model). Accepted costs: the refusal signals a hidden match; false blocks when a hidden article ranks first for a public question (campus address).

## 2026-12-09 — v23 candidate (F1 label, F2 combined routing)
- v23 published Inactive (0X9jV000001EEKHSA4); v21 Active unchanged. Script-only change; Flows, templates, retriever and permissions unchanged.
- F1 fixed by a reply rule keyed on SUB_University_Answer's WEBSITE_ANSWERED outcome (kb_outcome), not by changing the Flow text. Verified 9/9 in preview.
- F2 in v23 still routed 2/5 Contact + university requests to read_search. A routing rule alone is not enough: the "person's name" rule and new_contact_search must also exclude combined requests (v24 draft, 8/8 in preview, not published).
- Details: context/routing/2026-12-09-v23-candidate-results.md.

## 2026-12-09 — v24 candidate (F2 routing correction)
- v24 published Inactive (0X9jV000001EEP7SAO), approved by Nagaruri Johnson; v21 Active unchanged. Change vs v23: one routing sentence + one `new_contact_search` description clause; no action, target or gate change.
- Preview with live Flows: F1 21/21 website-answer sessions labelled, 0/12 Knowledge-answer sessions labelled; F2 22/22 both intents; repeated routing 10/10; regression all PASS; 0 records created or modified.
- Activation still blocked on the restricted-user Lightning panel tests. Details: context/routing/2026-12-09-v24-candidate-results.md.

## 2026-12-09 — v24 supervised Lightning window (prepared, not started)
- Runbook context/routing/2026-12-09-v24-lightning-window-runbook.md; scripts context/routing/window-v24/ (rollback target v21, not v16; `--version` always explicit; never `sf agent deactivate`).
- cra.uat.restricted has no Knowledge__kav Read, so every Knowledge, website and hidden-topic question in Phase A must end in NO_ACCESS with no website answer. Website fallback, citations and Campus_Services blocking can only be tested in Phase B, a temporary DATA_Knowledge_Read_Only + Knowledge User grant that needs its own approval and is removed by 30_restore.sh.
- Verified 2026-12-09 18:41 UTC by query: the user matches the 2026-12-07 baseline; Allow View Knowledge comes from the Minimum Access profile (since 2026-09-29) and does not open Knowledge without Read; Case-create Flows are not granted to APP_Contact_Read_Agent.
- Window start, Phase B and permanent release each need separate approval. Default end state: v21 Active, permissions restored.

## 2026-12-11 — v24 Lightning window aborted before testing
- Nagaruri Johnson aborted the authorized window after v24 activation and before any Phase A result was reported. No test is recorded as PASS or FAIL.
- Rolled back: v21 re-activated with `--version 21`; v24 Inactive; window trace flag deleted. Verified by query.
- Restricted user's permissions were never changed (Phase B not started); verified against the 2026-12-07 baseline. 0 records created or modified, 0 Setup Audit Trail entries.
- v24 stays an Inactive candidate; restricted-user panel tests remain the release blocker. Run `sf agent activate` from the SFDX project root.

- 2026-12-11: v24 window 2 aborted. A tester report alone is not accepted as Phase A evidence: each window must
  confirm a restricted-user debug log for A1 after v24 activation before further tests count. v21 restored Active.

## 2026-12-11 — A1-only diagnostic window prepared
- The chatting user of a Lightning agent conversation is identified from ConversationDefinitionEventLog.User, never from ConversationDefinitionSession.CreatedById (always the Platform Integration User in MAX, verified across 1,452 sessions). Version comes from ConversationDefinitionSession.ConversationDefinitionId (BotVersion).
- Window 2 cause, verified: the restricted tester's conversation started on v21 at 06:40 and its messages (07:15) predate v24 activation (07:21:59); no restricted message was recorded during the window.
- The "run sf agent activate from the project root" fix reported for window 1 was never committed; it is now in common.sh. STATE must be exported to a persistent folder before 00_precheck.sh.
- A1 must pass 98_a1_check.sh (version, user, Contact Search log with DML 0, Cases 43) before any further test counts. Window start needs separate authorization; rollback to v21 with --version 21 is mandatory.

## 2026-12-11 — A1-only diagnostic window: PASS
- A1 passed on v24 with full evidence (v24 conversation, chatting user cra.uat.restricted, SUB – Contact Search log with 0 DML/0 errors, 43 Cases). The private-window + new-conversation + 98_a1_check.sh method is the required procedure for the remaining A2–A15 and B1–B14.
- Rolled back to v21 with --version 21; trace removed; permissions identical to baseline. A2–A15 and B1–B14 are still unrun against v24.

- 2026-12-11 (window 4 plan): Phase A/B evidence is graded by `99_phase_check.sh` per test, from the conversation's version, its only chatting user (event log), the typed prompt, and the restricted user's debug logs after that prompt. A test is PASS only when the tester's reply matches AND the gate shows EVIDENCE OK. Checkpoints after A2 and after B1 before running the rest. Another user's conversation during the window stops the run for review. Phase B starts only after `25_phase_b_gate.sh` passes. A1 (commit b23bda4) is not repeated.
