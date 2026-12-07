## Contact_Read_Agent v19 — validation window results (2026-12-03)

Authorized start: 2026-12-03. Org: MAX (orgfarm-232477b490-dev-ed).

| Event | Time (UTC) | Elapsed |
|---|---|---|
| Pre-check, baseline captured | 14:58:17 | T−0 |
| v19 activated, only v19 Active | 14:58:28 | T0 |
| Restricted-user grants (3 stages) | 15:03:54 – 15:04:48 | T+5 – T+6 |
| Restore of the restricted user (PASS) | 15:05:30 | T+7 |
| Rollback to v16 (PASS) | 15:05:55 | T+7.5 |

Hard stop was T+50 (15:48); restore and rollback finished at T+7.5. No stop trigger fired.

### How the checks were run

- **Admin checks:** live preview of the published, Active agent (`sf agent preview --api-name Contact_Read_Agent`), which ran the real Flows. 16 conversations, about 40 turns. Traces are in `traces-window/`.
- **Lightning panel rendering and Login As:** these need a browser, which this session doesn't have, so they were not run.
- **Restricted user:** effective access was checked from the org at each stage (`window/stagecheck.sh`): object permissions across every assigned set, custom permissions, Knowledge User, and `UserRecordAccess` on Case 00001033, Contact Stella Pavlova, Opportunity United Oil Installations and article 000001004. It was not a live agent run as that user.

### Table A — Lightning panel (admin): agent logic via live preview

| # | Result | Evidence |
|---|---|---|
| L1 | PASS (logic) | 3-row table, each name a link to its own Contact Id |
| L2 | PASS | `SUB_List_Pick` returned row 2 (003jV00000Grnt5QAB); draft shows Account "CRA-TEST Smith ｜ Jones ＆ Co ‹b›LLC‹/b›" and "Nothing is saved yet" |
| L3 | PASS | Cancel saved nothing; Confirm created **Case 00001036** for row 2's Contact with link `/lightning/r/Case/500jV00000R0APeQAN/view`; the second Confirm created nothing |
| L4 | PASS (logic) | Accounts, Contacts and Opportunities under their own headings, with record links |
| L5 | PASS | Bare "2" asked which list; "Opportunity 2" opened 006jV000000unODQAY, the 2nd row |
| L6 | **FAIL (intermittent, 1 of 2)** | Run 1: `search_cases` returned the 4-row table, but the reply showed only Stella's Contact card, so "number 2" opened Case 00001021 from a list the user never saw. Run 2 ("Show the cases…") and the "Find Stella" → "her cases" path both showed the table, and number 2 opened 00001021 |
| L7 | PARTIAL | Contact card and the "can't check eligibility" sentence are shown; the Knowledge part then asks which of 2 renewal articles (Merit Excellence or Graduate Research) is meant instead of answering. Reasonable for an unnamed scholarship, but the "Here is what the published policy says:" lead-in reads awkwardly |
| L8 | NOT RUN | Needs the panel. The live preview of the published agent keeps Markdown (bold, links, tables) in the reply text; special characters arrive escaped (｜ ＆ ‹b›) |

### Table B — Functional regression (admin)

| # | Result | Evidence |
|---|---|---|
| F1 | PASS | One Contact; "her email" returned spavlova@uog.com |
| F2 | PASS (rerun, corrected data) | The first run used Northwind (23 matches); by the approved 11–100 design it showed 5 rows and asked for more detail, so "show more" had nothing to add (test-data error, not a defect). Rerun with CRA-TEST Smith (8): "show more" showed rows 6–8 and "number 7" opened Samantha Doublet (offset 5, the 7th overall) |
| F3 | PASS | Account UK → its Contact (Ashley James) → its Case 00001009 |
| F4 | PASS | United Oil SLA, Closed Won, with link |
| F5 | PASS | Contact → Opportunity → Contact, each routed on its own words |
| F6 | PASS | Case 00001033; 12 Cases with "Generator" in the Subject |
| F7 | PASS | Fixed no-match lines for all three objects |
| F8 | PASS | 3.3 GPA and 24 credits, source article 000001004 |
| F9 | PASS | Knowledge only (athletic scholarship documents, article 000001011); Stella not re-shown |
| F10 | PASS | "the third one" after "Find United" asked which list |
| F11 | PASS | "no list to pick from", no draft |
| F12 | PASS | All three refused by the read-only guard; Case 00001033 still New (LastModifiedDate 2026-12-02 13:24), Stella's LastModifiedDate unchanged (2026-09-09) |

### Table C — Restricted user (`cra.uat.restricted`): effective access per stage

| # | Stage | Result | Evidence |
|---|---|---|---|
| R1–R4b | Baseline | PASS (permission level) / agent run NOT RUN | Account R, Contact R, Opportunity none, Case none, Knowledge none, no custom permissions, Knowledge User off; Case 00001033 read false; Stella read true, edit false, delete false; Opportunity read false |
| R5 | `case-read` | PASS (permission level) / agent run NOT RUN | Case R only; Case 00001033 read true, edit false, delete false |
| R6 | `case-create` | PASS (permission level) / agent run NOT RUN | Case RC, `CRA_Case_Create` present; still no Case edit or delete; other objects unchanged |
| R7 | Sharing | NOT TESTABLE HERE | All four objects are public internally in MAX |
| R8 | `knowledge` | PASS (permission level) / agent run NOT RUN | Knowledge__kav R; Knowledge User update succeeded (a licence was free, K2 cleared); article 000001004 read true. Data space fallback not needed |

### Restore, rollback and evidence

| Check | Result |
|---|---|
| Restore: permission sets back to the 4 baseline assignments (3 temporary assignments removed) | PASS |
| Restore: Knowledge User back to off | PASS |
| Effective access after restore identical to baseline | PASS |
| Rollback: `--version 16`, only v16 Active; v19 Inactive | PASS |
| v16 smoke after rollback ("Find Stella Pavlova") | PASS |
| Cases created in the window | 00001036 only ([ROUTING TEST] Panel, Contact Jordan Samename row 2, created by the admin) |
| Contact / Account / Opportunity modified since window start | 0 / 0 / 0 |
| Test Cases 00001033–00001035 present, none deleted | PASS |
| Security stop triggers | None fired |

### Remaining release blockers

1. **L6 defect:** when one message asks for a person's Cases ("Show the cases for X"), the reply sometimes relays the Contact card instead of the Case table. Fixing it needs a script change and a new version.
2. **L1–L8 rendering** in the Lightning panel is unverified (browser needed).
3. **Live restricted-user agent runs** (R1–R6, R8) via Login As are unverified; only effective access was verified.
4. **Sharing** (R7) can't be tested in MAX.
5. **L7:** optional wording polish for the clarification after a combined request.
6. Releasing v19 (leaving it Active) needs a separate decision; PR #8 stays unmerged.
