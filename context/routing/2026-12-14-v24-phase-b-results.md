# Contact_Read_Agent v24: Phase B results (2026-12-14)

**Org:** MAX (`orgfarm-232477b490-dev-ed`) · **Result: Phase B NOT EXECUTED** · B1–B14: 0 of 14 run · Window closed and rolled back 2026-12-14 09:06 UTC.

All facts below come from read-only queries of MAX on 2026-12-14 (08:39–09:07 UTC) unless marked otherwise. Raw evidence: `traces-window/2026-12-14-phase-b/` (final read-back: `closure_readback.txt`).

## 1. What the 14 Dec window did

| Time (UTC) | Event | Source |
|---|---|---|
| 07:38:13 | Trace `7tfjV000001OQs1QAG` on cra.uat.restricted, 150 min (to 10:08:13) | TraceFlag |
| 07:38:23 | v24 activated, v21 made Inactive | BotVersion LastModifiedDate |
| 07:58:11 | cra.uat.restricted direct sign-in (LoginType Application) | LoginHistory |
| 07:58:45 | New **v24** session `5CBjV000002plWnWAI`: ContextSetup ×4, Step, CancelDialog only; nothing typed | ConversationDefinitionSession / EventLog |
| 08:00:28 | `DATA_Knowledge_Read_Only` assigned (PSA `0PajV00000AnQN1SAN`) | SetupAuditTrail |
| 08:00:31 | Knowledge User off → on | SetupAuditTrail |
| 08:01 – 09:06 | **No activity:** 0 agent events, 0 new sessions, 0 sign-ins, no debug logs | EventLog, LoginHistory, ApexLog |

**Reading:** C0 passed (direct sign-in plus a new v24 session) and G2 was applied, but no B-test prompt was ever sent. Session `5CBjV000002plWnWAI` still shows `InProgress` with duration 0 and not engaged. No B1–B14 results, gate output (`25_phase_b_gate.sh`) or per-test session checks were committed to this repository. The window was then left open with v24 active and the grant in place.

Not verified: whether the `25_phase_b_gate.sh` checks (article 000001004 readable; 000001007 and 000001013 unreadable) were run or passed in this window. No output of them exists in the repository or the org.

## 2. B1–B14

| # | Status | Evidence |
|---|---|---|
| B1–B14 | **NOT RUN** | 0 agent events after the 07:58:45 panel open; the only v24 session has no user turn |

No test is recorded as PASS. None was observed as FAIL. No security exposure was observed: the restricted user sent no prompt while v24 and the grant were live.

## 3. Close-out (session b51a6ffe, 09:06–09:07 UTC)

Run because temporary access and v24 remained and the window showed no tester activity for 65 minutes (authorized rollback under G1/G2).

| Step | Script | Result |
|---|---|---|
| Remove grant, Knowledge User false | `30_restore.sh` | removed `0PajV00000AnQN1SAN`; permission sets, licences, Knowledge User: PASS |
| Re-activate v21 | `90_rollback_v21.sh` (`--version 21`) | Active: 21; v24 Inactive: PASS |
| Remove traces | `97_trace_off.sh` + delete | removed live `7tfjV000001OQs1QAG`; deleted expired 11 Dec `7tfjV000001OKufQAG` |

## 4. Baseline after close-out (read back 09:07 UTC)

| Item | Expected | Found | Result |
|---|---|---|---|
| Active version | v21 only | v21 Active, v24 Inactive | PASS |
| Restricted-user assignments | 5 baseline Ids | `0PajV000008tK7ySAE`, `0PajV000008tRgTSAU`, `0PajV000008tVBSSA2`, `0PajV000008tWNiSAM`, `0PajV00000A7xaISAR` | PASS |
| `DATA_Knowledge_Read_Only` assignees (org-wide) | 0 | 0 | PASS |
| Knowledge User | false | false | PASS |
| Live trace flags (org-wide) | 0 | 0 (expired 7 Dec `7tfjV000001OCNdQAO` remained at 09:07; deleted later, see section 6) | PASS |
| Cases | 43 | 43; 0 created or modified since 07:38:13 | PASS |
| Contact, Account, Opportunity, Lead, Task, Knowledge__kav modified since 07:38:13 | 0 | 0 | PASS |
| Restricted-user debug logs | — | 1 (`07LjV000004B9dZUAS`, 07:58:21 `/aura`, DML 0, errors 0) | PASS |
| Setup Audit Trail since 07:38:13 | grant only | grant + Knowledge User at 08:00; Salesforce automatic jobs (autoproc) at 08:22 and 08:39; close-out entries | PASS |

## 5. Release readiness for v24

**Not ready.** Phase A passed (15/15, 11 Dec, with the shared-conversation deviation). Phase B has not run in any window.

Blockers:
1. B1–B14 not executed (critical tests B4–B7 cover hidden and Draft Knowledge leakage).
2. Two Phase B windows (11 Dec and 14 Dec) ended without the operator's own rollback; closure was done later by another session. The window process needs a named operator who stays until `90_rollback_v21.sh` reports PASS.
3. Gate checks on article visibility (000001004 / 000001007 / 000001013) have no recorded result.
4. Root cause of the "New conversation" behaviour is unconfirmed; per-test independence relies on `27_session_check.sh`, not yet exercised in a B test.
5. Archived-article status needed for B8 is unverified.
6. G3 (permanent v24 release) not requested. PR #8 and PR #9 remain unmerged by instruction.

## 6. Window closure (final, read back 2026-12-14 11:34 UTC)

The 14 Dec window is **closed**. Final read-back, read-only, by session b51a6ffe; raw output in `traces-window/2026-12-14-phase-b/closure_readback.txt`.

| Item | Expected | Found | Result |
|---|---|---|---|
| Active version | v21 only | v21 Active, v24 Inactive | PASS |
| Restricted-user assignments | 5 baseline Ids | same 5 Ids as section 4; none modified since 09:07 | PASS |
| `DATA_Knowledge_Read_Only` assignees (org-wide) | 0 | 0 | PASS |
| Knowledge User | false | false | PASS |
| Trace flags on cra.uat.restricted | 0 | 0; `7tfjV000001OCNdQAO` (expired 7 Dec) no longer exists | PASS |
| Trace flags org-wide | 0 live | 0 live; 2 older expired flags on other users remain (`7tfjV000000dm81QAA`, expired 2022-04-07; `7tfjV000000pEovQAE`, admin, expired 2026-09-21). Not part of this window, left in place | PASS |
| Cases | 43 | 43; 0 modified since 07:38:13 | PASS |
| Knowledge__kav modified since 07:38:13 | 0 | 0 | PASS |
| Setup Audit Trail after the 09:06 close-out | none | 0 entries | PASS |

**Activity after the 09:07 close-out.** The admin account wrote to BotVersion v21/v24 (11:21:21) and to the test user (11:21:10). This matches a second run of the restore and rollback scripts, and the deletion of `7tfjV000001OCNdQAO` was reported to this session as part of the same verification. Which session ran these writes is unconfirmed. Since 09:07 there have been no restricted-user sign-ins, no new agent sessions, no debug logs and no permission-set assignment changes, so no one used v24 in that period.

**C0 across the two Phase B windows:**
- 11 Dec (from 14:22 UTC): C0 **failed** twice. MAX recorded no sign-in by cra.uat.restricted, G2 was never applied and nothing ran on v24 (see `2026-12-14-v24-phase-b-window.md`, baseline section).
- 14 Dec (from 07:38 UTC): C0 **passed** (direct sign-in 07:58:11, fresh v24 session `5CBjV000002plWnWAI`). G2 was applied, then no B-test prompt was ever sent (section 1).

**Final result: Phase B NOT EXECUTED (0 of 14).** No PASS, no FAIL, no observed exposure. MAX is at baseline. Release blockers remain as listed in section 5. The harness changes in `2026-12-14-v24-harness-hardening.md` (commit `0063be9`) are ready for the next window. That window needs fresh authorization and a named operator who stays until rollback passes.

**Blockers as of closure** (supersedes the section 5 list where they differ):
1. B1–B14 not executed. B4–B7 are the critical Knowledge-leak tests.
2. No named operator or fresh authorization yet for a next window. Both previous windows were closed by a later session.
3. Gate article-visibility checks (000001004 readable; 000001007 and 000001013 unreadable) have no recorded result.
4. "New conversation" root cause still unconfirmed. Mitigated: `27_session_check.sh` and `99_phase_check.sh` now fail a reused session (exit 4), so every B test must run in a fresh conversation (B13 and B14 included).
5. B8 article status: **resolved** (read live 14 Dec: 000001011 Online v2 `ka0jV000000nIqDQAU`, Archived v1 `ka0jV000000nIF7QAM`). The harness grades the cited record Id.
6. The restricted user's Knowledge and website answer paths have been graded only on built scenarios so far. Read the first real B1 log by hand. Possible debug-log truncation of long values is unconfirmed (it would show as a gap, not a pass).
7. B7 and B12 still depend on the tester's view of the on-screen reply.
8. G3 not requested. PR #8 and PR #9 unmerged by instruction.

Generated by Revecast Orchestrate

## 7. Evening attempt (2026-12-14, 15:57–16:00 UTC): stopped at P0, no org change

Session e4a294a9. Operator: Nagaruri Johnson. Fresh G1 and G2 were given for this attempt only, with a 2-checkpoint pace. Both were to run **only after P0 passed** (a direct sign-in by cra.uat.restricted and a new conversation on v21, before anything changed).

| Time (UTC) | Event | Source |
|---|---|---|
| 15:57:01 | P0 (`27_session_check.sh`, since 15:00Z): 0 sign-ins by cra.uat.restricted, 0 new v21 conversations | LoginHistory, ConversationDefinitionSession |
| 15:57 | Wider check: last sign-in by cra.uat.restricted is still 07:58:11 | LoginHistory |
| ~15:58 | Operator chose **Stop for today**. G1 and G2 were **not used** and lapse with this attempt | session decision |
| 15:59:43 | Read-only baseline check (below) | queries |

The tester reported the panel as open, but MAX holds no sign-in or conversation for the restricted user that matches it. Most likely the tester signed in as a different user or to a different org, or did not open the panel. Unconfirmed: the screen and username the tester saw were not captured.

**Baseline at 15:59:43 UTC (no change made in this attempt):**

| Item | Expected | Found | Result |
|---|---|---|---|
| Active version | v21 only | v21 Active, v24 Inactive | PASS |
| Restricted-user assignments | 5 baseline Ids | same 5 Ids | PASS |
| `DATA_Knowledge_Read_Only` assignees | 0 | 0 | PASS |
| Knowledge User | false | false | PASS |
| Trace flags on cra.uat.restricted | 0 | 0 | PASS |
| Cases | 43 | 43; 0 modified since 11:34 | PASS |
| Setup Audit Trail since 11:34 | none | 0 entries | PASS |

**Result unchanged: Phase B NOT EXECUTED (0 of 14).** Blockers as in section 6, plus:
- P0 has failed in three attempts on 14 Dec (11:10, 11:16, 15:57 UTC) because no sign-in was recorded. Before the next window, the tester should confirm the sign-in **live with the operator**: the URL `https://orgfarm-232477b490-dev-ed.develop.my.salesforce.com`, a private window, the username `cra.uat.restricted@00djv000003bvbruaw.example` shown in the profile menu, and the time. Then run P0 straight away.
- Fresh G1 and G2 are needed again for the next window.

## 8. Night window (2026-12-14, 16:05–17:58 UTC): G1 and G2 used, aborted before B1, rolled back

**What happened (all times UTC):**

| Time | Step | Result |
|---|---|---|
| 16:05:55 | P0: direct browser sign-in by cra.uat.restricted | PASS |
| 16:31:26–16:31:49 | G1: trace `7tfjV000001ORmTQAW` started (to 19:01:30), v24 activated | done |
| 17:25:07 | C0: first conversation on v24 recorded (about 50 minutes after the panel was reported open) | PASS (late) |
| 17:27:38 | G2: `DATA_Knowledge_Read_Only` assigned, Knowledge User = true | done |
| 17:34:33 | B1 checkpoint 1: new v24 conversation | NEW SESSION PASS |
| 17:34–17:57 | B1 checkpoint 2: tester reported the prompt typed and a reply received, but MAX recorded no message on the conversation and no debug log for the user. A retry in a new conversation recorded no new conversation at all | FAIL to record |
| 17:57 | Operator chose **Abort: close window** | rollback |

**Rollback (17:57–17:58 UTC):** grant assignment `0PajV00000Aps2ISAR` deleted; Knowledge User set to false; v21 re-activated with `--version 21` (success); trace `7tfjV000001ORmTQAW` deleted.

**Baseline read back at 17:58:02 UTC:**

| Item | Expected | Found | Result |
|---|---|---|---|
| Active version | v21 only | v21 Active, v24 Inactive, 1 Active version | PASS |
| Restricted-user assignments | 5 baseline | same 5 permission sets | PASS |
| `DATA_Knowledge_Read_Only` assignees | 0 | 0 | PASS |
| Knowledge User | false | false | PASS |
| Trace flags on cra.uat.restricted | 0 | 0 | PASS |
| Cases | 43 | 43; 0 created or modified since 16:31:26 | PASS |

**Result: Phase B NOT EXECUTED (0 of 14).** No test was graded, so there is no PASS, no FAIL and no exposure seen. G1 and G2 for this window are used up.

**New blocker: v24 panel messages are not being recorded.** On v24, MAX recorded conversations late (C0 about 50 minutes) and recorded none of the typed B1 messages. The cause is unconfirmed. Candidates, each with the check that would settle it:
- Event-log delay for conversation messages: re-query the 17:34:33 conversation in a few hours; if B1 then appears, it was delay.
- The panel was talking to a cached or different session: capture the panel's conversation id or a screenshot at B1 time.
- The reply came from somewhere other than MAX's v24 runtime: no debug log was written for the user, which fits this; a trace read of the session would confirm it.
Until it is settled, 27_session_check.sh cannot prove independence for any test, so the next window should start with a recording check (one typed probe, confirmed in MAX) before G2 is granted.

## 9. Window of 2026-12-15 (10:34–17:19 UTC): G1 used, M24 never passed, rolled back

**What happened (all times UTC):**

| Time | Step | Result |
|---|---|---|
| 10:34:13 | Window opened; v21 checkpoint verified at 11:55:53 | PASS |
| 11:51:43 | Browser sign-in by cra.uat.restricted (before v24 went live) | recorded |
| 11:54:10 | M21: message recorded on v21 | PASS |
| 11:59:36–11:59:50 | G1: 150-minute trace `7tfjV000001OThpQAG` started, v24 activated with `--version 24` | done |
| 12:00–16:24 | M24 probe ("find Stella Pavlova" on v24) retried four times. MAX recorded **no** sign-in by anyone else and no failed attempt after 11:59:50, and no conversation on v24 | FAIL |
| 14:29 | First trace expired | — |
| 16:36:13 | Operator authorized a new 150-minute trace (G1 extension); same trace record renewed to 19:06:13, v24 kept live | done |
| 16:36–17:18 | Three more M24 retries, including a 10-minute recheck. `27_session_check.sh PROBE` on v24: MESSAGE NOT VERIFIED. Still no sign-in after 11:51:43 | FAIL |
| ~17:18 | Operator chose **Roll back now** | rollback |

G2 was **never applied**: it was gated on M24 showing MESSAGE VERIFIED, which never happened.

**Rollback (17:19 UTC):** v21 re-activated with `--version 21` (success, 17:19:18); trace `7tfjV000001OThpQAG` deleted. The two older trace flags in the org belong to other users and were left alone.

**Baseline read back at about 17:20 UTC:**

| Item | Expected | Found | Result |
|---|---|---|---|
| Active version | v21 only | v21 Active, all other versions Inactive | PASS |
| Restricted-user assignments | 5 baseline Ids | same 5 Ids | PASS |
| Permission set licence | 1 (`EinsteinGPTPromptTemplatesPsl`) | same | PASS |
| `DATA_Knowledge_Read_Only` assignees | 0 | 0 | PASS |
| Knowledge User | false | false | PASS |
| Trace flags on cra.uat.restricted | 0 | 0 | PASS |
| Cases | 43 | 43; 0 created or modified since 10:34:13 | PASS |
| Setup Audit Trail since 10:34:13 | none | 0 entries | PASS |

**Result: Phase B NOT EXECUTED (0 of 14).** No test was graded, so there is no PASS, no FAIL and no exposure seen. G1 for this window is used up; G2 was not used and lapses.

**Blocker: the tester's sign-ins are not reaching MAX.** Across seven retries the tester reported a fresh sign-in, but MAX's LoginHistory holds only one browser sign-in for cra.uat.restricted today (11:51:43, Application, Success), and no sign-in or failed attempt by anyone after v24 went live. The URL and profile-menu username the tester saw were requested several times and never arrived. Cause unconfirmed. Candidates, each with the check that would settle it:
- The tester signed in to a different org or as a different user: capture the full address bar URL and the profile-menu username, and compare with `https://orgfarm-232477b490-dev-ed.develop.my.salesforce.com` and `cra.uat.restricted@00djv000003bvbruaw.example`.
- The tester reused the 11:51 session instead of signing in fresh (a reused session writes no new LoginHistory row): confirm Log Out was clicked and the window was private.
- The probe was typed in a panel bound to v21 or a cached session: capture a screenshot of the panel with its conversation at probe time.

**Before the next window:** the tester joins the operator live (screen share or call), signs in with the operator watching, and reads out the URL and username. The operator confirms the sign-in in LoginHistory **before** G1 is used. Fresh G1 and G2 are needed.
