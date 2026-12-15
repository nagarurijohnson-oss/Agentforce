# Contact_Read_Agent v24: Phase B window (prepared 2026-12-14)

**Org:** MAX (`orgfarm-232477b490-dev-ed`) · **Status:** prepared; not started. Checklist B1–B14 is unchanged from `2026-12-11-v24-phase-b-preparation.md` section 6.

## 1. Pre-window state check (read-only, 2026-12-14 ~07:30 UTC)

The 12-11 window did **not** close safely: the agent version was left on v24.

| Item | Expected | Found | Result |
|---|---|---|---|
| Active version | v21 only | **v24 Active, v21 Inactive** (both last modified 2026-12-11 14:22:31 UTC) | **FAIL** |
| Restricted-user assignments | 5 baseline Ids | same 5 Ids | PASS |
| `DATA_Knowledge_Read_Only` assignees | 0 | 0 | PASS |
| Knowledge User | false | false (user last modified 12-11 11:01:49) | PASS |
| Live trace flags | 0 | 0 live; expired flag `7tfjV000001OKufQAG` remains (created 12-11 14:22:14 by the admin, 150 min, expired 16:52:12) | PASS (record should be deleted) |
| Business records changed since 12-11 11:00 | 0 | 0 in Case, Contact, Account, Opportunity, Lead, Task, Knowledge__kav; Cases 43 | PASS |
| v24 use since activation | none expected | 0 v24 sessions and 0 agent events since 12-11 11:00 | PASS |
| Restricted-user sign-ins since 12-11 09:34 | — | **none** | explains the failed C0 |
| Setup Audit Trail since 12-11 11:00 | — | Salesforce automatic jobs only (autoproc, permission set group recalculation); no agent or user changes logged | PASS |

**Reading:** a later window opened at ~14:22 UTC on 12-11 (150-minute trace, then v24 activated). The tester never signed in as `cra.uat.restricted`, so C0 could not pass, no grant was made and nothing ran on v24. The end-of-window rollback to v21 was not run. Which session ran it is not recorded in memory. No data or permission exposure resulted: no one chatted with v24.

## 2. Kit changes (2026-12-14)

- `27_session_check.sh <since UTC> [version]` (read-only): restricted-user sign-ins, sessions on the version and their chatting user, verdict NEW SESSION / no new session (exit 3) / other user (exit 3). Tested against 12-11 (found A1 and Phase A sessions, user `005jV000003sYUP`) and against today (no session, exit 3).
- **Superseded later on 2026-12-14** by the message-level rewrite: see `2026-12-14-v24-harness-hardening.md`. Steps 3 and 5 below are updated to it.
- `05_trace_on.sh AUTHORIZED [minutes]`: trace length is now an argument (default 90). Phase B uses 150.
- `WasSessionEngaged` is not reliable: the Phase A session shows false with 14 messages. Identity comes from `ConversationDefinitionEventLog.User`.
- **Corrected later on 2026-12-14 (pre-grant checkpoint):** identity no longer depends on `ConversationDefinitionEventLog.User`, which MAX fills on at most one row per conversation (none on a welcome-only one). Identity now comes from the sign-in record plus a typed probe. `WasSessionEngaged = true` was briefly required by the checkpoint.
- **Corrected 2026-12-15:** `WasSessionEngaged` is a **diagnostic warning only** (`WARNING (diagnostic): W1 ...`), never a pass condition, in 27 PROBE, 99 and the grant guard. MAX left it false for 2h+ on the genuine 14 Dec v21 probe. Engagement is proven by the probe's linked EngagedSession event. See `2026-12-14-v24-harness-hardening.md` section 7.

## 3. Window sequence (revised 2026-12-14, late: mandatory message checkpoint on v21, then v24, before the grant)

`export STATE=<session working folder>/window-phaseB-state` before every script. The probe text is exactly `find Stella Pavlova` (a read-only Contact search). The tester types it exactly as written, as the first message of a new conversation.

1. `00_precheck.sh` — requires v21 the only Active version; so if v24 is still Active, first `90_rollback_v21.sh` (restores the expected starting point).
2. **M21: message verification on v21, before any org change.**
   - The tester closes all browser windows, opens a new private window and signs in directly as `cra.uat.restricted` (no Login As). They post the sign-in time `T0`.
   - The tester opens the agent panel, clicks New conversation and types the probe.
   - The operator runs `27_session_check.sh T0 21 PROBE`. It must print `VERDICT: MESSAGE VERIFIED on v21`, which writes `state/checkpoint_v21.ok`.
   - `WARNING (diagnostic): W1 WasSessionEngaged=False`: record it in the evidence and carry on. It does not block M21 or M24.
   - `C4 NO ENGAGEDSESSION`: the probe is not linked to its conversation's EngagedSession event. Stop.
   - `C3 WELCOME ONLY` or `PROMPT NOT FOUND`: what the tester typed did not reach MAX. Stop.
3. **G1:** `05_trace_on.sh AUTHORIZED 150`, then `10_activate_v24.sh AUTHORIZED`.
4. **M24: message verification on v24, before the grant.**
   - The tester closes all browser windows, opens a new private window, signs in directly again and posts `T1`. `T1` must be after activation.
   - The tester clicks New conversation and types the probe.
   - The operator runs `27_session_check.sh T1 24 PROBE`. It must print `VERDICT: MESSAGE VERIFIED on v24`, which also requires a live trace flag and writes `state/checkpoint_v24.ok`.
   - Any other verdict means stop: `90_rollback_v21.sh`, `97_trace_off.sh`. No grant.
   - The old C0 welcome check (`27_session_check.sh <time>`) no longer counts on its own. Today's night window passed it on a welcome-only conversation that never recorded a message.
5. **Grant:** `20_grant_knowledge.sh PHASE_B_APPROVED`.
   - The script itself refuses unless both checkpoint files exist, v21 was verified before activation and the v24 window starts after activation, and v24 is the only Active version.
   - Then `25_phase_b_gate.sh` must pass. The tester reloads the page so the session picks up the new access, and the operator confirms a new session.
6. **Every test, B1–B14** (no shared pair; B13/B14 too):
   - The tester clicks New conversation and posts the time. The operator runs `27_session_check.sh <click>` and waits for `NEW SESSION` (escalation: button → reload → fresh private window; record the level used).
   - The tester types the prompt. The operator runs `27_session_check.sh <click> 24 <test>` and requires `INDEPENDENT SESSION`. Exit 4 `REUSED SESSION` means the test does not count: repeat it in a new conversation. `PROMPT NOT FOUND - WELCOME ONLY` means the message did not reach MAX: stop and investigate before continuing.
   - After B1, run `99_phase_check.sh B "" B1`. At the end, `99_phase_check.sh B "" B1-B14` must exit 0. 1 = security FAIL: stop and roll back. 4 = a reused conversation. 3 = evidence gap, including `no-trace-flag`.
7. Always at the end, or at once on a security failure: `30_restore.sh`, `90_rollback_v21.sh`, `97_trace_off.sh`, `95_evidence.sh`. Delete `state/checkpoint_v*.ok` so the next window starts from M21. Confirm v21 is the only Active version before declaring the window closed.

Debug logs are secondary evidence: they show which Flows ran. Whether a test counted is decided only from the conversation event log and the session row.

Generated by Revecast Orchestrate
