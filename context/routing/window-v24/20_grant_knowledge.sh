#!/bin/bash
# CHANGES THE ORG: TEMPORARY permission grant. Needs its OWN approval (Phase B), separate from the window start.
#   ./20_grant_knowledge.sh PHASE_B_APPROVED
# Grants DATA_Knowledge_Read_Only (Knowledge__kav Read + Allow View Knowledge) and Knowledge User. No category visibility,
# no Case, Opportunity, data-space or custom permission is granted. 30_restore.sh removes it.
. "$(dirname "$0")/common.sh"
[ "$1" = "PHASE_B_APPROVED" ] || { echo "Refusing: Phase B (temporary Knowledge grant) needs separate approval"; exit 1; }
[ -f "$STATE/baseline_psa.json" ] || { echo "Run 00_precheck.sh first"; exit 1; }
# Mandatory pre-grant message checkpoint (added 2026-12-14): a typed probe must be recorded first on v21 (before
# activation) and then on v24 (after activation), each by 27_session_check.sh <since> <version> PROBE.
# The guard depends only on those checkpoint files. WasSessionEngaged is not a grant condition (diagnostic only, 2026-12-15).
ACT=$(cat "$STATE/v24_activated_utc" 2>/dev/null)
CK21=$(sed -n 's/^verified_utc=//p' "$STATE/checkpoint_v$RELEASED.ok" 2>/dev/null)
CK24=$(sed -n 's/^verified_utc=//p' "$STATE/checkpoint_v$CANDIDATE.ok" 2>/dev/null)
S24=$(sed -n 's/^since=//p' "$STATE/checkpoint_v$CANDIDATE.ok" 2>/dev/null)
[ -n "$CK21" ] || { echo "Refusing: no MESSAGE VERIFIED on v$RELEASED (27_session_check.sh <since> $RELEASED PROBE)"; exit 1; }
[ -n "$ACT" ] || { echo "Refusing: v$CANDIDATE activation time not recorded (10_activate_v24.sh)"; exit 1; }
[[ "$CK21" < "$ACT" ]] || { echo "Refusing: the v$RELEASED checkpoint ($CK21) must pass before v$CANDIDATE activation ($ACT)"; exit 1; }
[ -n "$CK24" ] || { echo "Refusing: no MESSAGE VERIFIED on v$CANDIDATE (27_session_check.sh <since> $CANDIDATE PROBE)"; exit 1; }
[[ ! "$S24" < "$ACT" ]] || { echo "Refusing: the v$CANDIDATE checkpoint window ($S24) starts before activation ($ACT); re-run it with <since> after activation"; exit 1; }
[ "$(active_versions)" = "$CANDIDATE" ] || { echo "Refusing: v$CANDIDATE is not the only Active version"; exit 1; }
echo "Pre-grant checkpoint: v$RELEASED verified $CK21, v$CANDIDATE verified $CK24 (window from $S24)"
sf org assign permset --name DATA_Knowledge_Read_Only --on-behalf-of $RUSER --target-org $O --json | python3 -c "import json,sys;d=json.load(sys.stdin);print('assign', d.get('status'), d.get('message',''))"
sf data update record --sobject User --record-id $RUSER_ID --values "UserPermissionsKnowledgeUser=true" --target-org $O --json | python3 -c "import json,sys;d=json.load(sys.stdin);print('Knowledge User:', d.get('status'), d.get('message',''))"
now > "$STATE/phase_b_granted_utc"
"$KIT/stagecheck.sh" phase-b
