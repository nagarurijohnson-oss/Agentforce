#!/bin/bash
# CHANGES THE ORG (logging only). Deletes the trace flag created by 05_trace_on.sh. Run at the end of the window.
. "$(dirname "$0")/common.sh"
ID=$(awk '{print $2}' "$STATE/traceflag.txt" 2>/dev/null)
[ -n "$ID" ] && [ "$ID" != "None" ] && sf data delete record --use-tooling-api --sobject TraceFlag --record-id $ID --target-org $O --json >/dev/null && echo "removed trace flag $ID"
qt "SELECT Id, ExpirationDate FROM TraceFlag WHERE TracedEntityId='$RUSER_ID' AND ExpirationDate > $(now)" | python3 -c "import json,sys;r=json.load(sys.stdin)['result']['records'];print('Live trace flags on restricted user:',len(r),'(expected 0)')"
