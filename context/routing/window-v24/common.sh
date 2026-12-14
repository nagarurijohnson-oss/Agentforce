# Shared settings for the v24 supervised Lightning window (prepared 2026-12-09). Source, don't run.
O=orgfarm-232477b490-dev-ed
AGENT=Contact_Read_Agent
CANDIDATE=24            # 0X9jV000001EEP7SAO
RELEASED=21             # 0X9jV000001DzwLSAS, the rollback target
RUSER=cra.uat.restricted@00djv000003bvbruaw.example
RUSER_ID=005jV000003sYUPQA2
TRACE_LEVEL=CRA_P6_Trace   # existing DebugLevel 7dljV000001H3KHQA0
KIT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# State (baseline, timestamps, logs) must survive a continuation run: export STATE to a folder that persists
# (e.g. the session working folder) before 00_precheck.sh. Default is the gitignored state/ folder in the kit.
STATE=${STATE:-$KIT/state}
mkdir -p "$STATE"; STATE=$(cd "$STATE" && pwd)
# sf agent commands must run inside an SFDX project, so every script runs from the repository root.
REPO_ROOT=$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel) && cd "$REPO_ROOT" || { echo "STOP: cannot find the repository root"; exit 1; }
[ -f sfdx-project.json ] || { echo "STOP: sfdx-project.json not found in $REPO_ROOT"; exit 1; }
q(){ sf data query --target-org $O --query "$1" --json 2>/dev/null; }
qt(){ sf data query --target-org $O --use-tooling-api --query "$1" --json 2>/dev/null; }
now(){ date -u +%Y-%m-%dT%H:%M:%SZ; }
active_versions(){ q "SELECT VersionNumber FROM BotVersion WHERE BotDefinition.DeveloperName='$AGENT' AND Status='Active'" | python3 -c "import json,sys;print(' '.join(str(r['VersionNumber']) for r in json.load(sys.stdin)['result']['records']))"; }
version_status(){ q "SELECT Status FROM BotVersion WHERE BotDefinition.DeveloperName='$AGENT' AND VersionNumber=$1" | python3 -c "import json,sys;r=json.load(sys.stdin)['result']['records'];print(r[0]['Status'] if r else 'missing')"; }
# --- Evidence collection for evidence_lib.py (read-only SOQL; added 2026-12-14). Each writes into folder $1.
EVF="ParentId,ConversationDefinitionId,EventDateTime,EventTimestamp,LogType,User,EventLabel,EventUuid,PreviousEventLogUuid,ConversationTurn,StepType"
# Session fields: WasSessionEngaged/SessionStatus are read by the pre-grant checkpoint (27 PROBE).
SVF="Id,SessionStartTime,ConversationDefinitionId,WasSessionEngaged,SessionStatus"
vid(){ q "SELECT Id FROM BotVersion WHERE BotDefinition.DeveloperName='$AGENT' AND VersionNumber=$1" | python3 -c "import json,sys;r=json.load(sys.stdin)['result']['records'];print(r[0]['Id'] if r else '')"; }
collect_conv(){ # $1 dir, $2 since: conversations opened since, and every event since. Optional UNTIL=<UTC> bounds a past window.
  local U1="" U2=""; [ -n "${UNTIL:-}" ] && { U1=" AND SessionStartTime<=$UNTIL"; U2=" AND EventDateTime<=$UNTIL"; }
  q "SELECT $SVF FROM ConversationDefinitionSession WHERE SessionStartTime>=$2$U1 ORDER BY SessionStartTime" > "$1/sessions.json"
  q "SELECT $EVF FROM ConversationDefinitionEventLog WHERE EventDateTime>=$2$U2 ORDER BY EventDateTime" > "$1/events.json"
  python3 -c "import json,sys;[json.load(open(sys.argv[1]+'/'+f))['result'] for f in ('sessions.json','events.json')]" "$1" \
    || { echo "STOP: conversation query failed (see $1/sessions.json, events.json)"; exit 2; }
  # A message typed into a conversation opened BEFORE $2 (the reuse case) must still be graded: load that
  # conversation and its full event history too.
  local P=$(python3 -c "import json,sys;S={r['Id'] for r in json.load(open(sys.argv[1]+'/sessions.json'))['result']['records']};print(','.join(sorted({\"'\"+r['ParentId']+\"'\" for r in json.load(open(sys.argv[1]+'/events.json'))['result']['records'] if r['ParentId'] not in S})))" "$1")
  if [ -n "$P" ]; then
    q "SELECT $SVF FROM ConversationDefinitionSession WHERE Id IN ($P)" > "$1/sessions_parent.json"
    q "SELECT $EVF FROM ConversationDefinitionEventLog WHERE ParentId IN ($P)${UNTIL:+ AND EventDateTime<=$UNTIL} ORDER BY EventDateTime" > "$1/events_parent.json"
    python3 - "$1" <<'PY2' || { echo "STOP: parent conversation query failed"; exit 2; }
import json,sys
d=sys.argv[1]
for a,b in (('sessions.json','sessions_parent.json'),('events.json','events_parent.json')):
    A=json.load(open(f"{d}/{a}")); B=json.load(open(f"{d}/{b}"))['result']['records']
    seen={json.dumps(r,sort_keys=True) for r in A['result']['records']}
    A['result']['records']+= [r for r in B if json.dumps(r,sort_keys=True) not in seen]; json.dump(A,open(f"{d}/{a}",'w'))
PY2
  fi
}
collect_kmap(){ # $1 dir: Online, Draft and Archived Knowledge versions (as the operator, for grading only)
  local F="Id,ArticleNumber,VersionNumber,IsLatestVersion,KnowledgeArticleId,PublishStatus"
  q "SELECT $F FROM Knowledge__kav WHERE PublishStatus='Online'" > "$1/k_online.json"
  q "SELECT $F FROM Knowledge__kav WHERE PublishStatus='Draft'" > "$1/k_draft.json"
  local KA=$(python3 -c "import json,sys;print(','.join(sorted({\"'\"+r['KnowledgeArticleId']+\"'\" for f in sys.argv[1:] for r in json.load(open(f))['result']['records']})))" "$1/k_online.json" "$1/k_draft.json")
  q "SELECT $F FROM Knowledge__kav WHERE PublishStatus='Archived' AND IsLatestVersion=false AND KnowledgeArticleId IN ($KA)" > "$1/k_archived.json"
  python3 - "$1" <<'PY' || { echo "STOP: Knowledge map query failed"; exit 2; }
import json,sys
d=sys.argv[1]; g=lambda n:[{k:v for k,v in r.items() if k!='attributes'} for r in json.load(open(f"{d}/k_{n}.json"))['result']['records']]
json.dump({'online':g('online'),'draft':g('draft'),'archived':g('archived')},open(f"{d}/kmap.json",'w'),indent=1)
PY
}
collect_trace(){ # $1 dir, $2 since: trace flags on the restricted user that were live at or after $2 (Tooling API).
  qt "SELECT Id,StartDate,ExpirationDate,LogType,DebugLevel.DeveloperName FROM TraceFlag WHERE TracedEntityId='$RUSER_ID' AND ExpirationDate>=$2" > "$1/trace.json"
  python3 -c "import json,sys;json.load(open(sys.argv[1]))['result']['records']" "$1/trace.json" || { echo "STOP: TraceFlag query failed (see $1/trace.json)"; exit 2; }
}
loginas_count(){ # $1 since: Setup Audit Trail "Login As" entries (a test must run from a direct sign-in)
  q "SELECT COUNT() FROM SetupAuditTrail WHERE CreatedDate>=$1 AND Action LIKE '%suOrg%'" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['totalSize'])"
}
