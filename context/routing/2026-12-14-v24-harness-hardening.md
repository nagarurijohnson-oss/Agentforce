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

## 6. Pre-Knowledge-grant message checkpoint (added 2026-12-14, late)

**Why:** in the night window (results record section 8), C0 passed on a conversation that showed only the Welcome. The typed B1 messages were never recorded, and the window got as far as granting Knowledge before anyone noticed. A Welcome proves the panel opened, not that messages reach MAX.

**Reconciled with 0063be9:** the independence rules (I1–I4), reuse = exit 4, offline `EVIDENCE_DIR` grading and the shared collectors are reused unchanged. What is new:

| Change | Where |
|---|---|
| `27_session_check.sh <since> <version> PROBE`: C1 direct sign-in since `<since>` and no Login As; C2 probe recorded on the expected version (else WRONG VERSION); C3 exact InputMessage that is the conversation's first message (WELCOME ONLY, PROMPT NOT FOUND, PROMPT MISMATCH, REUSED named separately); C4 chained EngagedSession (`WasSessionEngaged` diagnostic only since 2026-12-15, section 7); C5 a trace flag covering the probe (required on v24; `REQUIRE_TRACE` overrides). A pass writes `state/checkpoint_v<N>.ok` (live runs only) | `27_session_check.sh`, `evidence_lib.py checkpoint` |
| `20_grant_knowledge.sh` refuses without the v21 result (before activation) and the v24 result (window after activation) and v24 the only Active version | `20_grant_knowledge.sh` |
| `ConversationDefinitionEventLog.User` is no longer required. A User value naming someone else still stops the run (exit 3, `foreign-conversation`). An empty value is ignored | `evidence_lib.py` (99 identity, checkpoint) |
| 99 collects trace flags; a window with no covering flag is an evidence gap (`no-trace-flag`, exit 3). Debug logs remain secondary | `common.sh collect_trace`, `99_phase_check.sh`, `evidence_lib.py` |
| C0 verdict states that a Welcome does not prove messages are recorded; per-test PROMPT NOT FOUND lists welcome-only conversations | `evidence_lib.py` |

**Verified from MAX this session (read-only queries, 2026-12-14 ~18:30 UTC):**
- `EventLog.User` is filled on only one context-setup row after a message, and on no row of a welcome-only conversation. `CreatedById` on every event is the integration user (`005jV000001T0CCQA0`), so it cannot attribute either. The session row holds no user field.
- The v24 conversations at 17:25:07, 17:33:57 and 17:34:33 hold Welcome and context setup only: no InputMessage, no EngagedSession, `WasSessionEngaged = false`.
- The v21 probe at 16:06:34 (`find Stella Pavlova`, conversation `5CBjV000002pzt7WAA`) has an InputMessage chained to its EngagedSession, yet the session row still reads `WasSessionEngaged = false` (status InProgress) more than two hours later. In MAX overall, 505 Ended and 19 InProgress sessions read true, and 938 InProgress read false.
- **Consequence:** with `WasSessionEngaged` required, as instructed, today's genuine v21 probe does **not** pass the checkpoint. Unconfirmed: whether the flag is set later, or only for some channels or session ends. Evidence so far: the counts above. Would be confirmed by re-reading `5CBjV000002pzt7WAA` later, and by the flag on the next M21 probe. If the flag never turns true on a live probe, M21 cannot pass, and the window stops safely before any org change.

**New fixtures (real, read-only, captured with `UNTIL`):**
- `real-1214-v21-probe`: 16:00–16:30, the v21 P0 probe.
- `real-1214-v24-welcome-only`: 16:00–17:58, the night window's 3 welcome-only v24 conversations plus the v21 probe.

Edits of them (`tests/mutate.py`) cover each rule. Trace `7tfjV000001ORmTQAW` (16:31:26–19:01:30) was deleted at rollback, so it is absent from the capture. One variant puts it back from the results record, to show welcome-only is rejected on its own.

**Suite:** `tests/run_tests.sh` 64 of 64 (35 from 0063be9 + 29 new). The grant guard was tested on a temporary copy with every org-changing line replaced by an echo: 7 of 7 paths behave as designed.

## 7. Correction 2026-12-15: `WasSessionEngaged` is diagnostic only

**Why:** section 6 found that the genuine v21 probe (`5CBjV000002pzt7WAA`) has its InputMessage linked to its EngagedSession event, yet its session row read `WasSessionEngaged = false` for more than two hours. With the flag mandatory, M21 could not pass on a valid probe.

**Change:** `evidence_lib.py checkpoint` no longer fails on the flag. When it is not true, the run prints `WARNING (diagnostic): W1 WasSessionEngaged=<value> ...` and the verdict line records the value. Nothing else moved. These checks are still mandatory:
- C1: a fresh direct sign-in by cra.uat.restricted, with no Login As.
- C2: the expected agent version.
- C3: the exact InputMessage as the first message of a conversation opened after the sign-in. A reused conversation exits 4.
- C4: the linked EngagedSession event.
- C5: a trace flag covering the probe on v24.

`99_phase_check.sh` and `20_grant_knowledge.sh` never read the flag. The grant guard depends only on both checkpoint files, so it inherits the change. Their headers now say so.

**Regression:** the real v21 probe, unedited (flag false), now gives `MESSAGE VERIFIED on v21` with the W1 warning. The three real welcome-only v24 conversations are still rejected, both as they are and with the flag forced true. A probe with the flag false but no EngagedSession event is still rejected (C4).

**Suite:** `tests/run_tests.sh` 73 of 73. The one case that expected the old flag failure was replaced by 10 cases: 3 on the unedited real v21 probe (verified, warned, no flag failure), 5 with the flag false plus one broken rule each (no EngagedSession, reused, no sign-in, v24 without trace, v24 with trace), and 2 on the real welcome-only conversations with the flag forced true. The grant guard script changed only by a comment.

Generated by Revecast Orchestrate
