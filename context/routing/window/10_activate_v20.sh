#!/bin/bash
# CHANGES THE ORG. Run only after the window start is authorized: ./10_activate_v20.sh AUTHORIZED
. "$(dirname "$0")/common.sh"
[ "$1" = "AUTHORIZED" ] || { echo "Refusing: pass AUTHORIZED once the start is authorized"; exit 1; }
[ -f "$STATE/baseline_psa.json" ] || { echo "Run 00_precheck.sh first"; exit 1; }
S=$(q "SELECT Status FROM BotVersion WHERE BotDefinition.DeveloperName='$AGENT' AND VersionNumber=20" | python3 -c "import json,sys;r=json.load(sys.stdin)['result']['records'];print(r[0]['Status'] if r else 'missing')")
[ "$S" = "Inactive" ] || { echo "STOP: v20 is $S, expected Inactive"; exit 1; }
sf agent activate --api-name $AGENT --version 20 --target-org $O --json | python3 -c "import json,sys;d=json.load(sys.stdin);print('status',d.get('status'))"
A=$(active_versions); echo "Active version(s): $A"; [ "$A" = "20" ] || { echo "STOP: v20 not the only active version — run 90_rollback_v16.sh"; exit 1; }
date -u +%Y-%m-%dT%H:%M:%SZ > "$STATE/v20_activated_utc"
