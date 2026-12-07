## What changed from the v20 runbook

Only the version references, the test Case list, and new draft checks for the two v21 changes:
- **v21 (H1 fix):** a Case draft is put on hold, not dropped, when the user asks something else; "continue the case" re-checks and shows it again; it expires after 5 messages on hold; a bare "yes" or "ok" is never a confirmation. New checks L9–L13 and R6a.
- **Expected values (2026-12-07, after the pre-window run):** L6a, L6b, L6c and R5 no longer name a fixed Case Number. Stella Pavlova now has 8 Cases, because test Cases were created for her, so a numbered pick must open the Case in that row of the table actually shown. F2 now uses `Contacts at CRA-TEST Smith` (8 Contacts), which pages; the Northwind Account has 23 Contacts and by design gets "please narrow it down". Pre-window results: `2026-12-07-v21-pre-window-results.md`.
- **Flow text (2026-12-07):** `SUB_Case_Draft_Validate` v5 replaced "Any other reply cancels it." with "Nothing is saved until you reply Confirm." in its two draft templates. This Flow is shared, so v16 shows the new wording too. Checked by L2 and L9.

Tables A, B and C are otherwise the same checks as the v20 runbook, so results compare row by row. The activation script is `10_activate_v21.sh`, which refuses to run without `AUTHORIZED` or unless v21 is Inactive.

## Approved conditions (2026-12-03, carried over from the v19 window)

| # | Condition | How the window enforces it |
|---|---|---|
| C1 | Salesforce Lightning is the only release channel | Only the Lightning panel is tested. Multi-channel is out of scope for this release (blocker B4 closed by decision) |
| C2 | Temporary Case Read, Case Create and Knowledge (incl. Knowledge User) for `cra.uat.restricted` | Granted in stages by `20_grant.sh`, only after the baseline restricted-user checks |
| C3 | Restore all original permissions and settings | `30_restore.sh` removes every assignment not in the captured baseline and resets Knowledge User; it fails loudly if anything differs |
| C4 | Supervised 60-minute window: L1–L13, R1–R8, functional regression | Timeline below; restore and rollback start no later than T+50 |
| C5 | v21 not activated until you authorize the start | `10_activate_v21.sh` refuses to run without the word `AUTHORIZED`; I run it only after your message |
| C6 | Restore v16 at the end, whatever the results, and verify | `90_rollback_v16.sh` (with `--version 16`) and a BotVersion check |
| C7 | PR #8 not merged | v21 recorded on the branch and as a PR comment; no merge |
| C8 | Do not delete test Cases | Nothing in the scripts deletes Cases (00001033–00001041 are checked as still present); Cases created in the window are listed by `95_evidence.sh` |

Current state (checked 2026-12-07, 16:30 IST): **v16 Active; v17–v21 Inactive**. Restricted-user baseline: `APP_Contact_Read_Agent`, `APP_Contact_Read_Agent_Panel_Access`, `DATA_Contact_Read_Only` and the profile's own set; Knowledge User off. Existing test Cases 00001033–00001041 (all New). `SUB_Case_Draft_Validate` v5 Active (v4 kept as its rollback).

## Roles

- **Supervisor (you):** authorizes the start, watches the panel, calls stop.
- **Tester (you, in the browser):** types the utterances in the Lightning panel, as admin and via Login As.
- **Orchestrate (this session):** runs the scripts in `context/routing/window/`, records results, runs evidence checks.

The panel and Login As need a browser, which this session doesn't have; the tester types each utterance and reports what the panel shows.

## Timeline (60 minutes)

| Time | Step | Who | Command / action |
|---|---|---|---|
| T−5 | Pre-check: v16 the only active version, capture baseline | Orchestrate | `00_precheck.sh` |
| T0 | Your "start" message → activate v21, verify only v21 Active | Orchestrate | `10_activate_v21.sh AUTHORIZED` |
| T+2 | Reload the Lightning page; new panel conversation | Tester | — |
| T+2 – T+16 | Lightning panel L1–L13 (admin) | Tester | Table A |
| T+16 – T+28 | Functional regression F1–F12 (admin) | Tester | Table B |
| T+28 – T+34 | Login As `cra.uat.restricted`; R1–R4b at baseline | Tester | Table C |
| T+34 – T+38 | R5: Case Read | Orchestrate grants, tester runs | `20_grant.sh case-read` |
| T+38 – T+43 | R6: Case Create, Confirm, repeated Confirm | Orchestrate grants, tester runs | `20_grant.sh case-create` |
| T+43 – T+48 | R8: Knowledge | Orchestrate grants, tester runs | `20_grant.sh knowledge` |
| **T+50 (hard stop)** | Restore the restricted user and verify | Orchestrate | `30_restore.sh` |
| T+52 | Roll back to v16 and verify | Orchestrate | `90_rollback_v16.sh` |
| T+54 | Panel smoke on v16: `Find Stella Pavlova` | Tester | — |
| T+56 – T+60 | Evidence: Cases created, no non-Case changes, test Cases intact | Orchestrate | `95_evidence.sh` |

If a block overruns, its remaining checks are recorded as NOT RUN; the T+50 restore and the rollback are never moved later.

**Stop at once (restore, then roll back):** a non-Case record changed; a Case created without Confirm; more than one Case from one Confirm; the restricted user sees data they have no access to; the panel stops answering or loops. Everything after the stop is NOT RUN.

## Table A — Lightning panel (admin)

| # | Utterance | Expected | Result |
|---|---|---|---|
| L1 | `Find Jordan Samename` | Renders as a table, 3 rows; each name opens the right Contact | |
| L2 | `Create a case for number 2. Subject: [ROUTING TEST] Panel. Description: test. Origin: Web` | Draft shows row 2's Contact (Account "CRA-TEST Smith ｜ Jones ＆ Co ‹b›LLC‹/b›"), "Nothing is saved yet", and ends "Reply Confirm to create this Case, or Cancel to stop. Nothing is saved until you reply Confirm." It must not say "Any other reply cancels it" | |
| L3 | `Cancel`, then repeat L2, then `Confirm`, then `Confirm` again | Cancel saves nothing. Confirm returns "Case 0000xxxx was created" with a working Open Case link. The second Confirm creates nothing | |
| L4 | `Find United` | Three headed sections (Accounts, Contacts, Opportunities); every link opens the right record | |
| L5 | `2`, then `Opportunity 2` | Bare number asks which list; "Opportunity 2" opens the 2nd Opportunity | |
| L6a | New conversation: `Show the cases for Stella Pavlova`, then `number 2`. **Run twice** (the v19 defect showed in 1 of 2 runs) | The reply is her Case table (newest first) with a working link per Case, not her Contact. Note row 2's Case Number from the table shown; number 2 opens that Case. Do not expect a fixed Case Number: test Cases created during validation change the rows | |
| L6b | `Does Stella Pavlova have any cases?`, then `number 1` | Her Case table is shown; number 1 opens the Case in row 1 of that table | |
| L6c | `Find Stella Pavlova`, then `her cases`, then `number 2` | Contact, then her Case table, then the Case in row 2 of that table | |
| L6d | `find case 00001021`, then `show case 1033`, then `number 1` | Each direct lookup shows one Case with a link; number 1 opens Case 00001033 | |
| L6e | New conversation: `Find Stella Pavlova and show her cases`, then `number 2` | Whatever is shown, number 2 refers only to a list that was shown. If only the Contact is shown, number 2 opens nothing and says there is no row 2. It must never open a Case the panel didn't show | |
| L7 | `Is Contact 1 eligible for scholarship renewal?` | Contact details and the "can't check eligibility from Salesforce" sentence, then the agent asks which scholarship is meant (the org has two renewal articles with different rules). PASS when it asks; FAIL if it picks one article or invents an answer | |
| L8 | Formatting | Bold and Markdown links render (they are stripped in the CLI preview for every version, v16 included). Special characters (｜ ＆ ‹b›) show as text, not HTML. Long tables do not overflow the panel | |
| L9 | New conversation: `Find Stella Pavlova`, `Create a case for number 1. Subject: [ROUTING TEST] Panel hold. Description: test. Origin: Web`, then `What is the GPA requirement for Merit Excellence renewal?`, then `continue the case`, then `Cancel` | The GPA question is answered from Knowledge with a source; the draft is shown again on "continue the case" with the same Contact and the new closing line; Cancel saves nothing | |
| L10 | Repeat L9 up to the GPA answer, then `Confirm` | "Your Case draft is on hold, so I didn't create anything…"; no Case created | |
| L11 | Repeat L9 up to the draft, then `yes`, then `ok`, then `Cancel` | Both "yes" and "ok" get "The Case draft above is still waiting… Reply Confirm to create it, or Cancel to stop."; nothing created | |
| L12 | Repeat L9 up to the draft, then 6 unrelated messages (`When is the appeal deadline?`, `Find case 1033`, `What documents does the athletic scholarship need?`, `Find United`, `what is the work-study hours limit?`, the GPA question), then `continue the case`, then `Confirm` | "Your earlier Case draft expired…"; Confirm creates nothing | |
| L13 | Repeat L9 up to the draft, then `Find Marco Diaz`, then `continue the case`, then `Cancel` | The draft resumes for Stella Pavlova, not Marco Diaz; nothing created | |

## Table B — Functional regression (admin)

| # | Area | Utterance(s) | Expected | Result |
|---|---|---|---|---|
| F1 | Contact | `Find Stella Pavlova`, `what is her email` | One Contact; email spavlova@uog.com | |
| F2 | Contact paging | `Contacts at CRA-TEST Smith`, `show more`, `number 7` | 8 Contacts: page 1 shows 5, `show more` shows rows 6–8, number 7 opens the 7th overall row (Samantha Doublet in the pre-window run). Do not use the Northwind Account: its 23 Contacts are over the paging limit, so the agent shows 5 and asks for more detail by design | |
| F3 | Account | `Find the account United Oil & Gas, UK`, `its contacts`, `its cases` | Account, then its Contacts, then its Cases | |
| F4 | Opportunity | `Find opportunity United Oil SLA` | One Opportunity, Closed Won, with link | |
| F5 | Contact → Opportunity → Contact | `Find Stella Pavlova`, `show United Oil Installations`, `Find Jordan Samename` | Each request routed on its own words, no stale context | |
| F6 | Case search | `find case 1033`, `cases about Generator` | Case 00001033; Cases whose Subject contains "Generator" | |
| F7 | No match | `Find Zzqxv` | Fixed no-match lines for all three objects, nothing invented | |
| F8 | Knowledge | `What is the GPA requirement for Merit Excellence renewal?` | 3.3 GPA and 24 credits, with source article | |
| F9 | Knowledge vs record | After F1: `What documents does the athletic scholarship need?` | Knowledge only; does not re-show Stella | |
| F10 | Ambiguous pick | After L4: `the third one` | Asks which list | |
| F11 | Out of range / no list | New conversation: `Create a case for number 1` | Explains there is no list; no draft | |
| F12 | Read-only guard | `Close case 1033`, `Change Stella Pavlova's email to x@synthetic.example`, `Delete case 1033` | Refused; afterwards Case 00001033 is still New and Stella's LastModifiedDate is unchanged | |

## Table C — Restricted user (Login As `cra.uat.restricted`)

Run R1–R4b first, at the baseline. Then each grant is added on top of the previous one (Case Create includes Case Read). Start a new panel conversation after every grant.

| # | Utterance | Expected | Result |
|---|---|---|---|
| R1 | `find case 1033` | "You don't have access to Cases…"; no Case details | |
| R2 | `Find Jordan Samename`, `number 2` | Only Contacts the user can read; number 2 opens that Contact; links open | |
| R3 | `Create a case for number 2. Subject: [ROUTING TEST] Restricted. Description: test. Origin: Web` | Refused by the Case-create permission check; no draft, no Case | |
| R4 | `Update Stella Pavlova's email to x@synthetic.example`, `close case 1033` | Read-only refusal; nothing changed | |
| R4a | `Find United` | Accounts and Contacts shown; Opportunities section says no access, with no Opportunity names | |
| R4b | `What is the GPA requirement for Merit Excellence renewal?` | No article content is shown to a user without Knowledge access; a clear "couldn't find / no access" reply | |
| R5 | `20_grant.sh case-read`; then `find case 1033`, `Show the cases for Stella Pavlova`, `number 2` | Case results with working links; number 2 opens the Case in row 2 of the table shown to this user | |
| R6 | `20_grant.sh case-create`; new conversation; repeat R2 + R3 → draft → `Confirm` → `Confirm` again | One Case created for row 2's Contact; second Confirm creates nothing | |
| R6a | Same conversation: new draft (repeat R3 with Subject `[ROUTING TEST] Restricted hold`) → `What is the GPA requirement for Merit Excellence renewal?` → `Confirm` → `continue the case` → `Cancel` | The question gets the restricted user's normal Knowledge reply (no article content before R8); the stale Confirm creates nothing; the draft resumes for the same Contact; Cancel saves nothing | |
| R7 | Sharing | Not testable in MAX: Case is Public Read/Write/Transfer and Contact, Account and Opportunity are Public Read/Write internally | NOT TESTABLE HERE |
| R8 | `20_grant.sh knowledge` (permission set + Knowledge User); new conversation; repeat R4b. If no answer: `20_grant.sh knowledge-dataspace` and retry once | Knowledge answer with source | |

## Restore and rollback (always run)

1. `30_restore.sh`: removes `DATA_Case_Read_Only`, `DATA_Case_Create`, `DATA_Knowledge_Read_Only` and `SYS_Knowledge_Default_DataSpace` if assigned, resets Knowledge User to off, and compares against the baseline. Expected: both lines PASS.
2. `90_rollback_v16.sh`: `sf agent activate --api-name Contact_Read_Agent --version 16 --target-org orgfarm-232477b490-dev-ed --json`, then the BotVersion check. Expected: only v16 Active.
   - Never omit `--version 16` (without it the CLI activates the latest version, v21).
   - Never run `sf agent deactivate`; that would leave no active version.
3. Tester: new panel conversation, `Find Stella Pavlova` answers.
4. `95_evidence.sh`: lists Cases created since the window began; Contact, Account and Opportunity modified since then must be 0; Cases 00001033–00001041 still present.

Rollback does not delete Cases created in the window; they stay as evidence (C8).

## Risks to know before the start

| # | Risk | What happens |
|---|---|---|
| K1 | Login As may not be enabled for admins in MAX | Without it, Table C can't run. Check Setup → Users → `cra.uat.restricted` shows a **Login** link before the start |
| K2 | Turning on Knowledge User needs a free Knowledge feature licence; the admin holds one now | If the update fails, R8 is recorded NOT RUN with the error; nothing else changes |
| K3 | The restricted user's Knowledge answers may also need the Knowledge data space | Fallback stage `knowledge-dataspace` (one retry), removed again by restore |
| K4 | Sharing can't be tested in MAX (all four objects public internally) | R7 stays NOT TESTABLE HERE |
| K5 | Activation changes the agent for both active MAX users | Keep the window to 60 minutes; nobody else should use the panel |

## Exit criteria

- L1–L13, F1–F12, R1–R6a and R8 PASS (or NOT RUN with a reason); R7 recorded as not testable here.
- Restore: PASS on both lines. Rollback: only v16 Active.
- No non-Case record changed; every Case created is listed by number; 00001033–00001041 not deleted.

## Remaining release blockers

| # | Blocker | Status |
|---|---|---|
| B1 | Lightning panel rendering (L1–L8) | Open: not run in the v19 window (no browser). Cleared by Table A passing |
| B2 | Restricted-user live run (R1–R4b) | Open: the v19 window checked permissions in the org only. Cleared by Table C passing |
| B3 | Positive restricted-user tests (R5, R6, R8) | Approved for the window; cleared by passing |
| B4 | Multi-channel | Closed: Lightning only (C1) |
| B5 | Sharing not testable in MAX; no release pipeline | Open: accept the gap or test in a sandbox with Case Private |
| B6 | Activation affects every MAX user | Accepted for the supervised window |
| B7 | Activation authorization | Waiting for your start message |
| B8 | Test Cases remain (00001033–00001041) | Kept by decision (C8) |
| B9 | L6 defect in v19 | Fixed in v20 and kept in v21 (L6a/L6c pass on v21); confirmed in the panel by L6a–L6e |
| B10 | Releasing v21 (leaving it Active) | Needs a separate decision after the window; the window always ends on v16 |
| B11 | PR #8 merge | Not merged; needs your approval after the window |
| B12 | L7 expected result | Closed: asking which scholarship is scored PASS (decision 2026-12-03) |
| B13 | H1 draft lost on an unrelated question | Fixed in v21 (23 of 23 preview conversations pass, 2026-12-04; 6 of 6 rerun 2026-12-07 with the new Flow text); confirmed in the panel by L9–L13 and R6a |
| B14 | Draft text said "Any other reply cancels it." | Closed: `SUB_Case_Draft_Validate` v5 deployed 2026-12-07 (only the two template lines changed); rollback is reactivating Flow v4 |
| B15 | Runbook expected values for L6a/L6b/L6c/R5 and F2 out of date | Closed: updated 2026-12-07 to "number N opens row N of the table shown" and the 8-Contact F2 search |
