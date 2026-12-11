#!/bin/bash
# CHANGES THE ORG. Run only after the supervised window is authorized: ./10_activate_v24.sh AUTHORIZED
# --version is mandatory: with --json and no --version the CLI activates the LATEST version.
. "$(dirname "$0")/common.sh"
[ "$1" = "AUTHORIZED" ] || { echo "Refusing: pass AUTHORIZED once the window is authorized"; exit 1; }
[ -f "$STATE/baseline_psa.json" ] || { echo "Run 00_precheck.sh first"; exit 1; }
[ "$(active_versions)" = "$RELEASED" ] || { echo "STOP: v$RELEASED is not the only Active version"; exit 1; }
[ "$(version_status $CANDIDATE)" = "Inactive" ] || { echo "STOP: v$CANDIDATE is not Inactive"; exit 1; }
sf agent activate --api-name $AGENT --version $CANDIDATE --target-org $O --json | python3 -c "import json,sys;d=json.load(sys.stdin);print('activate status',d.get('status'),d.get('message',''))"
A=$(active_versions); echo "Active version(s): $A"
[ "$A" = "$CANDIDATE" ] || { echo "STOP: v$CANDIDATE is not the only Active version. Run 90_rollback_v21.sh"; exit 1; }
now > "$STATE/v24_activated_utc"; echo "v$CANDIDATE active at $(cat $STATE/v24_activated_utc)"
