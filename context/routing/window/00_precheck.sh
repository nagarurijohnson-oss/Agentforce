#!/bin/bash
# Read-only. Run right before the window. Captures the restricted user's baseline for 30_restore.sh.
. "$(dirname "$0")/common.sh"
A=$(active_versions); echo "Active version(s): $A"
[ "$A" = "16" ] || { echo "STOP: expected only v16 Active"; exit 1; }
q "SELECT Id, PermissionSet.Name FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID'" > "$STATE/baseline_psa.json"
q "SELECT UserPermissionsKnowledgeUser FROM User WHERE Id='$RUSER_ID'" > "$STATE/baseline_user.json"
date -u +%Y-%m-%dT%H:%M:%SZ > "$STATE/window_start_utc"
python3 - "$STATE" <<'PY'
import json,sys,os
s=sys.argv[1]
p=json.load(open(f"{s}/baseline_psa.json"))['result']['records']
u=json.load(open(f"{s}/baseline_user.json"))['result']['records'][0]
print("Baseline permission sets:", sorted(r['PermissionSet']['Name'] for r in p))
print("Baseline Knowledge User:", u['UserPermissionsKnowledgeUser'])
PY
q "SELECT CaseNumber FROM Case WHERE Subject LIKE '[ROUTING TEST]%' ORDER BY CaseNumber" | python3 -c "import json,sys;print('Existing test Cases:', [r['CaseNumber'] for r in json.load(sys.stdin)['result']['records']])"
