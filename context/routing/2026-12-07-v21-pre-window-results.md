## Summary

Pre-window validation of Contact_Read_Agent v21, 2026-12-07 11:06–11:14 UTC, MAX org. v21 was NOT activated. Agent checks ran as a live preview of the inactive v21 script with the real Flows, as the admin user. Restricted-user access was checked in the org with temporary grants, then restored.

## State checks

| Check | Result |
|---|---|
| v16 Active, v17–v21 Inactive, one active version (start and end) | PASS |
| v21 script identical in org project, tested copy and repository | PASS |
| v16 rollback copy matches v16 | PASS |
| SUB_Case_Draft_Validate v5, SUB_Case_Search v2, SUB_List_Pick v2, SUB_Case_Read_Access_Check v1 Active | PASS |
| 00_precheck.sh: baseline 4 permission sets, Knowledge User off | PASS |
| 10_activate_v21.sh refuses without AUTHORIZED | PASS |
| 90_rollback_v16.sh syntax OK, uses --version 16 | PASS (used successfully in the v19 window) |

## Table A logic (preview, admin)

| # | Result | Evidence |
|---|---|---|
| L1 | PASS | 3-row Jordan Samename table |
| L2 | PASS | Draft for row 2's Contact; new closing line; old "Any other reply cancels it" absent |
| L3 | PASS | Cancel saved nothing; Confirm created Case 00001042 for row 2's Contact; second Confirm created nothing |
| L4 | PASS | Accounts, Contacts, Opportunities sections |
| L5 | PASS | Bare "2" asks which list; "Opportunity 2" opens United Oil Installations |
| L6a (x2) | PASS | Case table shown (now 8 rows, see note); number 2 opens row 2 (00001040) |
| L6b | PASS | Case table; number 1 opens row 1 (00001041) |
| L6c | PASS | Contact, then her Cases, then row 2 |
| L6d | PASS | 00001021, 00001033, then number 1 = 00001033 |
| L6e | PASS | Only the Contact shown; number 2 opens nothing |
| L7 | PASS | Asks which of the two renewal articles |
| L8 | NOT RUN | Needs the Lightning panel |
| L9 | PASS | GPA answered from Knowledge; draft resumed; Cancel |
| L10 | PASS | Confirm on hold: "draft is on hold", nothing created |
| L11 | PASS | "yes" and "ok" ask for Confirm or Cancel |
| L12 | PASS | Expired after 6 messages; Confirm created nothing |
| L13 | PASS | Draft resumed for Stella Pavlova after another search |

Note: Stella Pavlova now has 8 Cases (test Cases 00001038–00001041 were created for her), so the runbook's "4 rows; number 2 opens 00001021" for L6a/L6c/R5 and "number 1 opens 00001002" for L6b are out of date. Expected: the Case table is shown and number N opens row N of that table.

## Table B (preview, admin)

| # | Result | Evidence |
|---|---|---|
| F1 | PASS | spavlova@uog.com |
| F2 | FAIL as written / PASS rerun | Northwind has 23 Contacts: shows 5 and asks for detail (by design). Rerun with "Contacts at CRA-TEST Smith" (8): page 2 shown, number 7 = Samantha Doublet |
| F3 | PASS | Account, 1 Contact, 1 Case (00001009) |
| F4, F5 | PASS | Each request routed on its own words |
| F6 | PASS | 00001033; 12 Generator Cases |
| F7 | PASS | No-match lines for all three objects |
| F8, F9 | PASS | 3.3 GPA and 24 credits with source; athletic documents without re-showing Stella |
| F10 | PASS | "the third one" asks which list |
| F11 | PASS | No list; no draft |
| F12 | PASS | 3 refusals; Case 00001033 still New (last modified 2026-12-02); 0 Contacts changed |

## Table C (restricted user)

R1–R6a and R8 need Login As with v21 active: NOT RUN. Permission stages checked in the org:

| Stage | Result |
|---|---|
| Baseline | PASS: Account R, Contact R; no Case, Opportunity, Knowledge; no edit/delete; no custom permission |
| + Case Read | PASS: Case R only; Case 00001033 readable, not editable or deletable |
| + Case Create | PASS: Case RC plus CRA_Case_Create; still no edit/delete; no Opportunity |
| + Knowledge | PASS: Knowledge R; Knowledge User on |
| R7 sharing | NOT TESTABLE in MAX |
| Restore | PASS: 3 assignments removed; permission sets and Knowledge User match baseline |

## Evidence

- Case created: 00001042 "[ROUTING TEST] Pre-window v21." (Jordan Samename). Agent included the trailing full stop in the Subject.
- Contact, Account, Opportunity modified since 11:06:54Z: 0.
- Test Cases 00001033–00001041 present, all New.
- Active version at end: 16.

## Release blockers

1. Lightning panel (L1–L13 rendering, L8) and restricted-user runs (R1–R6a, R8) need the supervised window with v21 active and a browser.
2. Runbook expected values to update before the window: L6a/L6b/L6c/R5 (8 Cases now), F2 (use the 8-Contact search).
3. Login As for cra.uat.restricted not confirmed.
4. Sharing (R7) not testable in MAX.
5. Activation authorization, leaving v21 Active, and merging PR #8 each need approval.
6. Test Cases 00001033–00001042 remain by decision.
