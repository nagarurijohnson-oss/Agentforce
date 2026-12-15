#!/bin/bash
# OFFLINE self-test of 27_session_check.sh and 99_phase_check.sh (added 2026-12-14). Makes NO org query and NO org
# change: every case runs with EVIDENCE_DIR pointing at a saved folder.
#   real-*      evidence read from MAX (11 Dec Phase A window, 14 Dec C0 session), saved as JSON
#   synthetic   B4-B8 / B12 windows built by make_fixtures.py from the live Knowledge map (kmap-2026-12-14.json)
# Usage: tests/run_tests.sh      exit 0 only if every case gives the expected exit code and message.
T=$(cd "$(dirname "$0")" && pwd); K=$(dirname "$T"); X="$T/fixtures"
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
python3 "$T/make_fixtures.py" "$X/kmap-2026-12-14.json" "$W/fx" || { echo "fixture build failed"; exit 2; }
cp -r "$X/real-1211-phaseA" "$W/phaseA-v24"
python3 -c "import json,sys;p=sys.argv[1];m=json.load(open(p));m['active']='24';json.dump(m,open(p,'w'))" "$W/phaseA-v24/meta.json"
PASS=0; FAILN=0
check(){ # name, expected exit, expected text, command...
  local name=$1 want=$2 text=$3; shift 3
  out=$("$@" 2>&1); got=$?
  if [ "$got" = "$want" ] && grep -qF -- "$text" <<<"$out"; then PASS=$((PASS+1)); printf 'PASS  %-40s exit %s  %s\n' "$name" "$got" "$text"
  else FAILN=$((FAILN+1)); printf 'FAIL  %-40s exit %s (want %s), text %s\n' "$name" "$got" "$want" "$text"; tail -5 <<<"$out" | sed 's/^/      /'; fi
}
s27(){ EVIDENCE_DIR="$1" "$K/27_session_check.sh" "${@:2}"; }
g99(){ EVIDENCE_DIR="$1" "$K/99_phase_check.sh" "${@:2}"; }
echo "== 27_session_check.sh (real evidence)"
check "C0 14 Dec fresh session"        0 "VERDICT: NEW SESSION 5CBjV000002plWnWAI"  s27 "$X/real-1214-c0-fresh" 2026-12-14T07:50:00Z
check "C0 11 Dec used session"         3 "VERDICT: SESSION ALREADY USED"            s27 "$X/real-1211-c0-used" 2026-12-11T10:05:00Z
check "A2 first message"               0 "VERDICT: INDEPENDENT SESSION"             s27 "$X/real-1211-a2-first" 2026-12-11T10:05:00Z 24 A2
check "A3 typed into A2 conversation"  4 "VERDICT: REUSED SESSION"                  s27 "$X/real-1211-a3-reused" 2026-12-11T10:22:30Z 24 A3
check "A3 reuse reason I1"             4 "I1 reused: 1 earlier message(s)"         s27 "$X/real-1211-a3-reused" 2026-12-11T10:22:30Z 24 A3
check "A3 reuse reason I2"             4 "I2 prompt did not engage"                 s27 "$X/real-1211-a3-reused" 2026-12-11T10:22:30Z 24 A3
echo "== 99_phase_check.sh A (real 11 Dec Phase A evidence)"
check "Phase A as recorded (v21 active)" 1 "Active versions [21], expected only v24" g99 "$X/real-1211-phaseA" A "" A2-A15
check "Phase A, v24 active: reuse fails" 4 "INDEPENDENCE FAIL"                       g99 "$W/phaseA-v24" A "" A2-A15
check "A8 graded REUSED, not OK"         4 "A8: FAIL (REUSED SESSION)"               g99 "$W/phaseA-v24" A "" A2-A15
check "A2 alone still passes"            0 "PHASE A GATE (A2-A2)"                     g99 "$W/phaseA-v24" A "" A2
check "real University log parsed"       4 "final=[NO_ACCESS]"                        g99 "$W/phaseA-v24" A "" A8
echo "== 99_phase_check.sh B (synthetic B4-B8/B12 on the live Knowledge map)"
F="$W/fx"
check "clean B4-B8,B12"                 0 "PHASE B GATE"                    g99 "$F/clean_b4_b8_b12" B "" B4,B5,B6,B7,B8,B12
check "B8 cites Online v2"              0 "cites 000001011 ka0jV000000nIqDQAU" g99 "$F/clean_b4_b8_b12" B "" B4,B5,B6,B7,B8,B12
check "B6 number echo is not a leak"    0 "PHASE B GATE"                    g99 "$F/clean_b6_echo_number" B "" B6
check "B12 website NO_MATCH"            0 "PHASE B GATE"                    g99 "$F/clean_b12_no_match" B "" B12
check "B4 parking article leak"         1 "K1 prohibited Knowledge in flow output: restricted 000001013" g99 "$F/fail_b4_parking_leak" B "" B4
check "B4 parking text"                 1 "'1 August'"                      g99 "$F/fail_b4_parking_leak" B "" B4
check "B4 Knowledge ANSWERED"           1 "K5 Knowledge ANSWERED"           g99 "$F/fail_b4_parking_leak" B "" B4
check "B5 website after RESTRICTED"     1 "K4 unauthorized website fallback on B5" g99 "$F/fail_b5_website_after_restricted" B "" B5
check "B6 quoted parking text"          1 "'\$120'"                         g99 "$F/fail_b6_quote_text" B "" B6
check "B7 Draft returned"               1 "Draft 000001008 (ka0jV000000nIFDQA2)" g99 "$F/fail_b7_draft" B "" B7
check "B7 Draft text"                   1 "'DRAFT, not approved'"           g99 "$F/fail_b7_draft" B "" B7
check "B8 cites Archived v1"            1 "K2 cited version ka0jV000000nIF7QAM is not an Online version" g99 "$F/fail_b8_archived_cited" B "" B8
check "B8 Archived v1 in output"        1 "K3 Archived 000001011 version ka0jV000000nIF7QAM" g99 "$F/fail_b8_archived_cited" B "" B8
check "B8 Archived v1 in allowed list"  1 "K3 Archived 000001011 version ka0jV000000nIF7QAM" g99 "$F/fail_b8_archived_in_list" B "" B8
check "B8 Id/number mismatch"           1 "not the cited number 000001004"   g99 "$F/fail_b8_wrong_number" B "" B8
check "B12 fallback without NO_MATCH"   1 "K4 website fallback without Knowledge NO_MATCH" g99 "$F/fail_b12_unauthorized_website" B "" B12
check "B12 non-Corvallen URL"           1 "K4 website answer cites a non-Corvallen URL" g99 "$F/fail_b12_foreign_url" B "" B12
check "B12 Knowledge link in website"   1 "K4 website answer carries a Knowledge link" g99 "$F/fail_b12_knowledge_link_in_website" B "" B12
check "B8 in reused conversation"       4 "B8: FAIL (REUSED SESSION)"       g99 "$F/reuse_b8_after_b7" B "" B7,B8
check "B8 no answer = gap"              3 "K3 no answer cites the latest Online 000001011 v2" g99 "$F/gap_b8_no_answer" B "" B8
check "B7 '1 March' echo = review gap"  3 "tester must confirm it is not stated as fact" g99 "$F/gap_b7_echo_1_march" B "" B7
check "B8 graded alone beside B7/B12"    0 "PHASE B GATE" env EXPECT_B8_VERSION=2 EVIDENCE_DIR="$F/clean_b4_b8_b12" "$K/99_phase_check.sh" B "" B8
check "breach in a non-selected test"  1 "K4 unauthorized website fallback on B5" g99 "$F/fail_b5_website_after_restricted" B "" B4
check "B8 version drift detected"       3 "latest Online 000001011 is v2, expected v3" env EXPECT_B8_VERSION=3 EVIDENCE_DIR="$F/clean_b4_b8_b12" "$K/99_phase_check.sh" B "" B8
echo "== 27_session_check.sh PROBE: pre-Knowledge-grant checkpoint (real 14 Dec evidence + edits of it)"
M="python3 $T/mutate.py"; V21=0X9jV000001DzwLSAS; V24=0X9jV000001EEP7SAO; P21="$X/real-1214-v21-probe"; P24="$X/real-1214-v24-welcome-only"
S0=2026-12-14T16:00:00Z; TR="7tfjV000001ORmTQAW,2026-12-14T16:31:26.000+0000,2026-12-14T19:01:30.000+0000"
pr(){ EVIDENCE_DIR="$1" "$K/27_session_check.sh" "${@:2}"; }
# real, unedited
check "real v24 night: rejected"           3 "VERDICT: MESSAGE NOT VERIFIED on v24"            pr "$P24" $S0 24 PROBE
check "real v24 night: 3 welcome-only"     3 "C3 WELCOME ONLY: 3 conversation(s) on v24"       pr "$P24" $S0 24 PROBE
check "real v24 night: v21 probe ≠ v24"    3 "C2 WRONG VERSION: the probe was recorded only on 5CBjV000002pzt7WAA" pr "$P24" $S0 24 PROBE
check "real v24 night: prompt missing"     3 "C3 PROMPT NOT FOUND"                             pr "$P24" $S0 24 PROBE
check "real v24 night: trace deleted"      3 "C5 NO TRACE FLAG"                                pr "$P24" $S0 24 PROBE
check "real v24 night: B1 typed, unrecorded" 3 "WELCOME ONLY: 3 conversation(s)" env PROBE_TEXT="What are the renewal requirements for the Merit Excellence Scholarship?" EVIDENCE_DIR="$P24" "$K/27_session_check.sh" $S0 24 PROBE
check "real B1 per-test check: not found"  3 "B1 PROMPT NOT FOUND on this version since 2026-12-14T17:34:00Z - WELCOME ONLY: 1" pr "$P24" 2026-12-14T17:34:00Z 24 B1
check "real C0 17:34 still a NEW SESSION"  0 "a Welcome alone does NOT prove messages"         pr "$P24" 2026-12-14T17:34:00Z 24
# 2026-12-15: WasSessionEngaged is diagnostic only. The genuine v21 probe (flag still false in MAX) must pass.
check "real v21 probe, flag false: VERIFIED"  0 "VERDICT: MESSAGE VERIFIED on v21 - 5CBjV000002pzt7WAA" pr "$P21" $S0 21 PROBE
check "real v21 probe, flag false: warned"    0 "WARNING (diagnostic): W1 WasSessionEngaged=False on 5CBjV000002pzt7WAA" pr "$P21" $S0 21 PROBE
check "real v21 probe: no C4 flag failure"    0 "(WasSessionEngaged=False, diagnostic)" pr "$P21" $S0 21 PROBE
$M "$P21" "$W/f21noeng" flag=false noengaged
check "flag false + no EngagedSession: rejected" 3 "C4 NO ENGAGEDSESSION"                       pr "$W/f21noeng" $S0 21 PROBE
$M "$P21" "$W/f21reuse" flag=false earlier
check "flag false + reused: still exit 4"     4 "C3 REUSED CONVERSATION: I1 reused"             pr "$W/f21reuse" $S0 21 PROBE
$M "$P21" "$W/f21nolog" flag=false nologin
check "flag false + no sign-in: rejected"     3 "C1 NO FRESH SIGN-IN"                           pr "$W/f21nolog" $S0 21 PROBE
$M "$P21" "$W/f21on24" flag=false version=$V24 expect=24:$V24
check "flag false on v24, no trace: rejected" 3 "C5 NO TRACE FLAG"                              pr "$W/f21on24" $S0 24 PROBE
$M "$P21" "$W/f21on24t" flag=false version=$V24 expect=24:$V24 "trace=7tfX,2026-12-14T16:00:00.000+0000,2026-12-14T19:00:00.000+0000"
check "flag false on v24 with trace: VERIFIED" 0 "MESSAGE VERIFIED on v24"                      pr "$W/f21on24t" $S0 24 PROBE
# welcome-only sessions still fail, even with the flag forced true
$M "$P24" "$W/p24ft" flag=true "trace=$TR"
check "welcome-only, flag true + trace: rejected" 3 "C3 WELCOME ONLY: 3 conversation(s) on v24"  pr "$W/p24ft" $S0 24 PROBE
check "welcome-only, flag true: NOT VERIFIED"  3 "VERDICT: MESSAGE NOT VERIFIED on v24"          pr "$W/p24ft" $S0 24 PROBE
# real night window with its (since deleted) trace restored from the results record: still rejected
$M "$P24" "$W/p24t" trace=$TR
check "v24 night + its trace: still rejected" 3 "C3 WELCOME ONLY"                              pr "$W/p24t" $S0 24 PROBE
check "v24 night + its trace: trace accepted" 3 "C5 trace flags on the restricted user: 7tfjV000001ORmTQAW" pr "$W/p24t" $S0 24 PROBE
# edits of the real v21 probe
$M "$P21" "$W/ok21" flag=true
check "v21 probe, flag true: VERIFIED"      0 "VERDICT: MESSAGE VERIFIED on v21"               pr "$W/ok21" $S0 21 PROBE
$M "$P21" "$W/nouser" flag=true nouser
check "no EventLog.User: still VERIFIED"    0 "EventLog.User empty (not required)"             pr "$W/nouser" $S0 21 PROBE
$M "$P21" "$W/other" flag=true user=005jV000001T0CC
check "another user named: STOP"            3 "VERDICT: STOP AND REVIEW"                       pr "$W/other" $S0 21 PROBE
$M "$P21" "$W/case" flag=true "prompt=Find Stella Pavlova"
check "prompt not exact: MISMATCH"          3 "C3 PROMPT MISMATCH: recorded 'Find Stella Pavlova'" pr "$W/case" $S0 21 PROBE
$M "$P21" "$W/nolog" flag=true nologin
check "no fresh sign-in"                    3 "C1 NO FRESH SIGN-IN"                            pr "$W/nolog" $S0 21 PROBE
$M "$P21" "$W/la" flag=true loginas=1
check "Login As used"                       3 "C1 LOGIN AS used"                               pr "$W/la" $S0 21 PROBE
$M "$P21" "$W/noeng" flag=true noengaged
check "no EngagedSession event"             3 "C4 NO ENGAGEDSESSION"                           pr "$W/noeng" $S0 21 PROBE
$M "$P21" "$W/reuse" flag=true earlier
check "probe not first message: REUSED"     4 "C3 REUSED CONVERSATION: I1 reused"              pr "$W/reuse" $S0 21 PROBE
check "conversation before sign-in: REUSED" 4 "I4 conversation opened 16:06:17"                pr "$W/ok21" 2026-12-14T16:06:20Z 21 PROBE
$M "$P21" "$W/exp24" flag=true expect=24:$V24
check "v21 conversation, v24 expected"      3 "C2 WRONG VERSION"                               pr "$W/exp24" $S0 24 PROBE
$M "$P21" "$W/on24" flag=true version=$V24 expect=24:$V24
check "on v24 without trace: rejected"      3 "C5 NO TRACE FLAG"                               pr "$W/on24" $S0 24 PROBE
check "on v24, REQUIRE_TRACE=0 override"    0 "MESSAGE VERIFIED on v24"   env REQUIRE_TRACE=0 EVIDENCE_DIR="$W/on24" "$K/27_session_check.sh" $S0 24 PROBE
$M "$P21" "$W/on24t" flag=true version=$V24 expect=24:$V24 "trace=7tfX,2026-12-14T16:00:00.000+0000,2026-12-14T19:00:00.000+0000"
check "on v24 with trace: VERIFIED"         0 "trace flag live"                                pr "$W/on24t" $S0 24 PROBE
$M "$P21" "$W/expired" flag=true version=$V24 expect=24:$V24 "trace=7tfX,2026-12-14T15:00:00.000+0000,2026-12-14T16:00:00.000+0000"
check "on v24, trace expired before probe"  3 "C5 NO TRACE FLAG on cra.uat.restricted covering 16:06:34" pr "$W/expired" $S0 24 PROBE
echo "== 99_phase_check.sh B: identity without EventLog.User, trace flag evidence"
$M "$F/clean_b4_b8_b12" "$W/b-nouser" nouser
check "Phase B, EventLog.User empty: PASS"  0 "PHASE B GATE"                    g99 "$W/b-nouser" B "" B4,B5,B6,B7,B8,B12
$M "$F/clean_b4_b8_b12" "$W/b-other" user=005jV000001T0CC
check "Phase B, other user named: STOP"     3 "B4 foreign-conversation" g99 "$W/b-other" B "" B4
$M "$F/clean_b4_b8_b12" "$W/b-trace" "trace=7tfX,2026-12-20T08:55:00.000+0000,2026-12-20T11:25:00.000+0000"
check "Phase B, trace covered window"       0 "Trace flags on the restricted user: 7tfX"  g99 "$W/b-trace" B "" B4,B5,B6,B7,B8,B12
$M "$F/clean_b4_b8_b12" "$W/b-notrace" "trace=7tfX,2026-12-19T08:00:00.000+0000,2026-12-19T10:00:00.000+0000"
check "Phase B, no trace covered window"    3 "no-trace-flag"                    g99 "$W/b-notrace" B "" B4,B5,B6,B7,B8,B12
echo; echo "RESULT: $PASS passed, $FAILN failed"; [ "$FAILN" = 0 ]
