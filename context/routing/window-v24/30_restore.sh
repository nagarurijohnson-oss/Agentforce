#!/bin/bash
# CHANGES THE ORG. Returns cra.uat.restricted to the captured baseline. Safe to re-run. ALWAYS run at the end of the window.
. "$(dirname "$0")/common.sh"
[ -f "$STATE/baseline_psa.json" ] || { echo "No baseline captured"; exit 1; }
BASE=$(python3 -c "import json;print(' '.join(r['Id'] for r in json.load(open('$STATE/baseline_psa.json'))['result']['records']))")
for id in $(q "SELECT Id FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID'" | python3 -c "import json,sys;print(' '.join(r['Id'] for r in json.load(sys.stdin)['result']['records']))"); do
  case " $BASE " in *" $id "*) ;; *) sf data delete record --sobject PermissionSetAssignment --record-id $id --target-org $O --json >/dev/null && echo "removed $id";; esac
done
KU=$(python3 -c "import json;print(str(json.load(open('$STATE/baseline_user.json'))['result']['records'][0]['UserPermissionsKnowledgeUser']).lower())")
sf data update record --sobject User --record-id $RUSER_ID --values "UserPermissionsKnowledgeUser=$KU" --target-org $O --json >/dev/null
q "SELECT Id FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID'" > "$STATE/after_psa.json"
q "SELECT Id FROM PermissionSetLicenseAssign WHERE AssigneeId='$RUSER_ID'" > "$STATE/after_psl.json"
q "SELECT UserPermissionsKnowledgeUser FROM User WHERE Id='$RUSER_ID'" > "$STATE/after_user.json"
python3 - "$STATE" <<'PY'
import json,sys
s=sys.argv[1]; ids=lambda f:sorted(r['Id'] for r in json.load(open(f"{s}/{f}"))['result']['records'])
ku=lambda f:json.load(open(f"{s}/{f}"))['result']['records'][0]['UserPermissionsKnowledgeUser']
r=[("Permission sets restored", ids('baseline_psa.json')==ids('after_psa.json')),
   ("Licences unchanged", ids('baseline_psl.json')==ids('after_psl.json')),
   ("Knowledge User restored", ku('baseline_user.json')==ku('after_user.json'))]
for n,ok in r: print(n+":", "PASS" if ok else "FAIL")
sys.exit(0 if all(ok for _,ok in r) else 1)
PY
