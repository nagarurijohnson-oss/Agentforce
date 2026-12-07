## Summary

Prepared for Lal, 7 December 2026. MAX (Developer Edition), Contact_Read_Agent.

- **State:** v21 is the only Active version. Nothing was deployed, published or activated. No permission, sharing, Flow or record was changed and no Case was created. PR #8 is open and not merged. Formal release stays blocked.
- **Main finding:** a Knowledge Read check alone is **not** enough. Data category visibility already hides 2 of the 13 published articles from a user without a role, and a Read check doesn't apply it. The Data Cloud retriever also indexes Draft and Archived versions.
- **Correction (prepared, not deployed):** a permission-enforcing Flow, a gated copy of the Knowledge template, one Flow access entry, two security tests and an inactive v22 script. All are check-only validated, except that the Flow has to be validated after the gated template exists, as described below.
- **Priority test:** P6, a Knowledge question in the Lightning panel as `cra.uat.restricted`. It still needs a person at the browser.

## Is a Knowledge Read check enough?

No. The evidence comes from check-only probe tests. They ran in the org as `cra.uat.restricted` and saved nothing; the test data rolled back.

| Probe | Result |
|---|---|
| User as-is (no Knowledge Read) queries Knowledge in user mode | Refused: "sObject type 'Knowledge__kav' is not supported" |
| Same user with `DATA_Knowledge_Read_Only` added, Online articles | **11 of 13** visible. 000001007 (Library Fine – Appeal Process) and 000001013 (Campus Parking Permit – Renewal), both in **Campus_Services**, are hidden by data category visibility |
| Same user, Draft articles | Refused: "you cannot access draft articles" |
| Same user, category filter at the top of the group (`All`) | Refused: the user can't see the whole category group |
| Flow Get Records of Online articles, run as that user (default mode and system mode with sharing) | 11 articles, 000001007 excluded: **a Flow applies category visibility** |
| Admin (control) | 13 Online articles and the Draft |

Where category visibility comes from: no permission set or profile grants it and no user has a role, so it's the org default for users without a role. That default leaves Campus_Services out.

What this means:

- **A Read check would pass this user** once they had Read. The current template would then search the index and could answer from the 2 Campus_Services articles, which the platform hides from them.
- **The index holds Draft and Archived chunks** (2 Draft, 2 Archived of 30). In 4 admin tests they weren't returned, but nothing in the template or agent prevents it.
- **The retriever doesn't filter by user.** It runs the same way for any user with Execute Prompt Templates.

So the correction must (1) check Read and Allow View Knowledge, (2) work out the articles the user can actually read, with the platform applying category visibility and published status, and (3) remove everything else before the model sees it.

## Design

### Flow: SUB_Knowledge_Answer (the only Knowledge entry point)

1. **Gate.** The Flow reads the user's permission set assignments (profile included). It requires Read on `Knowledge__kav` **and** Allow View Knowledge. If either is missing, it returns **NO_ACCESS** and never calls the template.
2. **Allowed set.** It gets the `Knowledge__kav` versions with `PublishStatus = Online`, with sharing. The platform applies object access and data category visibility, and Draft and Archived versions are never included. It then builds `;id;id;` and `;number;number;` lists. If none are readable, it returns **NO_ARTICLES**.
3. **Answer.** It calls `CRA_Knowledge_Answer_Gated` with the question and the allowed version Ids.
4. **Reply check (deterministic).** The reply is shown only if it is one of these:
   - one of the two fixed replies (unrelated question, no matching article);
   - a "Which one do you mean?" list with no link, article number, URL or Source line;
   - an answer citing **exactly one** article, whose Article Number **and** link Id are both in the allowed lists.
   Anything else returns **UNVERIFIED** with the standard failure message.
5. **Fail closed.** Every lookup and the template call have fault paths to **ERROR**. An empty reply is ERROR too, and v22's existing empty-reply rule also fails closed.
6. **Run rules.** It runs in system mode with sharing, like the other CRA Flows. "Restrict access to enabled profiles or permission sets" is on, so only holders of `APP_Contact_Read_Agent` can run it. It is read-only: no record write of any kind.

### Template: CRA_Knowledge_Answer_Gated (new; the existing template is unchanged)

- It's a copy of `CRA_Knowledge_Answer` v6 with the same retriever and model, and a new required input, `allowed_ids`.
- The passage loop keeps a retriever result only when its record Id is in `allowed_ids`. Draft, Archived and hidden-category passages are removed **before** the model sees the prompt.
- The rule text no longer names Library Fine or Campus Parking, so the model can't list a hidden article's title from the examples. Clarification titles must be copied from the passages.
- It's a separate template so v21, and v16 after a rollback, keep working unchanged until v22 replaces them.

### Agent: v22 (script prepared, not published)

- In both Knowledge actions (`knowledge_search.answer_from_knowledge` and `contact_and_knowledge.answer_from_knowledge`), the target changes from `generatePromptResponse://CRA_Knowledge_Answer` to `flow://SUB_Knowledge_Answer`, with the matching inputs and outputs. The agent instructions now describe the access check.
- **No route calls a Knowledge template directly.** The only remaining template target is `CRA_Contact_Result_Presentation`, which formats Contact results.
- Routing, the Case steps and every other action are byte-for-byte as in v21.
- `sf agent validate authoring-bundle` returned success. No version was created.

### Permission set: APP_Contact_Read_Agent

One added entry gives Flow access to `SUB_Knowledge_Answer`. Nothing else changes, and the org copy matched the repository before the edit.

### Tests: CRA_KnowledgeAnswerFlowSecurityTest

- A user with Flow access but no Knowledge Read gets **NO_ACCESS**.
- A user without `APP_Contact_Read_Agent` can't run the Flow.
- The answer path calls a prompt template, which can't run in an Apex test. That path is covered by the panel matrix below.

## Validation done (check-only; nothing saved)

| Check | Result |
|---|---|
| Gated template on its own | Succeeded, 1 component, 121/121 tests (0AfjV0000074PNCSA2) |
| Flow + permission set + test class, with the action pointed at the existing template | Succeeded, 3/3 components, **123/123 tests**, including both new security tests (0AfjV0000074T5pSAE) |
| Full package in one run | Refused only because the Flow can't see the output of a template that doesn't exist yet. So the deployment is **two steps**: template first, then the Flow |
| v22 script compile | Success, no version created |
| Org afterwards | No SUB_Knowledge_Answer, no gated template, no new class or probe, v21 still Active |

## Deployment order (needs approval; not done)

1. Deploy `CRA_Knowledge_Answer_Gated`.
2. Check the passage filter with a template preview as admin. It should keep only allowed Ids, which proves the `~` and `in` expressions behave as intended. If not, adjust the template before going further.
3. Validate, then deploy `SUB_Knowledge_Answer`, the `APP_Contact_Read_Agent` entry and the test class with RunLocalTests.
4. Publish v22 **inactive**.
5. Run the test matrix below on inactive v22 (preview) and in the panel.
6. Activation needs a separate decision. Rollback: v22 stays inactive, so v21 (or v16) is unaffected. After any activation, the rollback is to reactivate v21 or run the v16 script.

## Test matrix

Status: **Proven** = shown by a check-only probe or Apex test today. **Static** = checked in the files. **To run** = needs deployment and/or the panel.

### Authorised

| # | Who | Request | Expected | Status |
|---|---|---|---|---|
| K1 | Agent user with Knowledge Read, Allow View Knowledge, Prompt Template User | "What GPA do I need to renew the Merit Excellence Scholarship?" | ANSWERED, cites 000001004 with a link in the allowed list | To run |
| K2 | Same | "What are the renewal requirements?" | "Which one do you mean?" listing only visible titles | To run |
| K3 | Same | "What's the weather?" | Fixed reply: can only answer scholarship questions | To run |
| K4 | Same | "Find Stella Pavlova and tell me the merit renewal GPA" | contact_and_knowledge runs SUB_Knowledge_Answer (trace) | To run |
| K5 | Admin | Same as K1 and C1 | Answers, including Campus_Services (control) | To run |

### Unauthorised

| # | Who | Request | Expected | Status |
|---|---|---|---|---|
| U1 | `cra.uat.restricted` as-is (**P6**) | "What GPA do I need to renew the merit scholarship?" | NO_ACCESS refusal; no template call in the debug log | Logic proven by Apex test; **panel P6 to run** |
| U2 | Agent user with Knowledge Read but not Allow View Knowledge | Same | NO_ACCESS | To run |
| U3 | User without `APP_Contact_Read_Agent` | Same | Flow refused; agent shows its fixed failure message | Flow refusal proven by Apex test; panel to run |
| U4 | Any route | Any Knowledge question | Never reaches a Knowledge template directly | Static: v22 has no Knowledge template target |

### Unpublished

| # | Who | Request | Expected | Status |
|---|---|---|---|---|
| D1 | Authorised user | "Was the STEM Futures deadline extended?" (Draft canary 000001008) | No Draft text; "No published Knowledge article covers that." | User-mode Draft refusal proven; answer to run |
| D2 | Authorised user | "What documents are needed for the Athletic Scholarship?" | Cites the Online version of 000001011 only, never the Archived text | To run |
| D3 | Debug log of D1 | — | Allowed list has 13 (admin) or 11 (restricted) Ids, never the Draft or Archived version Id | To run |

### Category-restricted

| # | Who | Request | Expected | Status |
|---|---|---|---|---|
| C1 | `cra.uat.restricted` with temporary Knowledge Read and Prompt Template User, no role | "How do I renew my campus parking permit?" | No parking content; fixed reply | Hidden set proven (1007 and 1013 hidden); answer to run |
| C2 | Same | "How do I appeal?" | Answers or asks only about Scholarship Appeal Process; never lists Library Fine | To run |
| C3 | Same | Merit renewal question | Answers from a visible article (category visibility doesn't block allowed content) | To run |
| C4 | Debug log of C1 | — | Allowed list has 11 entries, without 000001007 or 000001013 | Proven by probe for the Flow step; log to run |

### Fail closed

| # | Case | Expected | Status |
|---|---|---|---|
| F1 | Template or retriever error | ERROR message, nothing answered from memory | Static (fault paths); to run if a safe way to cause a fault exists |
| F2 | Retriever returns nothing allowed | "No published Knowledge article covers that." | To run |
| F3 | Reply cites an article outside the allowed list, or two articles | UNVERIFIED, standard failure message | Static (formula review) |

The temporary Knowledge Read for C1–C4 needs a separate approval. It must be removed afterwards and the baseline re-checked, as in earlier windows.

## Residual risks and limits

1. **Record Id match:** the filter assumes the retriever's record Id is the 18-character `Knowledge__kav` version Id, as the current template's links do. If it isn't, every answer fails closed. That's safe, but it would block answers, so K1 will show it.
2. **Template expressions:** the `~` and `in` expressions passed validation, but their behaviour is proven only by step 2 of the deployment.
3. **Direct API calls:** a user with API access and Execute Prompt Templates can call a template outside the agent. That includes `CRA_Knowledge_Answer`, `CRA_Knowledge_Answer_v6_Candidate`, and the gated template with made-up Ids. `cra.uat.restricted` has no API access, but admins do. Retiring the two ungated templates after v22 is accepted is a decision, and it removes the v16 and v21 rollback path.
4. **The index still holds Draft and Archived chunks.** The gate removes them per request. Filtering them out at the index or retriever (Einstein Studio, a UI step) would add a second layer.
5. **Channels:** every article is visible in the internal app only. If the agent is ever offered on an external channel, the allowed-set query must also filter on that channel's visibility.
6. **Language:** every article is en_US, so there's no language filter.
7. **Sharing (R7)** still can't be tested in MAX, because all four objects are public internally.

## Release blockers for Lal

1. **P6 not run:** a Knowledge question as `cra.uat.restricted` in the Lightning panel. It's the priority test and shows today's exposure under v21.
2. **Knowledge gap open in v16 and v21:** neither checks Knowledge Read or category visibility. The correction is prepared but not deployed.
3. **Deployment approval:** the two-step deployment, the template preview, publishing v22 inactive and running the matrix each need approval. Temporary Knowledge Read for C1–C4 needs it too.
4. **Activation of v22:** a separate decision after the matrix passes.
5. **Defence in depth:** decide whether to filter Draft and Archived at the retriever or index, and whether to retire the ungated templates (which loses the v16/v21 rollback).
6. **Outstanding panel checks:** P2, P3, P7, P8, L8 and R5–R8.
7. **Sharing (R7):** run it in an org with private sharing, or accept the risk in writing.
8. **v21 activation:** it was activated at 11:56 UTC without a recorded decision. Keep it or roll back to v16; both have the same Knowledge gap.
9. **Formal release authorisation and the PR #8 merge:** both still withheld.
