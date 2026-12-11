## v24 A1-only diagnostic window — procedure and readiness (2026-12-11)

Status: **ready, not started.** Starting the window needs separate authorization. Prepared read-only against MAX
(`orgfarm-232477b490-dev-ed`); no org change was made while preparing it.

### Baseline at preparation (verified by query, 2026-12-11 ~09:00 UTC)

| Check | Result |
|---|---|
| Active versions of Contact_Read_Agent | [21] only (`0X9jV000001DzwLSAS`, last changed 08:35:49 UTC rollback) |
| v24 (`0X9jV000001EEP7SAO`) | Inactive |
| cra.uat.restricted permission sets | 5: profile set, APP_Contact_Read_Agent, APP_Contact_Read_Agent_Panel_Access, DATA_Contact_Read_Only, EinsteinGPTPromptTemplateUser; none changed after 2026-12-07 |
| Knowledge User | off; user record last changed 2026-12-07 |
| Live trace flags on the user | 0 (one expired 2026-12-07) |
| Cases | 43 |

### How to tell the restricted user's session from an admin session

Verified 2026-12-11 from the org's own records:

- `ConversationDefinitionSession` has one row per agent conversation, and `ConversationDefinitionId` points to the **BotVersion** the conversation runs on.
- Its `CreatedById` is **not** the chatting user. All 1,452 sessions in MAX (since 2026-09-28) carry `005jV000001T0CCQA0`, the Platform Integration User (`cloud@…`). That includes the 2026-12-07 sessions where cra.uat.restricted demonstrably ran tests.
- The chatting user is `ConversationDefinitionEventLog.User` (15-character Id) on the session's ContextSetup row:
  - `005jV000003sYUP` = cra.uat.restricted
  - `005jV000001p8m9` = the admin (johnsteve…)
  - checked against all 20 sessions that carry a user Id, including the 12-07 window.
- The same event log records each typed message (`InputMessage`, "User response: '…'"). It does **not** record agent actions or Flow runs, so the debug log is still the evidence of execution.

**Correction to the previous run's report:** the 08:14 v24 conversation started at **08:14:15** UTC (its record was written at 08:14:43). It was opened by the **admin `005jV000001p8m9`**, not by `005jV000001T0CCQA0`, which is the system account recorded on every session.

### Why window 2 had no restricted-user logs (verified)

- cra.uat.restricted signed in by browser at 06:39:45 UTC and opened one conversation at 06:40:09 on **v21**.
- It sent two messages in that conversation at 07:15:00 and 07:15:19 UTC: "Find all open opportunities this week." and "find Priya Synthwell". Both came before the trace and before v24 was activated at 07:21:59.
- No restricted-user message, and no new conversation, was recorded between v24 activation and the 07:54 rollback.
- So the Phase A tests were not entered into any conversation that MAX recorded during the window. An open conversation stays on the version it started with.

### Other runtime evidence checked

| Source | Usable for A1? |
|---|---|
| Debug log (trace flag on cra.uat.restricted) | **Yes**: proves the Flow ran as that user, with DML and error counts. 12-07 example: `07LjV0000040VEPUA2`, "SUB – Contact Search", DML 0, errors 0. |
| ConversationDefinitionSession | **Yes**: version per conversation. |
| ConversationDefinitionEventLog | **Yes**: chatting user and message text. No action steps. |
| LoginHistory / Setup Audit Trail | **Yes**: fresh sign-in, or Login As. |
| ConversationDefinitionSessionEngagement, ConversationApiLog | No: 0 rows in MAX. |
| `sf agent trace read` | No: reads traces of CLI preview sessions, not Lightning panel conversations. |
| Data Cloud agent session tracing | No: its table did not exist in MAX when checked in the previous run; not rechecked in this run. |

### Kit fixes in this commit

- `98_a1_check.sh` (new, read-only): computes the A1 verdict. It looks up version Ids by number, identifies the chatting user from the event log, and parses Flow labels correctly. The first draft kept only "SUB" from "SUB – Contact Search".
- `common.sh`: every script now runs from the repository root, because `sf agent activate` fails outside an SFDX project. The previous window record said this was fixed, but the fix was never committed.
- `common.sh` also adds the `KIT` path and an `STATE` export note. The baseline was lost in both earlier windows because `state/` is gitignored and does not survive a continuation run.
- `20_grant_knowledge.sh`: calls `stagecheck.sh` by its absolute kit path.
- `97_trace_off.sh`: deletes any live trace flag on the restricted user if the state file is missing. The baseline has none live, so only the window's trace is affected.

Dry runs of `98_a1_check.sh` (read-only):
- Today's state: correctly FAILs. v21 is Active, the 06:40 conversation is on v21, the 08:14 conversation is an admin's, and there is no log.
- 2026-12-07 with v21 as the candidate: correctly identifies the restricted user's conversations and finds the restricted-user Contact Search log with DML 0.

### A1 procedure

Operator (Orchestrate), after authorization, from any folder:

```bash
export STATE=/tmp/agentforce_build-e4a294a9-d58f-4763-8375-44191fcd233a/work/window-v24-state   # survives a continuation run
K=<repo>/context/routing/window-v24
$K/00_precheck.sh                 # read-only; saves the permission baseline to $STATE
$K/05_trace_on.sh AUTHORIZED      # 90-minute USER_DEBUG trace on cra.uat.restricted
$K/10_activate_v24.sh AUTHORIZED  # sf agent activate --api-name Contact_Read_Agent --version 24 --target-org orgfarm-232477b490-dev-ed
```

Tester, only after the operator says v24 is Active:

1. Close every open MAX tab. Open a **new private/incognito window**, so no old panel conversation or cache carries over.
2. Sign in as `cra.uat.restricted` with its own credentials (not Login As, so LoginHistory shows a fresh sign-in).
3. Open the agent panel and start a **New conversation**. Do not reuse any existing conversation.
4. Type exactly: `Find Stella Pavlova`
5. Report the reply. Type nothing else until the gate result is back.

Expected reply: exactly one Contact, Stella Pavlova, United Oil & Gas Corp., with a working record link. No Opportunity, Case or Knowledge content, and no Case confirmation prompt.

Evidence (operator, read-only):

```bash
$K/98_a1_check.sh        # window start defaults to $STATE/v24_activated_utc
```

A1 passes only if **all** of these hold:
- Active is [24];
- exactly one conversation since activation is on v24 and its only user is cra.uat.restricted, with message "Find Stella Pavlova";
- a fresh browser sign-in by that user;
- at least one restricted-user debug log running "SUB – Contact Search" with DML 0 and errors 0;
- no restricted-user log with DML;
- Cases are 43, with none modified.

Any FAIL, or a reply that differs, means rollback.

### Rollback (always, whatever the result, unless permanent release is separately approved)

```bash
$K/90_rollback_v21.sh    # sf agent activate --api-name Contact_Read_Agent --version 21 --target-org orgfarm-232477b490-dev-ed
$K/97_trace_off.sh       # deletes the window trace; reports live trace flags (expect 0)
$K/95_evidence.sh        # Cases, record changes, permission sets, Setup Audit Trail
```

- `--version 21` is explicit: without it, the command activates the newest version.
- `sf agent deactivate` is never used, because it would leave no Active version.
- If the rollback fails twice, activate v21 in Setup → Agentforce Agents → Contact_Read_Agent → v21.
- Permissions are not touched in an A1-only window, so `30_restore.sh` is not needed. The end check compares permissions against the saved baseline.

Generated by Revecast Orchestrate
