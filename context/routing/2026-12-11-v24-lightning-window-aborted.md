# v24 supervised Lightning window — 2026-12-11 (ABORTED, no tests run)

Org: MAX (orgfarm-232477b490-dev-ed). Authorized by Nagaruri Johnson for Phase A and Phase B. Aborted by the same person before any Phase A result was reported.

## Timeline (UTC)
| Time | Step | Evidence |
|---|---|---|
| 05:50 | Precheck: v21 sole Active, v24 Inactive, restricted user's permissions = 2026-12-07 baseline, 43 Cases | 00_precheck.sh, exit 0 |
| 05:50 | Debug trace 7tfjV000001OJlhQAG created on cra.uat.restricted | TraceFlag query |
| 05:50 | v24 activated with `--version 24` | BotVersion read-back |
| — | Phase A test list (A1–A15) handed to the tester | — |
| ~06:16 | Tester chose **Abort: restore and roll back** | session record |
| 06:17 | Trace flag 7tfjV000001OJlhQAG deleted | Tooling query returns 0 rows |
| 06:17 | v21 re-activated with `--version 21` (first attempt failed: CLI was run outside an SFDX project; retried from the project, success) | `{"success": true, "version": 21}` |

## Test results
**None.** No Lightning panel result was observed or reported for any Phase A test, and Phase B (the temporary Knowledge grant) never started. No test is recorded as PASS or FAIL. The restricted user generated 0 debug logs during the window.

## End-of-window verification (06:18 UTC, all queried)
| Check | Result |
|---|---|
| Active versions | [21] only; v24 Inactive |
| Live trace flags on cra.uat.restricted | 0 |
| Permission sets | APP_Contact_Read_Agent, APP_Contact_Read_Agent_Panel_Access, DATA_Contact_Read_Only, EinsteinGPTPromptTemplateUser + profile set — matches 2026-12-07 baseline; all assignments dated before the window |
| Knowledge User | false; User last modified 2026-12-07 |
| Permission set licences changed since 05:45 | 0 |
| Cases | 43 (unchanged) |
| Case / Contact / Account / Opportunity / Lead / Task / Knowledge versions modified since 05:45 | 0 each |
| Setup Audit Trail since 05:45 | 0 entries |

## Restore step
`30_restore.sh` was not run. Its saved baseline (`state/`, gitignored) did not carry over to the run that handled the abort. Phase B never ran, so no permission had been granted; the live permission state was compared with the documented 2026-12-07 baseline instead and matched exactly. Nothing needed removing.

## Kit fix for the next window
Run `sf agent activate` from inside the SFDX project (repo root). Keep the `state/` folder somewhere that survives between runs, or re-run `00_precheck.sh` at the start of any run that continues a window.

## Release blockers (unchanged)
1. Restricted-user Lightning panel tests (Phase A and Phase B) not yet run against v24.
2. Activation of v24 needs separate approval.
