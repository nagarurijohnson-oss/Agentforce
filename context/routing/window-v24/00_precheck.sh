#!/bin/bash
# Read-only. Run immediately before the window. Stops unless v21 is the only Active version and v24 is Inactive.
# Captures the restricted user's baseline (permission sets, licences, Knowledge User) for 30_restore.sh.
. "$(dirname "$0")/common.sh"
A=$(active_versions); echo "Active version(s): $A"
[ "$A" = "$RELEASED" ] || { echo "STOP: expected only v$RELEASED Active"; exit 1; }
S=$(version_status $CANDIDATE); echo "v$CANDIDATE status: $S"; [ "$S" = "Inactive" ] || { echo "STOP: v$CANDIDATE must be Inactive"; exit 1; }
q "SELECT Id, PermissionSet.Name FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID'" > "$STATE/baseline_psa.json"
q "SELECT Id, PermissionSetLicense.DeveloperName FROM PermissionSetLicenseAssign WHERE AssigneeId='$RUSER_ID'" > "$STATE/baseline_psl.json"
q "SELECT UserPermissionsKnowledgeUser, IsActive FROM User WHERE Id='$RUSER_ID'" > "$STATE/baseline_user.json"
q "SELECT COUNT() FROM Case" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['totalSize'])" > "$STATE/baseline_case_count"
now > "$STATE/window_start_utc"
python3 - "$STATE" <<'PY'
import json,sys
s=sys.argv[1]; L=lambda f:json.load(open(f"{s}/{f}"))['result']['records']
ps=sorted(r['PermissionSet']['Name'] for r in L('baseline_psa.json'))
exp=['APP_Contact_Read_Agent','APP_Contact_Read_Agent_Panel_Access','DATA_Contact_Read_Only','EinsteinGPTPromptTemplateUser','X00e1P000000J627QAC']
print("Baseline permission sets:", ps, "MATCHES 2026-12-07 baseline" if ps==exp else "DIFFERS FROM 2026-12-07 BASELINE - STOP AND REVIEW")
print("Baseline licences:", sorted(r['PermissionSetLicense']['DeveloperName'] for r in L('baseline_psl.json')))
print("Baseline Knowledge User:", L('baseline_user.json')[0]['UserPermissionsKnowledgeUser'])
print("Case count:", open(f"{s}/baseline_case_count").read().strip())
print("Window start (UTC):", open(f"{s}/window_start_utc").read().strip())
sys.exit(0 if ps==exp else 1)
PY
