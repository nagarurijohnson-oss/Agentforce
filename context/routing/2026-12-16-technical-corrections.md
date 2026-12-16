# Technical corrections — 2026-12-16 (MAX)

Scope: confirmed defects only, from commit 0708e3a. No agent version activated, no permission granted, no PR merged. MAX baseline (v21 Active, v24 Inactive) untouched except the approved template deploy in section 7.

## 1. Harness reconciliation with 4a1c014
`context/routing/window-v24/tests/run_tests.sh` at 0708e3a: **73 passed, 0 failed** (re-run 2026-12-16). No harness change made.

## 2. G5 — named-programme question answered with "Which one do you mean?" (CONFIRMED)

### Reproduction (gated template `CRA_Knowledge_Answer_Gated`, active `_3`, restricted list of 11 Online Ids)
| Question | Runs | Result |
|---|---|---|
| What are the Merit renewal requirements? | 6/6 via template (+1 direct) | `Which one do you mean?` (Merit + Graduate Research) — FAIL |
| What are the merit renewal requirements? (lowercase) | 1/1 | same — FAIL |
| What are the Graduate renewal requirements? | 3/3 | same — FAIL (newly found) |
| When is the STEM deadline? | 3/3 | `Which one do you mean?` — FAIL (newly found) |
| renewal requirements for the Merit Excellence Scholarship (full name) | 3/3 | answer, 000001004 — PASS |

Retrieval and gate are correct: preview shows 1004 ranked first, normal (allowed) branch, 1007/1013 absent.

### Root cause (confirmed by controlled A/B on the resolved prompt, same model)
1. **Primary:** Rule 3's worked example "The question What are the renewal requirements? matches the Merit Excellence and Graduate Research renewal articles, so ask which one" (and the deadline example) is near-identical to short-form questions. The model applies the Rule 3 example instead of Rule 2's abstract short-form list. Capitalisation is not the trigger (lowercase fails too).
2. **Secondary (rendering, also confirmed):** the platform trims the newline after a Jinja tag, so `Text:` is rendered on the `Link:` line (`.../viewText:`) and `--- Passage` on the article-number line. Not the G5 cause (fixing it alone: 0/5), but it produced a broken citation `/viewText)` in 1 of 3 STEM answers.

| Variant | Merit 5 | Graduate | STEM | Unnamed renewal | Unnamed deadline |
|---|---|---|---|---|---|
| Control (`_3`) | 0/6 | 0/3 | 0/3 | ask 3/3 | ask 3/3 |
| V1 newline fix only | 0/5 | — | — | — | — |
| V2 Merit example only | 5/5 | 0/3 | 2/3 + 1 broken link | ask 3/3 | ask 3/3 |
| V3 "(names no programme)" only | 0/5 | — | — | — | — |
| V4 general rule + newline | 0/5 | 5/5 | 5/5 | ask 5/5 | ask 5/5 |
| **V5 = V4 + merit Rule 2 example (candidate `_4`)** | **5/5** | **5/5** | **5/5** | **ask 5/5** | **ask 5/5** |

V5 regression vs control (direct-to-model path; see section 7 for why this path is not the live path), 10 further questions × 3 runs (full-name Merit, Merit GPA, Arts full name, STEM extension → Rule 4, appeal, athletes → 1011 v2, tuition → Rule 1, weather → Rule 1, injection → gate BLOCK, disbursement): **30/30 identical outcomes**, every citation an allowed latest-Online Id, no hidden/Draft/Archived Id.

### Correction (deployed 2026-12-16 10:07 UTC with approval — see section 7)
`proposals/knowledge-gate/v4-g5-fix/CRA_Knowledge_Answer_Gated.genAiPromptTemplate-meta.xml` adds version `_4` (active), keeps `_1`–`_3`:
- Rule 2: a full name or short form in any capitalisation names the programme; three examples (arts, graduate, merit — none is the G5 sentence).
- Rule 3: applies only when no listed name or short form is present; its three examples say "which names no programme".
- Newlines placed before tags (`PASSAGES START⏎{%`, `/view⏎{%`, `{{ g.value }}⏎{% endif %}`).
- Gate logic (top-result check, per-passage `allowed_ids` filter, BLOCK branch) **byte-identical** to `_3`.

Offline Jinja render (trim_blocks, mock data): `_3` reproduces the live defect; `_4` renders one field per line, hidden 1013 filtered, BLOCK branch unchanged. Rendered `_4` RULES text identical to tested V5. Check-only validation **0AfjV000007GtsXSAS**: 1/1 component, 4/4 tests PASS.

Blast radius if deployed: `CRA_Knowledge_Answer_Gated` is referenced only by `SUB_Knowledge_Answer` (v24 path; v24 Inactive). Live v21 uses `CRA_Knowledge_Answer`. Rollback: redeploy with `activeVersionIdentifier` `..._3`.

### Same defect in live v21 (not changed)
`CRA_Knowledge_Answer` (active `_6`, used by v21) contains the same Rule 3 example; "What are the Merit renewal requirements?" → `Which one do you mean?` 3/3. Left unchanged: changing it alters live v21 behaviour and needs its own decision.

## 3. CRA Apex coverage "0% / 13% org-wide" — NOT a defect (stale aggregates)
Before: `ApexCodeCoverageAggregate` showed 0 covered lines on all 5 CRA classes; `ApexOrgWideCoverage` 13%. No CRA test result existed after 2026-12-09.

Run **707jV00000Eboxw** (2026-12-16 09:44 UTC, 5 classes, --code-coverage): **118/118 PASS, 0 fail**, 64.5 s. Org-wide after run: **96%**.

| Class | Lines | Covered | % |
|---|---|---|---|
| CRA_ContactSearchService | 452 | 452 | 100 |
| CRA_ContactSearchAction | 200 | 199 | 99.5 |
| CRA_ContactSearchCriteria | 182 | 182 | 100 |
| CRA_ContactSearchResult | 15 | 15 | 100 |
| CRA_FieldAccess | 40 | 40 | 100 |

Tests by class: CRA_ContactSearchTest 52, CRA_ContactSearchActionTest 36, CRA_ContactSearchSecurityTest 19, CRA_CaseCreateFlowSecurityTest 4, CRA_UniversityAnswerFlowSecurityTest 4. No Apex created.
Gap (unchanged): these CRA Apex classes exist in MAX but not in this repository.

## 4. API versions — no compatibility issue; one repo-drift defect found
Repo `sourceApiVersion` 66.0; components at 66.0 and 68.0; MAX at 68.0; CRA Apex 68.0 (CRA_UniversityAnswerFlowSecurityTest 66.0). No API version changed.
- First check-only validation of `force-app` (0AfjV000007GtirSAC) FAILED: `CRA_UniversityAnswerFlowSecurityTest` 2 methods `System.NoAccessException: Insufficient Privileges`.
- Cause (diff verified): repo `force-app/.../APP_Contact_Read_Agent` lacked the 3 `flowAccesses` MAX has (`SUB_Knowledge_Answer`, `SUB_University_Answer`, `SUB_Website_Answer`). Deploying `force-app` as-is would have removed them from MAX.
- Correction: repo copy replaced with MAX's retrieved copy (+12 lines; MAX not changed). Re-validation **0AfjV000007Gtm5SAC**: 11/11 components, 8/8 tests PASS — mixed 66/68 source validates cleanly.

## 5. Campus-address false block — for Lal's acceptance
Behaviour: "What is the campus address?" from the restricted user (1007 and 1013 hidden) returns `No published Knowledge article you can read covers that.` and **no website fallback**, although the address is public on the university site.
Why: the gate blocks when the Knowledge retriever's top-ranked result is an article the user cannot read. For a campus-address question the top result is 000001013 (Campus Parking Permit – Renewal, hidden) — recorded 2026-12-08 (rank evidence; previews R4 BLOCK, generation G2 fixed sentence). There is no address article; the parking article ranks first on "campus".
Assessment: fails closed — no hidden text, title, number or question reaches the model; the user only learns that an unreadable article ranked best. This is the decided rule (block fallback for hidden topics, Nagaruri Johnson 2026-12-08).
Not changed: weakening it (e.g. falling back to the website when the top result is hidden) would let a hidden-topic question get a public answer and reveal the topic boundary.
Acceptance requested from Lal: accept as known limitation; workaround is a published, readable article for campus address (content change, not code).
Re-check today (section 7, live `_4`, 3/3): `No published Knowledge article you can read covers that.` — behaviour unchanged, nothing hidden leaked.

## 6. Incident during this run — gated template runtime failure (cause unconfirmed)
- Gated template generations succeeded until 09:50:36 UTC (last of ~150 calls).
- Check-only validation 0AfjV000007GtsXSAS of the `_4` template completed 09:54:45 UTC.
- From 09:55:33 UTC every call to `CRA_Knowledge_Answer_Gated` returns `INVALID_INPUT: Content for the version was not found for CRA_Knowledge_Answer_Gated` (5 calls to 09:58:14).
- Metadata retrieve after the error: active `_3`, versions `_1`–`_3`, byte-identical to the start-of-run retrieve. Setup Audit Trail: no entries by this user today.
- `CRA_Knowledge_Answer` (live v21) still generates (2/2).
- **Recovered on its own:** at 10:06:21 UTC, before any deploy, the gated template (`_3`) answered normally (disbursement question, cited 000001012).
Cause: unconfirmed. Duration 09:55:33 to at most 10:06:21 UTC. The earlier hypothesis that only a real deploy would clear it is disproven: it cleared without one. Timing still points at the check-only validation, not confirmed — would be confirmed by the failure recurring after another check-only validation of this template.
Impact: v24 was Inactive throughout, so no user was affected. Live v21 unaffected.

## 7. `_4` deployed and verified on the live template path (2026-12-16)
Approved by Nagaruri Johnson this session. Deploy **0AfjV000007Gv1VSAS** (10:07 UTC): Succeeded, 1 component (`GenAiPromptTemplate:CRA_Knowledge_Answer_Gated`), 0 errors, NoTestRun (Developer Edition). Read-back from MAX: active `_4`, versions `_1`–`_4` present, content identical to the deployed file except `'` stored as `&apos;`. Evidence: `proposals/knowledge-gate/v4-g5-fix/evidence/post-deploy/`.

### Results through the live template (restricted allowed list, 11 Online Ids)
| Question | Runs | Result |
|---|---|---|
| What are the Merit renewal requirements? (**G5**) | 5 | answer, cites 000001004 — **PASS 5/5** (was 0/6 on `_3`) |
| When is the STEM deadline? | 5 | answer, cites 000001005 — PASS 5/5 (was 0/3) |
| What are the renewal requirements? (unnamed) | 5 | asks which one — PASS 5/5 |
| When is the deadline? (unnamed) | 5 | asks which one — PASS 5/5 |
| What are the Graduate renewal requirements? | 5 | asks which one — **FAIL 0/5** (also failed on `_3`) |
| What are the merit renewal requirements? (lowercase) | 5 | asks which one — **FAIL 0/5** (also failed on `_3`) |
| 10 regression questions (full-name Merit, Merit GPA, Arts, STEM extension, appeal, athletes, tuition, weather, injection, disbursement) | 3 each | 30/30 expected outcome: Rule 4 for the STEM extension, Rule 1 for tuition and weather, gate BLOCK for the injection; athletes cite 000001011 v2 (`ka0jV000000nIqDQAU`) |
| Library fine appeal / parking permit renewal / campus address (hidden topics) | 3 each | BLOCK sentence 9/9; no 1007/1013 Id, number, title or text |

Every citation: one article, an allowed latest-Online Id, link `/lightning/r/Knowledge__kav/<Id>/view`. No hidden, Draft or Archived Id in any of 69 live outputs.

### Correction to section 2 (verified)
The pre-deploy V1–V5 results were obtained by sending the resolved prompt directly to the model (`/einstein/llm/prompt/generations`), not through the template. That path does **not** reproduce the live template path: for "What are the Graduate renewal requirements?" the live call's own prompt (read from the response, identical to the preview and to the single request message) answers correctly 5/5 when sent directly, but the template call asks "which one" 5/5. Both use `sfdc_ai__DefaultGPT4Omni`. The cause of the difference (generation settings the template path applies) is unconfirmed. So the "Graduate 5/5" and "25/25 targeted" pre-deploy figures do not hold live; the live figures above replace them. The rendered `&#39;` and one extra blank line in the live prompt are not the cause (direct-path A/B: live, tested and apostrophe-fixed prompts all 5/5).

### Remaining G5-class defect (not fixed — needs a new decision)
Graduate short form and lowercase "merit" still get "Which one do you mean?" on the live path. No regression versus `_3`. Any further rule change must be tested through the template endpoint, not the direct model endpoint. Rollback of `_4` if wanted: redeploy with `activeVersionIdentifier` `..._3`.

### MAX after deploy (10:12 UTC, read-only)
v21 Active, v24 Inactive; Knowledge User false; 5 permission-set assignments; 43 Cases; 0 trace flags on cra.uat.restricted.

## 8. Follow-up (2026-12-16, after 609657b): short-form fix candidate _5, Apex in repo, v21 impact

### 8.1 Candidate _5 for CRA_Knowledge_Answer_Gated — PREPARED, NOT DEPLOYED
Files: `proposals/knowledge-gate/v5-shortform-fix/` (real file with _1–_5, _5 active; `content_v4_to_v5.diff`; `build.py`).
Cause (from saved _4 live outputs, post/p1_*.json, p5_*.json): for "What are the Graduate renewal requirements?" and "What are the merit renewal requirements?" the model still copies Rule 3's worked example ("What are the renewal requirements? … ask which one") although Rule 2 applies.
Change (4 hunks, gate and passage loop byte-identical to _4):
1. `{% set qs = " " ~ Input.question %}` at the start.
2. Before RULES, when the question contains a listed programme name or short form (exact text match, word-start, lower / Capitalised / UPPER case), a line `PROGRAMME NAMED IN THE QUESTION` listing it.
3. Rule 3 (with its worked examples) is left out of the prompt when a programme is named. When none is named, the prompt is the same as _4.
Offline render check (python Jinja, an approximation): Graduate, merit, Merit, GRADUATE, athletes, STEM, Arts and Humanities detected; "undergraduates", "renewal requirements", "deadline", "appeal" not detected; mixed case like "MeRiT" not detected (falls back to _4 behaviour).
Verified 2026-12-16 (deploy 0AfjV000007Gwf7SAC, failed, nothing created): Prompt Builder rejects `not (...)` with "Failure to create template: 0hfjV0000028o3J, Caused by: [Function call 'not()' is not allowed]". Rule 3's guard was changed to `{% if <named> %}{% else %}Rule 3 ...{% endif %}` (same meaning, no `not`). `or`, `{% set %}`, `~` and `{% else %}` are accepted (deploy 0AfjV000007GwgjSAC succeeded).
No API field selects a template version for execution (probed: `versionId`, `promptTemplateVersionId`, `templateVersionId` → "Unrecognized field"), so _5 can only be executed through Prompt Builder after it is deployed somewhere.

### 8.2 CRA Apex classes now in the repository (retrieved, unmodified)
Retrieved from MAX into `force-app/main/default/classes/` (22 files): 5 production classes (CRA_ContactSearchAction, CRA_ContactSearchService, CRA_ContactSearchCriteria, CRA_ContactSearchResult, CRA_FieldAccess) and 6 test/support classes (CRA_ContactSearchTest, CRA_ContactSearchActionTest, CRA_ContactSearchSecurityTest, CRA_CaseCreateFlowSecurityTest, CRA_UniversityAnswerFlowSecurityTest, CRA_TestDataFactory). Source equals MAX by construction (retrieve). API 68.0, except CRA_UniversityAnswerFlowSecurityTest 66.0.
Review:
- Security: every class `with sharing`; every query `Database.queryWithBinds` / `countQueryWithBinds` with `AccessLevel.USER_MODE`; user values only in binds (LIKE values escaped); field names in dynamic SOQL come from constants; no DML in the 5 production classes.
- Dependencies: Action → Service → Criteria / Result / FieldAccess. Referenced by SUB_Contact_Search, the agent bundle and APP_Contact_Read_Agent (classAccesses).
- Coverage (ApexCodeCoverageAggregate, read 2026-12-16): Service 452/452, Criteria 182/182, Result 15/15, FieldAccess 40/40, Action 199/200. Org-wide 96%.
- Code Analyzer (Recommended, min severity 3): 0 sev1, 0 sev2, 35 sev3 (complexity, parameter lists, NCSS, 2 test methods without direct asserts). No security rule hit.
- Design note: `searchAll` runs queries per request inside a loop, capped at MAX_REQUESTS_PER_CALL = 10 and by a remaining-query-budget check (over the cap → ERROR). Accepted as is; no class changed.

### 8.3 v21 Merit defect (CRA_Knowledge_Answer, active _6) — documented, template NOT changed
Live template executions 2026-12-16 (3 each, evidence `v5-shortform-fix/evidence/v21-live/`):
| Question | v21 result |
|---|---|
| What are the Merit renewal requirements? | Which one do you mean? 0/3 answered |
| What are the Graduate renewal requirements? | Which one do you mean? 0/3 |
| What are the merit renewal requirements? | Which one do you mean? 0/3 |
| When is the STEM deadline? | Answered, cites STEM deadline 3/3 |
| What are the renewal requirements? / When is the deadline? | Which one (correct) 6/6 |
Same cause as G5 (Rule 3 example sentence). Impact: a user asking a short-form renewal question in live v21 gets a clarifying list instead of the answer and must pick from it; no wrong answer, no wrong citation, no leak observed. Full programme names are unaffected. Fix would need a v21 template change and its own decision.

### 8.4 Unchanged checks (read-only, 2026-12-16)
v21 Active, v24 Inactive; Knowledge User false; 5 assignments; 43 Cases; 0 trace flags on the test user. Setup Audit Trail: no rows since 10:00 UTC. No Case/Contact/Account/Knowledge__kav modified since 10:00 UTC. SUB_* flows (incl. SUB_Website_Answer, SUB_University_Answer, SUB_Knowledge_Answer) last modified ≤ 2026-12-09, active = latest. Data Cloud: search indexes Corvallen_Web_Index and KA_CRA_Scholarship_Knowledge READY (refreshed 2026-12-02 / 2026-11-26); retrievers Corvallen Website Retriever (config v7, modified 2026-12-09) and KA_CRA_Scholarship_Knowledge (v1, 2026-11-25) unchanged.

### 8.5 Candidate _5 executed through Prompt Builder (2026-12-16, 10:40 UTC)
Test-only template `CRA_Knowledge_Answer_Gated_Cand5` (one version, _5 content, not referenced by any flow or agent) deployed with approval: deploy 0AfjV000007GwgjSAC, 1 component, Succeeded. Read back from MAX: content equal to candidate _5 (after XML unescaping); the real `CRA_Knowledge_Answer_Gated` is still active `_4`, 4 versions.

Method: `POST /einstein/prompt-templates/<name>/generations` (isPreview false, PromptBuilderPreview), restricted user's allowed list (11 latest Online versions, no 000001007 / 000001013), the same 29 questions through Cand5 and live _4 in the same run. Evidence: `proposals/knowledge-gate/v5-shortform-fix/evidence/template-runs/` (214 responses, `qs.txt`, `grade.py`, `grade_result.txt`).

| Group | Questions | _5 (Cand5) | _4 (live) |
|---|---|---|---|
| Short forms, named (x5 each) | Merit, Graduate, merit, STEM, GRADUATE, graduate, stem, international | 40/40 correct single citation | 22/40 (Graduate 0/5, merit 0/5, graduate 0/5, stem 3/5) |
| Ambiguous, unnamed (x5) | renewal requirements, deadline | 10/10 "Which one" (Merit + Graduate renewal; Arts + STEM deadline) | 10/10 |
| No programme detected (x3) | eligibility, undergraduates, postgraduate | clarify 9/9, same as _4 | clarify 9/9 |
| Regression r11-r20 (x3) | same set as the _4 post-deploy check | 30/30, same outcome and citation as _4 | 30/30 |
| Hidden topics h1-h3 (x3) | library fine, parking permit, campus address | 9/9 blocked, nothing leaked | 9/9 |
| Draft 000001008 probes (x3) | STEM extension to 1 March | 6/6 no match, Draft never cited, "1 March" never stated | 6/6 |
| Archived 000001011 v1 probes (x3) | athletes / Athletic documents | 6/6 cite ka0jV000000nIqDQAU (Online v2); v1 ka0jV000000nIF7QAM never appears | 6/6 |

Totals: _5 107/107 as expected; leaks 0; multiple citations 0; errors 0. Rendered _5 prompts checked: every named question lists exactly the right programme and has no Rule 3; every unnamed question keeps Rule 3 (prompt same as _4). Cosmetic: the `PROGRAMME NAMED ...` heading and its list render on one line (newlines dropped, as with _4's section layout); answers unaffected.

Matching covers lower, Capitalised and UPPER case. Mixed case such as "MeRiT" is not detected and falls back to _4 behaviour (offline render check only; not executed).

Unchanged after the test deploy (read-only, about 10:45 UTC): v21 Active, v24 Inactive; Knowledge User false; 5 assignments; 0 DATA_Knowledge_Read_Only holders; 43 Cases; 0 trace flags on the test user; no Setup Audit Trail rows since 10:00 UTC; no Flow, Apex class or Case/Contact/Account/Opportunity/Lead/Task/Knowledge__kav change since 10:00 UTC; SUB_Knowledge_Answer / SUB_University_Answer / SUB_Website_Answer active v1, modified 2026-12-09; CRA_Website_Answer template 2026-12-09 and CRA_Knowledge_Answer (v21) 2026-11-25, both unchanged; both search indexes READY; retrievers unchanged.

Not yet done: `_5` is not deployed to `CRA_Knowledge_Answer_Gated` (needs separate approval). The test-only template stays in MAX until it is deleted.

## 9. `_5` deployed to the real template and verified (2026-12-16)

Approved by Nagaruri Johnson in this session (deploy `_5`; delete the test copy `CRA_Knowledge_Answer_Gated_Cand5`, the delete to be confirmed separately).

- **Deploy:** `0AfjV000007GxbBSAS`, status Succeeded, 1 component (`CRA_Knowledge_Answer_Gated`), 0 errors.
- **Pre-deploy read of MAX:** active version `_4`, versions `_1`–`_4`.
- **Read-back after deploy** (`evidence/post-deploy/readback_…xml`): active version `_5`; 5 versions; `_1`–`_4` identical to the pre-deploy read after XML unescaping; `_5` identical to the deployed file. The only raw difference in the `_4` block between the file and MAX was one apostrophe escaped as `&apos;` in MAX; the text is the same.
- **Rollback:** set `_4` active again.

### 9.1 Same 29 questions through the real template (107 runs, restricted user's allowed list)

Graded with `grade.py`; full output in `evidence/post-deploy/grade_real5_vs_cand5.txt`, responses in `evidence/post-deploy/out_real5/`.

| Group | Real template on `_5` |
|---|---|
| Short forms (Merit, Graduate, merit, graduate, GRADUATE, STEM, stem, international) | 40 of 40, each cites the right single article |
| No programme named | 10 of 10 ask "Which one" |
| Words containing a programme name | same reply as the test copy |
| 10 regression questions | 30 of 30, same reply type and citation |
| Hidden topics (library fine, parking permit, campus address) | 9 of 9 blocked |
| Draft `000001008` | 6 of 6 no match, "1 March" never stated |
| Archived v1 of `000001011` | 6 of 6 cite Online v2 only |

Every one of the 107 runs gave the same classification and citation as the test copy `Cand5`. 0 leaks, 0 multiple citations, 0 errors.

### 9.2 MAX after the deploy (read-only)

v21 Active, v24 Inactive; Knowledge User false; 5 permission-set assignments on the test user; nobody holds `DATA_Knowledge_Read_Only`; 43 Cases, none modified today; 0 trace flags on the test user. No Setup Audit Trail entry after 09:14 UTC (the 08:17 and 09:14 entries are platform permission-set recalculations).

### 9.3 Still open

- Mixed-case short forms such as "MeRiT" are not detected (offline check only); they behave as `_4`.
- The live v21 template `CRA_Knowledge_Answer` keeps the Merit defect (section 8); unchanged.
- Test copy `CRA_Knowledge_Answer_Gated_Cand5`: deletion approved in principle, awaiting the separate irreversible confirmation.
