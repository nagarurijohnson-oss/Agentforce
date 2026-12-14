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
echo; echo "RESULT: $PASS passed, $FAILN failed"; [ "$FAILN" = 0 ]
