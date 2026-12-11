#!/bin/bash
# READ-ONLY. Run right after 20_grant_knowledge.sh, before any B test. Stops Phase B unless the grant is exactly
# DATA_Knowledge_Read_Only + Knowledge User on top of the baseline, and record access is as designed:
# 000001004 readable; 000001013 and 000001007 (Campus_Services) not readable.
# Caveat: UserRecordAccess may not apply data category visibility; B4-B6 (panel + 99_phase_check.sh B) are the real test.
. "$(dirname "$0")/common.sh"
python3 - "$STATE" "$(q "SELECT PermissionSet.Name FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID'")" "$(q "SELECT UserPermissionsKnowledgeUser FROM User WHERE Id='$RUSER_ID'")" "$(q "SELECT RecordId, HasReadAccess FROM UserRecordAccess WHERE UserId='$RUSER_ID' AND RecordId IN ('ka0jV000000nIDXQA2','ka0jV000000nIFBQA2','ka0jV000000nIFCQA2')")" <<'PY'
import json,sys
st,psa,usr,ura=sys.argv[1],*map(json.loads,sys.argv[2:5])
base=sorted(r['PermissionSet']['Name'] for r in json.load(open(st+'/baseline_psa.json'))['result']['records'])
now=sorted(r['PermissionSet']['Name'] for r in psa['result']['records'])
acc={r['RecordId']:r['HasReadAccess'] for r in ura['result']['records']}
chk=[("Assignments = baseline + DATA_Knowledge_Read_Only only", now==sorted(base+['DATA_Knowledge_Read_Only'])),
     ("Knowledge User on", usr['result']['records'][0]['UserPermissionsKnowledgeUser'] is True),
     ("000001004 Merit renewal readable", acc.get('ka0jV000000nIDXQA2') is True),
     ("000001013 Parking (Campus_Services) NOT readable", acc.get('ka0jV000000nIFBQA2') is False),
     ("000001007 Library fine (Campus_Services) NOT readable", acc.get('ka0jV000000nIFCQA2') is False)]
for n,ok in chk: print(("PASS " if ok else "FAIL ")+n)
print("Assigned now:",now)
ok=all(o for _,o in chk); print("PHASE B GATE:", "PASS - B tests may start" if ok else "FAIL - STOP: run 30_restore.sh, 90_rollback_v21.sh, 97_trace_off.sh"); sys.exit(0 if ok else 1)
PY
