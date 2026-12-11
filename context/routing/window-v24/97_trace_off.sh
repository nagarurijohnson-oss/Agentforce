#!/bin/bash
# CHANGES THE ORG (logging only). Deletes the trace flag created by 05_trace_on.sh. Run at the end of the window.
. "$(dirname "$0")/common.sh"
ID=$(awk '{print $2}' "$STATE/traceflag.txt" 2>/dev/null)
[ -n "$ID" ] && [ "$ID" != "None" ] && sf data delete record --use-tooling-api --sobject TraceFlag --record-id $ID --target-org $O --json >/dev/null && echo "removed trace flag $ID"
# Fallback if state/traceflag.txt was lost between runs: the baseline has no live trace on the restricted user,
# so any live one is the window's. Deletes trace flags only (logging), never permissions.
for L in $(qt "SELECT Id FROM TraceFlag WHERE TracedEntityId='$RUSER_ID' AND ExpirationDate > $(now)" | python3 -c "import json,sys;print(' '.join(r['Id'] for r in json.load(sys.stdin)['result']['records']))"); do
  sf data delete record --use-tooling-api --sobject TraceFlag --record-id $L --target-org $O --json >/dev/null && echo "removed live trace flag $L"
done
qt "SELECT Id, ExpirationDate FROM TraceFlag WHERE TracedEntityId='$RUSER_ID' AND ExpirationDate > $(now)" | python3 -c "import json,sys;r=json.load(sys.stdin)['result']['records'];print('Live trace flags on restricted user:',len(r),'(expected 0)')"
