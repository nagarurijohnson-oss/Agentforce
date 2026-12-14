#!/bin/bash
# READ-ONLY. C0 and per-test session check for the Phase B window (added 2026-12-14).
# Usage: ./27_session_check.sh <since UTC, e.g. 2026-12-14T09:00:00Z> [version, default CANDIDATE]
# Prints: restricted-user sign-ins since <since>, agent sessions on the version since <since> with their
# chatting user(s), and a verdict. The tester types a prompt only after the operator reports NEW SESSION.
. "$(dirname "$0")/common.sh"
SINCE=${1:?pass the click or sign-in time in UTC}; VER=${2:-$CANDIDATE}
VID=$(q "SELECT Id FROM BotVersion WHERE BotDefinition.DeveloperName='$AGENT' AND VersionNumber=$VER" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['records'][0]['Id'])")
echo "Active versions now: $(active_versions)   (checking v$VER $VID since $SINCE)"
q "SELECT LoginTime,LoginType,Application,Status FROM LoginHistory WHERE UserId='$RUSER_ID' AND LoginTime>=$SINCE ORDER BY LoginTime" > "$STATE/c0_login.json"
q "SELECT Id,SessionStartTime,WasSessionEngaged FROM ConversationDefinitionSession WHERE ConversationDefinitionId='$VID' AND SessionStartTime>=$SINCE ORDER BY SessionStartTime" > "$STATE/c0_sess.json"
q "SELECT ParentId,EventDateTime,LogType,User FROM ConversationDefinitionEventLog WHERE EventDateTime>=$SINCE ORDER BY EventDateTime" > "$STATE/c0_ev.json"
python3 - "$STATE" "$RUSER_ID" <<'PY'
import json,sys,os
S,U=sys.argv[1],sys.argv[2]; U15=U[:15]
L=json.load(open(os.path.join(S,'c0_login.json')))['result']['records']
X=json.load(open(os.path.join(S,'c0_sess.json')))['result']['records']
E=json.load(open(os.path.join(S,'c0_ev.json')))['result']['records']
print("Restricted-user sign-ins:", len(L))
for r in L: print("  ",r['LoginTime'],r['LoginType'],r['Application'],r['Status'])
users={}
for e in E:
    if e.get('User'): users.setdefault(e['ParentId'],set()).add(e['User'][:15])
print("Sessions on this version:", len(X))
bad=0
for s in X:
    u=users.get(s['Id'],set()); who=','.join(sorted(u)) or '(no user yet)'
    flag='' if u<= {U15} else '  <-- OTHER USER'
    bad+= bool(flag); print("  ",s['Id'],s['SessionStartTime'],'engaged' if s['WasSessionEngaged'] else 'not engaged',who,flag)
direct=[r for r in L if r['Status']=='Success' and 'Login As' not in (r['LoginType'] or '')]
if bad: print("VERDICT: STOP AND REVIEW - another user chatted on this version"); sys.exit(3)
if not X: print("VERDICT: SAME SESSION / NO NEW SESSION - escalate (reload, then fresh private window)"); sys.exit(3)
print("VERDICT: NEW SESSION", X[-1]['Id'], "(direct sign-in seen)" if direct else "(no new sign-in in this interval)")
PY
