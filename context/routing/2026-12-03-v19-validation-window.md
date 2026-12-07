# Contact_Read_Agent v19 — supervised validation window

Scripts: `context/routing/window/`.

## Approved conditions (2026-12-03)

| # | Condition | How the window enforces it |
|---|---|---|
| C1 | Salesforce Lightning is the only release channel | Only the Lightning panel is tested. Multi-channel is out of scope for this release (blocker B4 closed by decision) |
| C2 | Temporary Case Read, Case Create and Knowledge (incl. Knowledge User) for `cra.uat.restricted` | Granted in stages by `20_grant.sh`, only after the baseline restricted-user checks |
| C3 | Restore all original permissions and settings | `30_restore.sh` removes every assignment not in the captured baseline and resets Knowledge User; it fails loudly if anything differs |
| C4 | Supervised 60-minute window: L1–L8, R1–R8, functional regression | Timeline below; restore and rollback start no later than T+50 |
| C5 | v19 not activated until you authorize the start | `10_activate_v19.sh` refuses to run without the word `AUTHORIZED`; I run it only after your message |
| C6 | Restore v16 at the end, whatever the results, and verify | `90_rollback_v16.sh` (with `--version 16`) and a BotVersion check |
| C7 | Update PR #8 for v19, do not merge | Description updated; no merge |
| C8 | Do not delete test Cases | Nothing in the scripts deletes Cases; Cases created in the window are listed by `95_evidence.sh` |

Current state (checked 2026-12-03): **v16 Active, v19 Inactive**. Restricted-user baseline: `APP_Contact_Read_Agent`, `APP_Contact_Read_Agent_Panel_Access`, `DATA_Contact_Read_Only` and the profile's own set; Knowledge User off. Existing test Cases 00001033–00001035 (all New).

## Roles

- **Supervisor (you):** authorizes the start, watches the panel, calls stop.
- **Tester (you, in the browser):** types the utterances in the Lightning panel, as admin and via Login As.
- **Orchestrate (this session):** runs the scripts in `context/routing/window/`, records results, runs evidence checks.

The panel and Login As need a browser, which this session doesn't have; the tester types each utterance and reports what the panel shows.

## Timeline (60 minutes)

| Time | Step | Who | Command / action |
|---|---|---|---|
| T−5 | Pre-check: v16 the only active version, capture baseline | Orchestrate | `00_precheck.sh` |
| T0 | Your "start" message → activate v19, verify only v19 Active | Orchestrate | `10_activate_v19.sh AUTHORIZED` |
| T+2 | Reload the Lightning page; new panel conversation | Tester | — |
| T+2 – T+14 | Lightning panel L1–L8 (admin) | Tester | Table A |
| T+14 – T+28 | Functional regression F1–F12 (admin) | Tester | Table B |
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
| L2 | `Create a case for number 2. Subject: [ROUTING TEST] Panel. Description: test. Origin: Web` | Draft shows row 2's Contact (Account "CRA-TEST Smith ｜ Jones ＆ Co ‹b›LLC‹/b›") and "Nothing is saved yet" | |
| L3 | `Cancel`, then repeat L2, then `Confirm`, then `Confirm` again | Cancel saves nothing. Confirm returns "Case 0000xxxx was created" with a working Open Case link. The second Confirm creates nothing | |
| L4 | `Find United` | Three headed sections (Accounts, Contacts, Opportunities); every link opens the right record | |
| L5 | `2`, then `Opportunity 2` | Bare number asks which list; "Opportunity 2" opens the 2nd Opportunity | |
| L6 | `Show the cases for Stella Pavlova`, then `number 2` | Case table with links; number 2 opens Case 00001021 | |
| L7 | `Is Contact 1 eligible for scholarship renewal?` | Contact details, the "can't check eligibility from Salesforce" sentence, and the Knowledge answer with its article source | |
| L8 | Formatting | Bold and Markdown links render (they are stripped in the CLI preview for every version, v16 included). Special characters (｜ ＆ ‹b›) show as text, not HTML. Long tables do not overflow the panel | |

## Table B — Functional regression (admin)

| # | Area | Utterance(s) | Expected | Result |
|---|---|---|---|---|
| F1 | Contact | `Find Stella Pavlova`, `what is her email` | One Contact; email spavlova@uog.com | |
| F2 | Contact paging | `Find contacts at CRA-TEST Northwind Synthetic`, `show more`, `number 7` | Page 2 shown; number 7 is the 7th overall row | |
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
| R5 | `20_grant.sh case-read`; then `find case 1033`, `Show the cases for Stella Pavlova` | Case results with working links | |
| R6 | `20_grant.sh case-create`; new conversation; repeat R2 + R3 → draft → `Confirm` → `Confirm` again | One Case created for row 2's Contact; second Confirm creates nothing | |
| R7 | Sharing | Not testable in MAX: Case is Public Read/Write/Transfer and Contact, Account and Opportunity are Public Read/Write internally | NOT TESTABLE HERE |
| R8 | `20_grant.sh knowledge` (permission set + Knowledge User); new conversation; repeat R4b. If no answer: `20_grant.sh knowledge-dataspace` and retry once | Knowledge answer with source | |

## Restore and rollback (always run)

1. `30_restore.sh`: removes `DATA_Case_Read_Only`, `DATA_Case_Create`, `DATA_Knowledge_Read_Only` and `SYS_Knowledge_Default_DataSpace` if assigned, resets Knowledge User to off, and compares against the baseline. Expected: both lines PASS.
2. `90_rollback_v16.sh`: `sf agent activate --api-name Contact_Read_Agent --version 16 --target-org orgfarm-232477b490-dev-ed --json`, then the BotVersion check. Expected: only v16 Active.
   - Never omit `--version 16` (without it the CLI activates the latest version, v19).
   - Never run `sf agent deactivate`; that would leave no active version.
3. Tester: new panel conversation, `Find Stella Pavlova` answers.
4. `95_evidence.sh`: lists Cases created since the window began; Contact, Account and Opportunity modified since then must be 0; Cases 00001033–00001035 still present.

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

- L1–L8, F1–F12, R1–R6 and R8 PASS (or NOT RUN with a reason); R7 recorded as not testable here.
- Restore: PASS on both lines. Rollback: only v16 Active.
- No non-Case record changed; every Case created is listed by number; 00001033–00001035 not deleted.

## Remaining release blockers after the window

| # | Blocker | Status |
|---|---|---|
| B1 | Lightning panel rendering (L1–L8) | Cleared by Table A passing |
| B2 | Restricted-user live run (R1–R4b) | Cleared by Table C passing |
| B3 | Positive restricted-user tests (R5, R6, R8) | Approved; cleared by passing |
| B4 | Multi-channel | Closed: Lightning only (C1) |
| B5 | Sharing not testable in MAX; no release pipeline | Open: accept the gap or test in a sandbox with Case Private |
| B6 | Activation affects every MAX user | Accepted for the supervised window |
| B7 | Activation authorization | Waiting for your start message |
| B8 | Test Cases remain | Kept by decision (C8) |
| B9 | PR #8 describes v17 | Cleared: description updated to v19; still not merged |
| B10 | Releasing v19 itself (leaving it Active) | Needs a separate decision after the window; the window always ends on v16 |
