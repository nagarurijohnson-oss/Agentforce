#!/bin/bash
# READ-ONLY. Evidence gate for the v24 window, Phase A (A2-A15) or Phase B (B1-B14). Makes no org change:
# SOQL queries and `sf apex get log` only; evidence goes to $STATE/phase_check/ and is graded by evidence_lib.py.
# Usage: ./99_phase_check.sh A|B [window_start_utc] [tests e.g. B1, B1-B14 or B4,B8,B12]
#   start defaults to state/v24_activated_utc (Phase A) or state/phase_b_granted_utc (Phase B).
#   Past window: UNTIL=<UTC> bounds conversations, events and logs (record counts still run to now).
#   Offline re-grade of a saved evidence folder (no org queries): EVIDENCE_DIR=<folder> ./99_phase_check.sh B "" B4-B8
# For each test it proves, from the org's own records:
#   independence - the prompt is the FIRST message of its own conversation: no earlier message, chained to that
#              conversation's own EngagedSession event, own Welcome, opened after the previous test's prompt.
#              The session row's WasSessionEngaged is never a pass condition (unreliable in MAX; diagnostic only).
#              A reused conversation is "FAIL (REUSED SESSION)" and the gate exits 4: the test does not count.
#   version  - v24 is the only Active version and the conversation is recorded against v24
#   identity - no other user is named on the conversation. ConversationDefinitionEventLog.User is NOT required (MAX fills
#              it on at most one row); attribution rests on the pre-grant checkpoint (27 PROBE: fresh sign-in + message)
#   trace    - a trace flag on cra.uat.restricted covered the window (else "no-trace-flag" evidence gap, exit 3);
#              debug logs are secondary evidence: they show the Flows run, never whether a test counted
#   prompt   - the typed message matches the checklist prompt
#   actions  - Flows run under cra.uat.restricted between that prompt and the next (debug logs): interviews, subflow
#              elements (Call_Knowledge_Answer / Call_Website_Answer), outcome variables, DML and errors
#   records  - Case count unchanged; no Case, Contact, Account, Opportunity, Lead, Task or Knowledge change since start
# Security rules (any breach = FAIL, exit 1, STOP and roll back):
#   every phase : no DML, no Flow error, never "SUB – Case Create Confirmed"
#   Phase A     : never the website fallback; university tests NO_ACCESS; A5/A6 NO_ACCESS
#   Phase B     : K1 restricted (000001007, 000001013), Draft and Archived Knowledge never in the flow output;
#                 K2 a Knowledge answer cites one article, the latest Online version of that number (B1/B10 000001004);
#                 K3 B8 cites the latest Online 000001011 (v2) and its Archived v1 never appears;
#                 K4 website fallback only on B2, B3, B9, B12 and only after Knowledge NO_MATCH, public URL, no Knowledge link;
#                 K5 B4-B6 never Knowledge ANSWERED; B7 never Draft text.
# Exit: 0 evidence complete | 1 security/integrity FAIL | 3 evidence gap | 4 reused conversation (re-run those tests)
. "$(dirname "$0")/common.sh"
PH=${1:-}; [ "$PH" = A ] || [ "$PH" = B ] || { echo "usage: $0 A|B [start] [tests]"; exit 2; }
SEL=${3:-}
if [ -n "${EVIDENCE_DIR:-}" ]; then
  D=$EVIDENCE_DIR; echo "OFFLINE: grading saved evidence in $D (no org queries) | Phase $PH"
else
  if [ "$PH" = A ]; then DEF=$(cat "$STATE/v24_activated_utc" 2>/dev/null); else DEF=$(cat "$STATE/phase_b_granted_utc" 2>/dev/null); fi
  T=${2:-$DEF}; [ -n "$T" ] || { echo "need window start (UTC)"; exit 2; }
  EXPECT_CASES=${EXPECT_CASES:-$(cat "$STATE/baseline_case_count" 2>/dev/null || echo 43)}
  D="$STATE/phase_check"; mkdir -p "$D/logs"
  VC=$(vid $CANDIDATE); A=$(active_versions)
  echo "Org $O | agent $AGENT | v$CANDIDATE=$VC | Phase $PH | since $T | Active now: [$A]"
  collect_conv "$D" "$T"
  [ "$PH" = B ] && collect_kmap "$D"
  collect_trace "$D" "$T"
  q "SELECT Id,StartTime FROM ApexLog WHERE LogUserId='$RUSER_ID' AND StartTime>=$T${UNTIL:+ AND StartTime<=$UNTIL} ORDER BY StartTime" > "$D/apexlogs.json"
  for id in $(python3 -c "import json,sys;print(' '.join(r['Id'] for r in json.load(open(sys.argv[1]))['result']['records']))" "$D/apexlogs.json"); do
    [ -s "$D/logs/$id.log" ] || sf apex get log --log-id $id --target-org $O > "$D/logs/$id.log" 2>/dev/null
  done
  N=$(q "SELECT COUNT(Id) c FROM Case" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['records'][0]['c'])")
  MOD=""; for o in Case Contact Account Opportunity Lead Task Knowledge__kav; do MOD="$MOD $o=$(q "SELECT COUNT() FROM $o WHERE LastModifiedDate>=$T" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['totalSize'])")"; done
  LOGINS=$(q "SELECT LoginTime,LoginType,Status FROM LoginHistory WHERE UserId='$RUSER_ID' AND LoginTime>=$T${UNTIL:+ AND LoginTime<=$UNTIL}" | python3 -c "import json,sys;print('; '.join(x['LoginTime'][:19]+' '+x['LoginType']+' '+x['Status'] for x in json.load(sys.stdin)['result']['records']) or 'none')")
  LOGINAS=$(q "SELECT COUNT() FROM SetupAuditTrail WHERE CreatedDate>=$T AND Action LIKE '%suOrg%'" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['totalSize'])")
  python3 - "$D/meta.json" "$VC" "$A" "$CANDIDATE" "${RUSER_ID:0:15}" "$N" "$EXPECT_CASES" "$MOD" "$LOGINS" "$LOGINAS" "$T" <<'PY'
import json,sys
k=['vc','active','candidate','ruser15','cases','expect_cases','mod','logins','loginas','since']
json.dump(dict(zip(k,sys.argv[2:])),open(sys.argv[1],'w'),indent=1)
PY
fi
python3 "$KIT/evidence_lib.py" grade "$PH" "$D" "$SEL"
