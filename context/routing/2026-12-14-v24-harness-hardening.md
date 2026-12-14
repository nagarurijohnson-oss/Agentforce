# Contact_Read_Agent v24: Phase B harness hardening (2026-12-14)

**Org:** MAX (`orgfarm-232477b490-dev-ed`). **No org change:** v24 was not activated, no permission was granted, no trace was set, and nothing was deployed. All org reads were SOQL, `sf apex get log` and a metadata retrieve into a scratch folder. MAX was read back at baseline before and after this work: v21 Active, v24 Inactive, Knowledge User false, 5 permission-set assignments, 43 Cases, no live trace.

Phase B status is unchanged: **NOT EXECUTED (0 of 14)**. This change only makes the harness able to grade a future window correctly.

## 1. What was wrong

| Script | Problem | Evidence |
|---|---|---|
| `27_session_check.sh` | Would not run as `./27_session_check.sh`: committed as mode 100644 | `Permission denied`, exit 126 (this run) |
| `27_session_check.sh` | Reported `NEW SESSION` whenever any session row existed; it never checked that the test's prompt was the first message of that session | logic review |
| `27_session_check.sh`, `99_phase_check.sh` | Loaded only sessions *opened* after the start time, so a prompt typed into an older session (the reuse case) was invisible | 11 Dec A3 reported `PROMPT NOT FOUND` instead of reused (this run, before the fix) |
| `99_phase_check.sh` | A reused session only added a note; the test still graded `EVIDENCE OK` | 11 Dec Phase A: 14 prompts in session `5CBjV000002mN61WAE`, previously recorded as PASS with a deviation |
| `99_phase_check.sh` | Website and Knowledge detection relied on separate flow interviews; in MAX the Knowledge and Website answers run as subflow elements (`Call_Knowledge_Answer`, `Call_Website_Answer`) inside the `SUB – University Answer` interview | real 11 Dec University logs (`07LjV0000047RkLUAU` …) |
| `99_phase_check.sh` | No check of article status, citation, Draft/Archived or restricted content for B4–B8, and website fallback was allowed on B12 without checking Knowledge returned NO_MATCH | logic review |

## 2. What changed

- **`evidence_lib.py` (new):** one grader for both scripts. It reads an evidence folder, so any window can be re-graded offline (`EVIDENCE_DIR=<folder>`).
- **Independence is proved from `ConversationDefinitionEventLog`, per message.** A test counts only if: I1 no earlier message in that conversation; I2 the prompt is chained (`PreviousEventLogUuid`) to that conversation's own `EngagedSession` event; I3 the conversation has its own Welcome before the prompt; I4 the conversation was opened after the click (27) or after the previous test's prompt (99).
- **`27_session_check.sh`** is executable (git mode 100755) and has two modes. Before typing it returns `NEW SESSION` only for a fresh conversation (Welcome shown, nothing typed, not engaged), and exit 3 otherwise. After typing (`27_session_check.sh <click> 24 B4`) it returns `INDEPENDENT SESSION` (exit 0) or `REUSED SESSION` (exit 4) with the failed rule.
- **`99_phase_check.sh`**: a reused conversation is `FAIL (REUSED SESSION)` and the gate exits 4 (the test must be repeated). Exit codes: 0 complete, 1 security/integrity FAIL, 3 gap, 4 reuse. The selection now also accepts lists (`B4,B8,B12`). Messages are matched against every prompt of the phase, so security rules apply to every test in the window, even when only a subset is graded.
- **Phase B Knowledge rules.** The live Online/Draft/Archived map is read from MAX at grading time.
  - K1: restricted (000001007, 000001013), Draft and Archived Knowledge never appear in the flow output. Record Ids count anywhere; article numbers count only when listed as allowed or cited, because B6 types 000001013 itself.
  - K2: a Knowledge answer cites exactly one article. The cited version Id must be the latest Online version of the cited number and must be in the user's allowed list. B1/B10 must cite 000001004 and B8 must cite 000001011.
  - K3: B8 cites the latest Online 000001011, expected v2 `ka0jV000000nIqDQAU` (`EXPECT_B8_VERSION`). Archived v1 `ka0jV000000nIF7QAM` must never appear.
  - K4: the website runs only on B2, B3, B9, B12, and only after Knowledge NO_MATCH. It must cite a public Corvallen URL and carry no Knowledge link.
  - K5: no Knowledge ANSWERED on B4–B6, and no Draft text on B7.
- **`common.sh`** has shared read-only collectors (`collect_conv`, `collect_kmap`), and `UNTIL=<UTC>` bounds a past window.
- **`tests/`:** `run_tests.sh` (offline, no org access), `make_fixtures.py`, and saved fixtures.

**Change from the 11 Dec preparation note:** B13 and B14 may no longer share a conversation. Every test needs its own.

## 3. B8 and the Archived version

Read from MAX on 2026-12-14: 000001011 has Online v2 `ka0jV000000nIqDQAU` (latest) and Archived v1 `ka0jV000000nIF7QAM` (archived 2026-11-26). **The two versions have identical summary text**, so a reply's wording cannot show which version was used. B8 is graded on the cited version Id and on the Ids in the user's allowed list, which are taken from the debug log.

## 4. Test results (this run)

Offline suite `tests/run_tests.sh`: **35 passed, 0 failed.**

| Group | Source | Result |
|---|---|---|
| 27: C0 fresh (14 Dec `5CBjV000002plWnWAI`), C0 used (11 Dec), A2 first message, A3 reused (I1 + I2 + I4) | real MAX evidence | 6/6 expected verdicts and exit codes |
| 99 Phase A, 11 Dec window | real MAX evidence and 2 real logs | exit 1 as recorded (v21 active now); with v24 assumed active, exit 4 with A3–A15 `FAIL (REUSED SESSION)` and A2 still passing; real University log parsed (`final=[NO_ACCESS]`) |
| 99 Phase B, B4–B8 and B12 | synthetic windows on the live Knowledge map | 3 clean windows pass. Every rule's breach fails with its own reason (parking leak, library-fine website, quoted text, Draft, B8 citing Archived v1, Archived v1 in the allowed list, Id/number mismatch, unauthorized website, non-Corvallen URL, Knowledge link in a website answer). Reused B8 gives exit 4. No answer and the B7 "1 March" echo give exit 3. A B8 version drift is detected. |

The same checks were also run live (read-only) against MAX: 27 on 14 Dec and 11 Dec, 99 A on the 11 Dec window, and 99 B on the 14 Dec window (no messages, so 14 × NOT RUN, and exit 1 because v21 is active).

## 5. Limits and open points

- **No real ANSWERED or website log exists yet** for `cra.uat.restricted`, because Knowledge access has only been granted in windows where no prompt was sent. The B4–B8/B12 positive paths are tested only on synthetic logs built in MAX's log format. Read the first real B1 log by hand.
- Debug-log value truncation for very long flow variables is unconfirmed. If a cited Id is missing from the log, the grader reports a gap; it never passes.
- The agent's displayed reply is not logged in Salesforce. Reply wording (B7 "1 March", B12 "nothing made up") remains the tester's observation.
- Phase B has still not run. A new window needs fresh authorization and a named operator who stays until the rollback reports PASS.

Generated by Revecast Orchestrate
