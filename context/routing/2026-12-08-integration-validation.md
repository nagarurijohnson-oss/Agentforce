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
2. Decide the hidden-topic fallback: a restricted user's parking question gets the Knowledge fixed reply, which v22 maps to NO_MATCH and so falls back to the public Contact page.
3. `CRA_Website_Answer` URL check uses `in` (substring); the retriever prefilter and the Flow allowlist are the binding controls. Consider a stricter check after Jinja support is confirmed.
