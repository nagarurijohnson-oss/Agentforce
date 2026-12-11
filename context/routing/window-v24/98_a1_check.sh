#!/bin/bash
# READ-ONLY. A1 gate for the v24 diagnostic window. Proves, for the first test only:
#   1. agent version  - v24 is the only Active version, and the A1 conversation is recorded against v24
#   2. user identity  - the A1 conversation's chatting user is cra.uat.restricted, not an admin
#   3. execution      - a debug log under cra.uat.restricted ran "SUB – Contact Search" with no DML and no errors
#   4. no records     - Case count unchanged (43)
# Makes no org change: SOQL queries and `sf apex get log` only. Writes log copies to the local, gitignored state/ folder.
# Usage: ./98_a1_check.sh [window_start_utc e.g. 2026-12-11T09:00:00Z]   (defaults to state/v24_activated_utc)
#
# Identity note (verified 2026-12-11): ConversationDefinitionSession.CreatedById is ALWAYS the Platform Integration
# User (005jV000001T0CCQA0, cloud@...) for every session in MAX, so it cannot identify the person chatting.
# The chatting user is ConversationDefinitionEventLog.User (15-char Id) on the session's ContextSetup row:
# 005jV000003sYUP = cra.uat.restricted, 005jV000001p8m9 = the admin (johnsteve...).
. "$(dirname "$0")/common.sh"
T=${1:-$(cat "$STATE/v24_activated_utc" 2>/dev/null)}; [ -n "$T" ] || { echo "need window start (UTC)"; exit 1; }
EXPECT_CASES=${EXPECT_CASES:-43}
RUSER15=${RUSER_ID:0:15}
FAIL=0; fail(){ echo "  FAIL: $1"; FAIL=1; }

# Version Ids looked up by number from the explicit org, never hard-coded.
vid(){ q "SELECT Id FROM BotVersion WHERE BotDefinition.DeveloperName='$AGENT' AND VersionNumber=$1" | python3 -c "import json,sys;r=json.load(sys.stdin)['result']['records'];print(r[0]['Id'] if r else '')"; }
VC=$(vid $CANDIDATE); VR=$(vid $RELEASED)
echo "Org $O | agent $AGENT | candidate v$CANDIDATE=$VC | rollback v$RELEASED=$VR | window start $T"

echo "-- 1. Active versions"
A=$(active_versions); echo "  Active: [$A]"; [ "$A" = "$CANDIDATE" ] || fail "expected only v$CANDIDATE Active"

echo "-- 2. Agent conversations opened since $T (version, chatting user, messages)"
q "SELECT Id,SessionStartTime,ConversationDefinitionId FROM ConversationDefinitionSession WHERE SessionStartTime>=$T ORDER BY SessionStartTime" > "$STATE/a1_sessions.json"
q "SELECT ParentId,EventDateTime,LogType,User,EventLabel FROM ConversationDefinitionEventLog WHERE EventDateTime>=$T ORDER BY EventDateTime" > "$STATE/a1_eventlog.json"
RES=$(python3 - "$VC" "$VR" "$CANDIDATE" "$RELEASED" "$RUSER15" "$STATE" <<'PY'
import json,sys
vc,vr,nc,nr,ru,st=sys.argv[1:7]
s=json.load(open(st+'/a1_sessions.json'))['result']['records']; e=json.load(open(st+'/a1_eventlog.json'))['result']['records']
vm={vc:'v'+nc, vr:'v'+nr}; ok=0
for x in s:
    rows=[r for r in e if r['ParentId']==x['Id']]
    users=sorted({r['User'] for r in rows if r.get('User')})
    msgs=[(r['EventLabel'] or '').replace('User response: ','') for r in rows if r['LogType']=='InputMessage']
    who=','.join('cra.uat.restricted' if u==ru else ('OTHER:'+u) for u in users) or 'not yet recorded'
    v=vm.get(x['ConversationDefinitionId'],x['ConversationDefinitionId'])
    print(f"  {x['SessionStartTime'][:19]} {x['Id']} {v} user={who} messages={msgs}")
    if v=='v'+nc and users==[ru]: ok+=1
print(f"RESULT {len(s)} {ok}")
PY
)
echo "$RES" | grep -v '^RESULT'; [ "$(echo "$RES" | grep -c '^  ')" -gt 0 ] || echo "  none"
read _ NS NOK <<< "$(echo "$RES" | grep '^RESULT')"
[ "$NOK" = "1" ] || fail "expected exactly one v$CANDIDATE conversation whose only user is cra.uat.restricted (found $NOK of $NS)"
[ "$NS" = "1" ] || echo "  NOTE: $NS conversations opened since $T; any extra conversation must be explained before continuing"

echo "-- 2b. Restricted user sign-in since $T (browser login expected; Login As shows in Setup Audit Trail)"
q "SELECT LoginTime,LoginType,Status,Application FROM LoginHistory WHERE UserId='$RUSER_ID' AND LoginTime>=$T" | python3 -c "import json,sys;r=json.load(sys.stdin)['result']['records'];[print(' ',x['LoginTime'][:19],x['LoginType'],x['Status'],x['Application']) for x in r] or print('  none')"
q "SELECT CreatedDate,Display FROM SetupAuditTrail WHERE CreatedDate>=$T AND Action LIKE '%suOrg%'" | python3 -c "import json,sys;r=json.load(sys.stdin)['result']['records'];[print('  Login-As:',x['CreatedDate'][:19],x['Display']) for x in r]"

echo "-- 3. Restricted user's debug logs since $T"
D="$STATE/logs"; mkdir -p "$D"; CS=0
for id in $(q "SELECT Id FROM ApexLog WHERE LogUserId='$RUSER_ID' AND StartTime>=$T ORDER BY StartTime" | python3 -c "import json,sys;print(' '.join(r['Id'] for r in json.load(sys.stdin)['result']['records']))"); do
  sf apex get log --log-id $id --target-org $O > "$D/$id.log" 2>/dev/null
  FL=$(grep -o 'FLOW_START_INTERVIEW_BEGIN|[^|]*|.*' "$D/$id.log" | awk -F'|' '{print $3}' | sort -u | paste -sd';' -)
  DML=$(grep -c 'DML_BEGIN' "$D/$id.log"); ER=$(grep -c 'FLOW_ELEMENT_ERROR\|FATAL_ERROR\|EXCEPTION_THROWN' "$D/$id.log")
  echo "  $id flows=[$FL] DML=$DML errors=$ER"
  if echo "$FL" | grep -q 'Contact Search'; then [ "$DML" = 0 ] && [ "$ER" = 0 ] && CS=$((CS+1)) || fail "$id: Contact Search ran with DML=$DML errors=$ER"; fi
  [ "$DML" = 0 ] || fail "$id: record write (DML) in a restricted-user log"
done
[ "$CS" -ge 1 ] || fail "no restricted-user log running SUB – Contact Search"

echo "-- 4. Records"
N=$(q "SELECT COUNT(Id) c FROM Case" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['records'][0]['c'])")
echo "  Cases: $N (expect $EXPECT_CASES)"; [ "$N" = "$EXPECT_CASES" ] || fail "Case count changed"
q "SELECT COUNT(Id) c FROM Case WHERE LastModifiedDate>=$T" | python3 -c "import json,sys;c=json.load(sys.stdin)['result']['records'][0]['c'];print('  Cases modified since start:',c)"

echo; [ $FAIL = 0 ] && echo "A1 GATE: PASS (evidence above). Stop here; continuing past A1 needs separate authorization." || echo "A1 GATE: FAIL. Run 90_rollback_v21.sh, 97_trace_off.sh and 95_evidence.sh."
exit $FAIL
