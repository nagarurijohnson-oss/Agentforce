#!/bin/bash
# CHANGES THE ORG (temporary, approved 2026-12-03). Stage: case-read | case-create | knowledge | knowledge-dataspace
. "$(dirname "$0")/common.sh"
case "$1" in
  case-read)   sf org assign permset --name DATA_Case_Read_Only --on-behalf-of $RUSER --target-org $O --json >/dev/null ;;
  case-create) sf org assign permset --name DATA_Case_Create --on-behalf-of $RUSER --target-org $O --json >/dev/null ;;
  knowledge)   sf org assign permset --name DATA_Knowledge_Read_Only --on-behalf-of $RUSER --target-org $O --json >/dev/null
               sf data update record --sobject User --record-id $RUSER_ID --values "UserPermissionsKnowledgeUser=true" --target-org $O --json | python3 -c "import json,sys;d=json.load(sys.stdin);print('Knowledge User update:', d.get('status'), d.get('message',''))" ;;
  knowledge-dataspace) sf org assign permset --name SYS_Knowledge_Default_DataSpace --on-behalf-of $RUSER --target-org $O --json >/dev/null ;;  # R8 fallback only
  *) echo "usage: 20_grant.sh case-read|case-create|knowledge|knowledge-dataspace"; exit 1 ;;
esac
q "SELECT PermissionSet.Name FROM PermissionSetAssignment WHERE AssigneeId='$RUSER_ID'" | python3 -c "import json,sys;print('Now assigned:', sorted(r['PermissionSet']['Name'] for r in json.load(sys.stdin)['result']['records']))"
