
## 2026-12-03 — v19 window preparation (approved with conditions)
- [x] Re-verify v16 Active / v19 Inactive; capture restricted-user baseline (read-only dry run)
- [x] Window scripts 00/10/20/30/90/95 (activation guarded by AUTHORIZED)
- [x] Runbook D02 + repo copy; decisions entry
- [x] Push to feature/cra-routing-context; PR #8 title/description updated to v19 (not merged)
- [ ] Window: awaits explicit start authorization

## H1 fix (2026-12-04)
- [x] Root cause from pw_H1/H1b/H1c and v16_H1 traces
- [x] Agent Script change (hold/resume/expiry/bare-yes/Knowledge store/change guard)
- [x] 3 test rounds; round 3 all PASS
- [x] Publish v21 Inactive; v16 Active
- [x] Commit + push evidence (198557e)
### Review
H1 fixed in v21 (Inactive). Open: Flow draft text "Any other reply cancels it", panel/restricted-user window, activation and merge approvals.

## 2026-12-07 — v21 draft text
- [x] SUB_Case_Draft_Validate v5: 2 template lines changed, validated (121 tests) and deployed, verified by diff
- [x] 7 targeted preview runs PASS; Case 00001041; 0 non-Case changes
- [x] v21 runbook + 10_activate_v21.sh; commit adefa38 pushed; PR #8 comment

## 2026-12-07 pre-window docs
- [x] Runbook L6a/L6b/L6c/R5 row-based expectations, F2 8-Contact search
- [x] D08 + runbook committed and pushed (16176d1)
- [x] PR #8 updated for v21, not merged
- [x] v16 Active, v21 Inactive verified
