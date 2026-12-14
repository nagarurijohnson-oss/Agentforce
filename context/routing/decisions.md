
## 2026-12-11 — Phase A (A2–A15) on v24: PASS with deviation
- Gate `99_phase_check.sh A "" A2-A15` showed EVIDENCE OK for all 14 tests and no security failure; tester confirmed every reply matched.
- Accepted deviation (decided by Nagaruri Johnson): the panel's New conversation reused session 5CBjV000002mN61WAE, so A2–A15 shared one conversation. Recorded PASS against per-message debug-log evidence.
- Phase B still requires separate authorization of the temporary Knowledge grant.

- 2026-12-11 (window 4 close): Nagaruri Johnson chose to close the window after Phase A instead of starting Phase B with ~30 minutes of trace left. Rolled back to v21 (`--version 21`), permission baseline restored and verified, trace removed, 0 records changed. Phase B runs in a fresh window after the panel "New conversation" problem is addressed, so hidden-category tests B4–B6 cannot be influenced by earlier answers in a shared chat.

- 2026-12-14 (Phase B windows closed): the 11 Dec window ended with C0 failed (no restricted-user sign-in); the 14 Dec window passed C0 and applied G2 but sent no B-test prompt. Both were rolled back by a later session, not by their operator; the 14 Dec close-out ran at 09:06 UTC and the baseline was re-verified at 11:34 UTC (v21 only Active, 5 assignments, Knowledge User off, 0 trace flags on the test user, 43 Cases, no business-record changes). Result recorded: **Phase B NOT EXECUTED (0/14)**. A next window needs fresh authorization and a named operator responsible for rollback; G3 not requested; PR #8 and PR #9 stay unmerged.
