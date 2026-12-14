#!/bin/bash
# CHANGES THE ORG (logging only, not a permission). Run only after the window is authorized: ./05_trace_on.sh AUTHORIZED
# Optional 2nd arg: minutes (default 90). Adds a USER_DEBUG trace flag on cra.uat.restricted using the existing debug level CRA_P6_Trace.
. "$(dirname "$0")/common.sh"
[ "$1" = "AUTHORIZED" ] || { echo "Refusing: pass AUTHORIZED once the window is authorized"; exit 1; }
DL=$(qt "SELECT Id FROM DebugLevel WHERE DeveloperName='$TRACE_LEVEL'" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['records'][0]['Id'])")
MIN=${2:-90}; END=$(date -u -d "+$MIN minutes" +%Y-%m-%dT%H:%M:%SZ)
sf data create record --use-tooling-api --sobject TraceFlag --target-org $O --json \
  --values "TracedEntityId=$RUSER_ID DebugLevelId=$DL LogType=USER_DEBUG StartDate=$(now) ExpirationDate=$END" \
  | python3 -c "import json,sys;d=json.load(sys.stdin);print('TraceFlag', d.get('result',{}).get('id'), d.get('message',''))" | tee "$STATE/traceflag.txt"
