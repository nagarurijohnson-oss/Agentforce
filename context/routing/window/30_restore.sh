#!/bin/bash
# CHANGES THE ORG. Returns cra.uat.restricted to the captured baseline. Safe to re-run.
. "$(dirname "$0")/common.sh"
[ -f "$STATE/baseline_psa.json" ] || { echo "No baseline captured"; exit 1; }
BASE=$(python3 -c "import json;print(' '.join(r['Id'] for r in json.load(open('$STATE/baseline_psa.json'))['result']['records']))")
for id in $(q "SELECT Id FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID'" | python3 -c "import json,sys;print(' '.join(r['Id'] for r in json.load(sys.stdin)['result']['records']))"); do
  case " $BASE " in *" $id "*) ;; *) sf data delete record --sobject PermissionSetAssignment --record-id $id --target-org $O --json >/dev/null && echo "removed $id";; esac
done
KU=$(python3 -c "import json;print(str(json.load(open('$STATE/baseline_user.json'))['result']['records'][0]['UserPermissionsKnowledgeUser']).lower())")
sf data update record --sobject User --record-id $RUSER_ID --values "UserPermissionsKnowledgeUser=$KU" --target-org $O --json >/dev/null
q "SELECT Id FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID'" > "$STATE/after_psa.json"
q "SELECT UserPermissionsKnowledgeUser FROM User WHERE Id='$RUSER_ID'" > "$STATE/after_user.json"
python3 - "$STATE" <<'PY'
import json,sys
s=sys.argv[1]; ids=lambda f:sorted(r['Id'] for r in json.load(open(f))['result']['records'])
ok_p = ids(f"{s}/baseline_psa.json")==ids(f"{s}/after_psa.json")
ku=lambda f:json.load(open(f))['result']['records'][0]['UserPermissionsKnowledgeUser']
ok_u = ku(f"{s}/baseline_user.json")==ku(f"{s}/after_user.json")
print("Permission sets restored:", "PASS" if ok_p else "FAIL"); print("Knowledge User restored:", "PASS" if ok_u else "FAIL")
sys.exit(0 if ok_p and ok_u else 1)
PY
