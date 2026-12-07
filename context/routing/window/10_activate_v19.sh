#!/bin/bash
# CHANGES THE ORG. Run only after the window start is authorized: ./10_activate_v19.sh AUTHORIZED
. "$(dirname "$0")/common.sh"
[ "$1" = "AUTHORIZED" ] || { echo "Refusing: pass AUTHORIZED once the start is authorized"; exit 1; }
[ -f "$STATE/baseline_psa.json" ] || { echo "Run 00_precheck.sh first"; exit 1; }
sf agent activate --api-name $AGENT --version 19 --target-org $O --json | python3 -c "import json,sys;d=json.load(sys.stdin);print('status',d.get('status'))"
A=$(active_versions); echo "Active version(s): $A"; [ "$A" = "19" ] || { echo "STOP: v19 not the only active version — run 90_rollback_v16.sh"; exit 1; }
date -u +%Y-%m-%dT%H:%M:%SZ > "$STATE/v19_activated_utc"
