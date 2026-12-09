#!/bin/bash
# Read-only. Run after every phase and at the end. Writes evidence/<timestamp>.txt in the state folder.
. "$(dirname "$0")/common.sh"
T=$(cat "$STATE/window_start_utc"); OUT="$STATE/evidence_$(date -u +%H%M%S).txt"
{
echo "Evidence at $(now); window start $T"
echo "Active version(s): $(active_versions); v$CANDIDATE: $(version_status $CANDIDATE); v$RELEASED: $(version_status $RELEASED)"
echo "Case count: $(q 'SELECT COUNT() FROM Case' | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['totalSize'])") (baseline $(cat $STATE/baseline_case_count))"
q "SELECT CaseNumber, Subject, CreatedBy.Username FROM Case WHERE CreatedDate >= $T" | python3 -c "import json,sys;r=json.load(sys.stdin)['result']['records'];print('Cases created since start:',len(r),'(expected 0)');[print('  ',x['CaseNumber'],x['Subject'],x['CreatedBy']['Username']) for x in r]"
for o in Case Contact Account Opportunity Lead Task; do
  echo "$o modified since start: $(q "SELECT COUNT() FROM $o WHERE LastModifiedDate >= $T" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['totalSize'])") (expected 0)"
done
echo "Knowledge versions modified since start: $(q "SELECT COUNT() FROM Knowledge__kav WHERE LastModifiedDate >= $T" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['totalSize'])") (expected 0)"
q "SELECT PermissionSet.Name, SystemModstamp FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID'" | python3 -c "import json,sys;print('Restricted user permission sets:',sorted(r['PermissionSet']['Name'] for r in json.load(sys.stdin)['result']['records']))"
q "SELECT CreatedDate, Action, Display, CreatedBy.Username FROM SetupAuditTrail WHERE CreatedDate >= $T ORDER BY CreatedDate" | python3 -c "import json,sys;r=json.load(sys.stdin)['result']['records'];print('Setup Audit Trail since start:',len(r));[print('  ',x['CreatedDate'],x['Action'],x['CreatedBy']['Username'],(x.get('Display') or '')[:120]) for x in r]"
q "SELECT Id, StartTime, Operation, Status, LogLength FROM ApexLog WHERE LogUserId='$RUSER_ID' AND StartTime >= $T ORDER BY StartTime" | python3 -c "import json,sys;r=json.load(sys.stdin)['result']['records'];print('Restricted-user debug logs since start:',len(r));[print('  ',x['Id'],x['StartTime'],x['Operation'],x['Status']) for x in r]"
} | tee "$OUT"
