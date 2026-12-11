# v24 supervised Lightning window 2 — aborted (2026-12-11)

## Timeline (UTC)
- 07:21 precheck passed; baseline matched 2026-12-07 (5 permission sets, Knowledge User off, 43 Cases).
- 07:21 trace flag 7tfjV000001OK1pQAG on cra.uat.restricted; v24 activated with `--version 24` (read back Active).
- Tester reported "All 15 matched expected" for Phase A.
- Evidence check: cra.uat.restricted produced 0 debug logs after v24 went Active, so the panel runs could not be
  tied to v24 or to the restricted user. Phase A was NOT recorded as passed; Phase B grant was NOT made.
- 07:54 tester chose Abort. v21 re-activated with `--version 21`; trace flag deleted.

## End-state verification (queried 07:55 UTC)
| Check | Result |
|---|---|
| Active versions | [21] only |
| v24 status | Inactive |
| Live trace flags on restricted user | 0 |
| Restricted user permission sets | same 5 as baseline, none modified since window |
| Knowledge User | false; User unchanged since 2026-12-07 |
| Cases | 43; 0 created or changed |
| Contact/Account/Opportunity/Lead/Task/Knowledge changes since 07:21 | 0 |
| Setup Audit Trail since 07:21 | 0 entries |
| Restricted-user debug logs since 07:21 | 0 |

Restore script not run: the gitignored state baseline did not carry into this run, and no grant was made;
live permissions were compared against the 2026-12-07 baseline and matched exactly.

## Phase results
Phase A: unrecorded (tester report not corroborated by logs). Phase B: not run.

## Remaining blockers
1. Restricted-user Phase A and Phase B panel tests against v24 — need a new window where the first test's
   debug log is confirmed (as cra.uat.restricted, after activation) before the rest proceed.
2. Likely causes of 0 logs to check next window (unconfirmed): panel session opened before v24 activation
   (stale agent session), tests run as the admin not via Login As, or panel served by cache.
   Check by running A1 and querying ApexLog for LogUserId=005jV000003sYUPQA2 before continuing.
3. v24 activation needs separate approval.
