#!/bin/bash
# Read-only. Effective access of cra.uat.restricted at the current stage.
. "$(dirname "$0")/common.sh"
echo "== Stage: ${1:-now}  ($(now))"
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
q "SELECT PermissionsAllowViewKnowledge, PermissionsViewAllData, PermissionsModifyAllData, PermissionsRunFlow FROM PermissionSet WHERE Id IN (SELECT PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID')" | python3 -c "
import json,sys
r=json.load(sys.stdin)['result']['records']
for k in ['PermissionsAllowViewKnowledge','PermissionsViewAllData','PermissionsModifyAllData','PermissionsRunFlow']: print('  '+k[11:]+':', any(x[k] for x in r))"
q "SELECT COUNT() FROM SetupEntityAccess WHERE SetupEntityType='CustomPermission' AND ParentId IN (SELECT PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID')" | python3 -c "import json,sys;print('  Custom permissions:', json.load(sys.stdin)['result']['totalSize'],'(expected 0)')"
q "SELECT UserPermissionsKnowledgeUser FROM User WHERE Id='$RUSER_ID'" | python3 -c "import json,sys;print('  Knowledge User:', json.load(sys.stdin)['result']['records'][0]['UserPermissionsKnowledgeUser'])"
q "SELECT RecordId, HasReadAccess, HasEditAccess FROM UserRecordAccess WHERE UserId='$RUSER_ID' AND RecordId IN ('003jV0000086HOGQA2','500jV00000QwuCXQAZ','006jV000000unODQAY','ka0jV000000nIDXQA2','ka0jV000000nIFBQA2','ka0jV000000nIFCQA2')" | python3 -c "
import json,sys
lbl={'003jV0000086HOGQA2':'Contact Stella Pavlova','500jV00000QwuCXQAZ':'Case 00001033','006jV000000unODQAY':'Opp United Oil Installations','ka0jV000000nIDXQA2':'KA 000001004 Merit renewal','ka0jV000000nIFBQA2':'KA 000001013 Parking (Campus_Services)','ka0jV000000nIFCQA2':'KA 000001007 Library fine (Campus_Services)'}
for r in json.load(sys.stdin)['result']['records']: print('  ',lbl.get(r['RecordId'],r['RecordId']),'read',r['HasReadAccess'],'edit',r['HasEditAccess'])"
