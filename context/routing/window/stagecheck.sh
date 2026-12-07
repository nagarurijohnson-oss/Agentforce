#!/bin/bash
# Read-only. Effective access of cra.uat.restricted at the current stage.
. "$(dirname "$0")/common.sh"
echo "== Stage: $1  ($(date -u +%H:%M:%SZ))"
q "SELECT PermissionSet.Name FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID'" | python3 -c "import json,sys;print('Assigned:', sorted(r['PermissionSet']['Name'] for r in json.load(sys.stdin)['result']['records']))"
q "SELECT SobjectType, PermissionsRead, PermissionsCreate, PermissionsEdit, PermissionsDelete, PermissionsViewAllRecords, PermissionsModifyAllRecords FROM ObjectPermissions WHERE ParentId IN (SELECT PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID') AND SobjectType IN ('Case','Contact','Account','Opportunity','Knowledge__kav')" | python3 -c "
import json,sys
agg={}
for r in json.load(sys.stdin)['result']['records']:
    a=agg.setdefault(r['SobjectType'],set())
    for k,l in (('PermissionsRead','R'),('PermissionsCreate','C'),('PermissionsEdit','E'),('PermissionsDelete','D'),('PermissionsViewAllRecords','VA'),('PermissionsModifyAllRecords','MA')):
        if r[k]: a.add(l)
for o in ['Account','Contact','Opportunity','Case','Knowledge__kav']:
    print(f'  {o}:', ''.join(x for x in ['R','C','E','D','VA','MA'] if x in agg.get(o,set())) or 'none')"
q "SELECT SetupEntityId FROM SetupEntityAccess WHERE SetupEntityType='CustomPermission' AND ParentId IN (SELECT PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID')" > /tmp/agentforce_build-bcbcbefb-fdee-41c4-a2c6-ea712e6c9458/.cache/cp.json
python3 - <<'PY'
import json,subprocess
ids=[r['SetupEntityId'] for r in json.load(open('/tmp/agentforce_build-bcbcbefb-fdee-41c4-a2c6-ea712e6c9458/.cache/cp.json'))['result']['records']]
names=[]
if ids:
    o=subprocess.run(['sf','data','query','--target-org','orgfarm-232477b490-dev-ed','--query',"SELECT DeveloperName FROM CustomPermission WHERE Id IN ('"+"','".join(ids)+"')",'--json'],capture_output=True,text=True).stdout
    names=[r['DeveloperName'] for r in json.loads(o)['result']['records']]
print('  Custom permissions:', sorted(names) or 'none')
PY
q "SELECT UserPermissionsKnowledgeUser FROM User WHERE Id='$RUSER_ID'" | python3 -c "import json,sys;print('  Knowledge User:', json.load(sys.stdin)['result']['records'][0]['UserPermissionsKnowledgeUser'])"
q "SELECT RecordId, HasReadAccess, HasEditAccess, HasDeleteAccess FROM UserRecordAccess WHERE UserId='$RUSER_ID' AND RecordId IN ('500jV00000QwuCXQAZ','003jV0000086HOGQA2','006jV000000unODQAY')" | python3 -c "
import json,sys
lbl={'500jV00000QwuCXQAZ':'Case 00001033','003jV0000086HOGQA2':'Contact Stella Pavlova','006jV000000unODQAY':'Opp United Oil Installations'}
for r in json.load(sys.stdin)['result']['records']: print('  Record access', lbl.get(r['RecordId'][:18],r['RecordId']), 'read',r['HasReadAccess'],'edit',r['HasEditAccess'],'delete',r['HasDeleteAccess'])"
