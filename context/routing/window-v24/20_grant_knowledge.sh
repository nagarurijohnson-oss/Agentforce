#!/bin/bash
# CHANGES THE ORG: TEMPORARY permission grant. Needs its OWN approval (Phase B), separate from the window start.
#   ./20_grant_knowledge.sh PHASE_B_APPROVED
# Grants DATA_Knowledge_Read_Only (Knowledge__kav Read + Allow View Knowledge) and Knowledge User. No category visibility,
# no Case, Opportunity, data-space or custom permission is granted. 30_restore.sh removes it.
. "$(dirname "$0")/common.sh"
[ "$1" = "PHASE_B_APPROVED" ] || { echo "Refusing: Phase B (temporary Knowledge grant) needs separate approval"; exit 1; }
[ -f "$STATE/baseline_psa.json" ] || { echo "Run 00_precheck.sh first"; exit 1; }
sf org assign permset --name DATA_Knowledge_Read_Only --on-behalf-of $RUSER --target-org $O --json | python3 -c "import json,sys;d=json.load(sys.stdin);print('assign', d.get('status'), d.get('message',''))"
sf data update record --sobject User --record-id $RUSER_ID --values "UserPermissionsKnowledgeUser=true" --target-org $O --json | python3 -c "import json,sys;d=json.load(sys.stdin);print('Knowledge User:', d.get('status'), d.get('message',''))"
now > "$STATE/phase_b_granted_utc"
"$(dirname "$0")/stagecheck.sh" phase-b
