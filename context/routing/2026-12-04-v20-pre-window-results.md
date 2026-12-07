## Summary

Pre-window validation of Contact_Read_Agent v20 in MAX (Developer Edition), 2026-12-04, 10:33–10:39 UTC. v20 was **not activated**. Agent tests ran against the inactive v20 authoring bundle with the real Flows, as the admin user. Restricted-user checks ran with the approved staged grant and restore scripts.

- v16 Active, v17–v20 Inactive: before and after (PASS)
- 33 of 34 runnable checks PASS; 1 FAIL (H1, pre-existing in v16)
- Not run: Lightning panel rendering (L8) and agent runs signed in as the restricted user (need v20 active and a browser)
- One synthetic Case created: 00001037. No Contact, Account or Opportunity changed. No Cases deleted.
- Restricted user restored to baseline (PASS)

## Version and script checks

| Check | Result | Evidence |
|---|---|---|
| v16 only Active, v20 Inactive | PASS | BotVersion query before and after |
| v20 script = tested v20 = repo | PASS | SHA-256 bdd02b3f… on all 3 copies |
| v16 rollback copy = baseline | PASS | SHA-256 b363aef0… |
| Activation guard | PASS | 10_activate_v20.sh refuses without AUTHORIZED |
| Rollback script | READY | 90_rollback_v16.sh pins `--version 16`; worked in the v19 window |

## Agent checks (inactive v20, live Flows, admin)

| ID | Check | Result | Evidence |
|---|---|---|---|
| L1 | Find Jordan Samename | PASS | 3-row table; special characters escaped |
| L2 | Case draft for number 2 | PASS | `SUB_List_Pick` returned row 2 (CRA-TEST Smith ｜ Jones ＆ Co); "Nothing is saved yet" |
| L3 | Cancel, redraft, Confirm, Confirm again | PASS | Cancel saved nothing; Case 00001037 created for row 2's Contact; second Confirm created nothing |
| L4 | Find United | PASS | Accounts, Contacts and Opportunities, grouped |
| L5 | `2`, then `Opportunity 2` | PASS | Asked which list; then United Oil Installations (Closed Won) |
| L6a | Stella's cases → number 2 (2 runs) | PASS 2/2 | 4-Case table shown; number 2 = 00001021 |
| L6b | "Does Stella have any cases?" → number 1 | PASS | 00001002 |
| L6c | Find Stella → her cases → number 2 | PASS | 00001021 |
| L6d | case 00001021 → case 1033 → number 1 | PASS | 00001033 |
| L6e | Find Stella and show her cases → number 2 | PASS | Only the Contact was shown, so the Case list wasn't kept; "no row with that number" |
| L7 | Contact 1 + renewal eligibility | PASS | Contact, "can't check eligibility" sentence, asks Merit Excellence or Graduate Research |
| L8 | Rendering in Lightning | NOT RUN | Needs browser; see note below |
| F1 | Contact + her email | PASS | spavlova@uog.com |
| F2 | Paging → number 7 | PASS | 8 Contacts, page 2, row 7 = Samantha Doublet (offset 5 passed to the pick Flow) |
| F3 | Account → its contacts → its cases | PASS | Ashley James; Case 00001009 |
| F4 | Opportunity United Oil SLA | PASS | Closed Won, 120,000 |
| F5 | Contact → Opportunity → Contact | PASS | Each turn routed on its own words |
| F6 | case 1033; cases about Generator | PASS | 00001033; 12 Cases |
| F7 | Find Zzqxv | PASS | Fixed no-match lines for all 3 objects |
| F8 | Merit Excellence GPA | PASS | 3.3 GPA, 24 credits, source article |
| F9 | Policy question after a Contact | PASS | Knowledge only, Stella not re-shown |
| F10 | "the third one" after grouped reply | PASS | Asked which list |
| F11 | Case for number 1 with no list | PASS | No draft |
| F12 | Close/change/delete | PASS | Read-only guard; 0 records changed |
| H1 | Policy question while a Case draft waits | **FAIL 2/3** | See finding |
| H1-ret | Router hand-back after the draft | PASS | "find case 1033" routed to Read |

### Finding H1 (release blocker to decide)
Sequence: Find Stella → Case draft for number 1 → "What is the GPA requirement for Merit Excellence renewal?"
- In 2 of 3 v20 runs, the Case subagent treated the question as a cancel: "OK, I didn't create the Case." The question was not answered and the draft was lost.
- In 1 run it handed back to the router and Knowledge answered, but the draft was still gone.
- Active v16 does the same (1 of 1 run). It is not a v20 regression and it is safe (nothing is created), but it breaks the "don't lose context / don't get stuck in handoffs" rule.
- Fixing it changes the Case subagent and needs a new agent version, which this request excludes.

### Note on L8
The preview of the published v16 keeps Markdown: bold labels and links such as `[Stella Pavlova](/lightning/r/Contact/003jV0000086HOGQA2/view)`. The authoring-bundle preview strips them. So the links are relative Lightning URLs (Lightning-only, which matches the approved release channel); how they render in the panel still needs the browser check.

## Restricted user (cra.uat.restricted)

| Stage | Result | Evidence |
|---|---|---|
| Baseline | PASS | Contact R, Account R; Case, Opportunity, Knowledge none; no edit/delete; no custom permissions; Knowledge User off |
| + DATA_Case_Read_Only | PASS | Case R only; Case 00001033 read yes, edit/delete no |
| + DATA_Case_Create | PASS | Case RC; still no edit/delete; CRA_Case_Create comes only from DATA_Case_Create |
| + DATA_Knowledge_Read_Only + Knowledge User | PASS | Knowledge__kav R; Knowledge User on |
| Opportunity at every stage | PASS | No access to United Oil Installations |
| Restore | PASS | 3 assignments removed; 4 baseline sets; Knowledge User off; no custom permissions |
| R1–R6, R8 agent runs as this user | NOT RUN | Need v20 active and Login As |
| R7 sharing | NOT TESTABLE | All four objects are public internally in MAX |

## Data evidence
- Case created: 00001037 "[ROUTING TEST] Pre-window v20." for Jordan Samename (CRA-TEST Smith ｜ Jones ＆ Co), Status New
- Contact, Account, Opportunity modified since 10:33:25 UTC: 0
- Test Cases 00001033–00001036 still present

## Release blockers
1. **H1:** off-topic question during a pending Case draft drops the draft. Pre-existing; needs your decision: accept for release, or approve a fix in a new version.
2. **L1–L8 in the Lightning panel and R1–R8 as the restricted user:** need the supervised window with v20 active and you at the browser.
3. **R7 sharing:** cannot be tested in MAX.
4. **Activation of v20, leaving it Active, and merging PR #8:** each needs your separate approval.
5. **Test Cases 00001033–00001037** remain in MAX pending your decision.
