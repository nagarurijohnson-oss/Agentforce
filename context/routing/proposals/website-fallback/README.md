# Website fallback proposal (not deployed)

Prepared 2026-12-07, on top of `../knowledge-gate/`. Nothing here is in `force-app`, so a source deploy can't pick it up by accident. Together with the gate it forms one inactive v22.

| File | Purpose |
|---|---|
| `retriever/Corvallen_Website_Retriever.query.sql` | Retriever query (hybrid search on Corvallen_Web_Index, fixed public URL prefilter) |
| `retriever/Corvallen_Website_Retriever.create.draft.json` | Draft create payload; confirm the field names via the API review step or Einstein Studio |
| `CRA_Website_Answer.genAiPromptTemplate-meta.xml` | Website answer template; replace `__RETRIEVER_API_NAME__` after the retriever is created |
| `SUB_Knowledge_Answer.flow-meta.xml` | Gate Flow; the fixed replies now return NO_MATCH |
| `SUB_Website_Answer.flow-meta.xml` | Website step with a deterministic citation check |
| `SUB_University_Answer.flow-meta.xml` | Knowledge first, website only on NO_MATCH or NO_ARTICLES |
| `APP_Contact_Read_Agent.permissionset-meta.xml` | Org copy plus 3 Flow access entries (permission change) |
| `CRA_UniversityAnswerFlowSecurityTest.cls` | NO_ACCESS skips the website; no-Flow-access refusals |
| `Contact_Read_Agent_v22_candidate.agent` | v22: gate plus website fallback |

Design, validation, deployment order and test matrix: `../../2026-12-07-website-fallback-design.md`.
