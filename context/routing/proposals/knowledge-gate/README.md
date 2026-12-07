# Knowledge gate proposal (not deployed)

Prepared 2026-12-07. Nothing here is in `force-app`, so a source deploy can't pick it up by accident.

| File | Purpose |
|---|---|
| `CRA_Knowledge_Answer_Gated.genAiPromptTemplate-meta.xml` | New template: CRA_Knowledge_Answer v6 plus an `allowed_ids` filter on retriever passages |
| `SUB_Knowledge_Answer.flow-meta.xml` | Only Knowledge entry point: Read + Allow View Knowledge gate, user-visible Online set, reply check, fail closed |
| `APP_Contact_Read_Agent.permissionset-meta.xml` | Org copy plus one Flow access entry for SUB_Knowledge_Answer |
| `CRA_KnowledgeAnswerFlowSecurityTest.cls` | NO_ACCESS and no-Flow-access tests |
| `Contact_Read_Agent_v22_candidate.agent` | v21 with both Knowledge actions pointed at the Flow |

Deploy order: template, then template preview, then Flow + permission set + test (RunLocalTests), then publish v22 inactive. Each step needs approval. Design and test matrix: `../../2026-12-07-knowledge-security-correction-design.md`.
