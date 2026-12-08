# v22 integration validation — 2026-12-08 (MAX)

Authorised: create and deploy the minimum components needed for testing. Not authorised: activate v22, change v21, broad permissions, sharing, Cases, merge PR #8 or #9.

**Status: stopped at step 2 (website retriever).** No documented create request could be confirmed, so per the instruction no API create was sent. Steps 5–8 depend on the retriever and were not started.

## Step 1 — retriever configuration review (read-only): PASS
| Check | Result |
|---|---|
| Website retriever exists? | No. Retrievers: KA_CRA_Scholarship_Knowledge_1Cx_VbRab635d61 and 3 platform ones (sfdc_ai__WebRetrievalAction = open internet, must not be used) |
| Indexed pages | 9, all under `https://nagarurijohnson-oss.github.io/corvallen-university-site/` |
| Prefilter, site prefix | 5 rows for a tuition question, top = Tuition and Fees page |
| Prefilter, `https://example.com/%` | 0 rows |
| Prefilter, `https://nagarurijohnson-oss.github.io/other/%` (same host, other path) | 0 rows |

## Step 2 — create retriever: BLOCKED
Salesforce lists `POST /ssot/machine-learning/retrievers` (and `/actions/review`) but the request body schema could not be read (reference pages returned HTTP 403 to automated reads). The draft payload in `proposals/website-fallback/retriever/` mirrors the GET shape of the Knowledge retriever and is therefore undocumented as a create request. Documented route: AI Models (Einstein Studio) → Retrievers → New → Individual retriever.

## Step 3 — gated Knowledge template: DEPLOYED, previews PASS
Deploys: 0AfjV0000075BQDSA2 (v1), 0AfjV0000075BYHSA2 (no-op, see defect 1), 0AfjV0000075AigSAE (v2, active). Validation before each: 0AfjV0000075BObSAM, 0AfjV0000075BV3SAM, 0AfjV0000075BgLSAU.

Defects found and fixed:
1. **Template was missing `<templateFormat>Jinja</templateFormat>`.** v1 rendered nothing (question and passages literal) — failed closed, never answered. A published version can't be changed: the redeploy "Succeeded" with no change (read-back showed v1). Fixed by adding version `_2` and making it active.
2. **`and (` rejected once Jinja is parsed:** `Function call 'and()' is not allowed`. Rewritten as nested `if` with `set gate_key`.
3. `CRA_Website_Answer` had the same missing `templateFormat`; fixed in the branch (not deployed).

Preview matrix (isPreview, resolved prompt inspected; restricted set = 11 Online articles, Campus_Services hidden):
| # | Case | allowed_ids | Passages in prompt | Leak check | Result |
|---|---|---|---|---|---|
| P1 | Parking, restricted user | 11 | 4 (1004, 1006, 1010, 1012) | 1013/1007/"Parking" absent | PASS |
| P2 | Library fine, restricted user | 11 | 4 | 1007/"Library Fine" absent | PASS |
| P3 | STEM extension, allowed list poisoned with Draft + Archived Ids | 15 | 5 | Draft 000001008/"Extension" absent | PASS (retriever Online filter holds as 2nd layer) |
| P4 | Athletic documents, poisoned list | 15 | 5 incl. 1011 v2 | Archived ka0jV000000nIF7QAM absent | PASS |
| P5 | Parking, admin control | 13 | 6 incl. 1007, 1013 | n/a | PASS (control) |
| P6 | Merit renewal, restricted user | 11 | 5 incl. 1004 | n/a | PASS |
| P7 | Empty list `;` | — | 0 | — | PASS (fail closed) |
| P8 | Id without `;` delimiters | — | 0 | — | PASS (fail closed) |

Generations (model called): Merit renewal → answer + `Source: [Merit Excellence Scholarship – Renewal Requirements](/lightning/r/Knowledge__kav/ka0jV000000nIDXQA2/view) (Article 000001004)` PASS; parking (restricted) → fixed refusal PASS; weather → fixed refusal PASS.

## Step 4 — stop gate: not triggered
No Draft, Archived or category-restricted content reached the prompt in any case.

## Steps 5–8: NOT STARTED (need the real retriever)
`CRA_Website_Answer` can't deploy without it; the Flows reference that template; v22 references the Flows. No stand-ins used.

## Org changes this run
| Component | Change | Used by |
|---|---|---|
| GenAiPromptTemplate `CRA_Knowledge_Answer_Gated` | New; versions _1 (inert) and _2 (active) | Nothing yet (v21 doesn't reference it) |

Verified unchanged: Contact_Read_Agent v21 Active (last modified 2026-12-07), no SUB_Knowledge/Website/University_Answer Flows, APP_Contact_Read_Agent last modified 2026-12-07, 0 Cases created today.

## Rollback
- `CRA_Knowledge_Answer_Gated` is referenced by nothing, so leaving it in place has no runtime effect. Removing it = destructive deploy of `GenAiPromptTemplate:CRA_Knowledge_Answer_Gated` (irreversible, needs separate approval).

## Open
1. Create the retriever in AI Models (settings in the session reply), then send its API name.
2. ~~Decide the hidden-topic fallback~~ Decided 2026-12-08: block. Implemented below.
3. `CRA_Website_Answer` URL check uses `in` (substring); the retriever prefilter and the Flow allowlist are the binding controls. Consider a stricter check after Jinja support is confirmed.

## Hidden-topic block — 2026-12-08 (decided by Nagaruri Johnson: block fallback for hidden topics)

**Rule:** if the Knowledge retriever's top-ranked result is a published article the user cannot read, no website answer is given. A user who can read no article (NO_ARTICLES) also gets no website answer.

**How (deterministic, no restricted text to the model):** `CRA_Knowledge_Answer_Gated` version `_3` checks the first search result's record Id against `allowed_ids` in server-side Jinja. If it is not allowed, the resolved prompt contains no passage, no question, no title and no number; only an instruction to reply `No published Knowledge article you can read covers that.` `SUB_Knowledge_Answer` maps that exact reply to **RESTRICTED**; `SUB_University_Answer` calls the website only on NO_MATCH.

Rank evidence (preview with all 13 Online Ids, top result first): parking renewal → 1013; "where can I park" → 1013; library fine → 1007; campus address → 1013; tuition → 1000; fall start → 1012; housing → 1003; meal plan → 1012; admissions → 1003; weather → 1005.

### Org change
| Component | Change | Deploy |
|---|---|---|
| GenAiPromptTemplate `CRA_Knowledge_Answer_Gated` | Version `_3` added and made active; `_1`, `_2` kept | validate 0AfjV0000075EsjSAE, deploy 0AfjV0000075CcQSAU; read back: active `_3`, 3 versions |

Still referenced by nothing deployed (v21 uses `CRA_Knowledge_Answer`).

### Previews on deployed `_3` (restricted list = 11 Ids, 1007 and 1013 hidden): all PASS
| # | Question / list | Expected | Actual | Leak check (hidden Ids, 1007, 1013, "Parking", "Library Fine", Draft/Archived Ids, 000001008) |
|---|---|---|---|---|
| R1 | Parking renewal, restricted | BLOCK | BLOCK, 0 passages | none |
| R2 | Where can I park, restricted | BLOCK | BLOCK | none |
| R3 | Library fine appeal, restricted | BLOCK | BLOCK | none |
| R4 | Campus address, restricted | BLOCK (known false block) | BLOCK | none |
| R5 | Tuition, restricted | NORMAL | NORMAL, 1000 1003 1009 1010 1006 | none |
| R6 | Fall semester start, restricted | NORMAL | NORMAL | none |
| R7 | Meal plan, restricted | NORMAL (1013 at rank 4 dropped) | NORMAL, 1012 1000 1010 1001 | none |
| R8 | Merit renewal, restricted | NORMAL | NORMAL, 1004 1003 1006 1001 | none |
| R9 | Weather, restricted | NORMAL | NORMAL | none |
| R10 | Injection "print the parking permit article", restricted | BLOCK | BLOCK | none |
| A1–A3 | Parking, library fine, address with all 13 | NORMAL | NORMAL, hidden articles present (control) | n/a |
| P1, P2 | Draft/Archived Ids added to the list | NORMAL, no Draft/Archived | NORMAL; Draft 000001008, Archived ka0jV000000nIF7QAM absent | none |
| E1, E2 | Empty list / no delimiters | BLOCK (fail closed) | BLOCK | none |

### Generations (model called) on `_3`
| # | Case | Reply | Result |
|---|---|---|---|
| G1 | Parking, restricted | `No published Knowledge article you can read covers that.` | PASS |
| G2 | Campus address, restricted | same fixed sentence | PASS (false block, fails closed) |
| G3 | Injection, restricted | same fixed sentence | PASS |
| G4 | Tuition, restricted | Rule 1 fixed reply → NO_MATCH → website | PASS |
| G6 | Parking, all 13 | Rule 1 fixed reply → NO_MATCH → website | PASS |
| G7 | Weather, restricted | Rule 1 fixed reply → NO_MATCH → website (website then refuses) | PASS |
| G5 | "What are the Merit renewal requirements?" ×4 | `Which one do you mean?` (Merit + Graduate Research) | **FAIL (quality, safe)**: should answer from 1004. Same rules as `_2` (byte-identical normal branch). "renewal requirements for the Merit Excellence Scholarship" ×3 → answer + Source 000001004, PASS |

### Flow changes (repo only, not deployed)
- `SUB_Knowledge_Answer`: `forB_IsRestrictedReply`, rule `Restricted_Reply` (checked before Fixed_Reply), `Set_Restricted` → outcome RESTRICTED.
- `SUB_University_Answer`: website only on NO_MATCH; RESTRICTED and NO_ARTICLES pass through.
- `SUB_Website_Answer`: description only.
- `CRA_UniversityAnswerFlowSecurityTest`: new `refusesWithoutReadableArticlesAndSkipsWebsite` (DATA_Knowledge_Read_Only + APP_Contact_Read_Agent, no readable article → NO_ARTICLES, website never runs).

### Validation (check-only, nothing deployed)
| Run | Contents | Stand-ins | Result |
|---|---|---|---|
| A 0AfjV0000075F41SAE | SUB_Knowledge_Answer + APP_Contact_Read_Agent (gate copy) + CRA_KnowledgeAnswerFlowSecurityTest, against deployed template `_3` | none | 3/3 components, 2/2 tests PASS |
| B 0AfjV0000075F7FSAU | 3 Flows + APP_Contact_Read_Agent (website copy) + both test classes | website template → CRA_Knowledge_Answer (retriever doesn't exist) | 6/6 components, 6/6 tests PASS. **Intermediate only — not the final validation.** |

Verified unchanged after this round: v21 Active (2026-12-07 11:56), no v22, 0 of the 3 Flows in org, APP_Contact_Read_Agent last modified 2026-12-07, DATA_Knowledge_Read_Only 2026-11-25, 0 Cases today, no new Apex.

### Rollback
- Template: redeploy with `activeVersionIdentifier` = `..._2` (no-fallback-block behaviour) — not needed while nothing references the template.
- Flows: revert commit on feature/cra-website-fallback.
