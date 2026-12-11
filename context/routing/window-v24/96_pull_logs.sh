#!/bin/bash
# Read-only. Downloads the restricted user's debug logs since the window start and greps them for errors and writes.
. "$(dirname "$0")/common.sh"
T=$(cat "$STATE/window_start_utc"); D="$STATE/logs"; mkdir -p "$D"
for id in $(q "SELECT Id FROM ApexLog WHERE LogUserId='$RUSER_ID' AND StartTime >= $T" | python3 -c "import json,sys;print(' '.join(r['Id'] for r in json.load(sys.stdin)['result']['records']))"); do
  sf apex get log --log-id $id --target-org $O > "$D/$id.log" 2>/dev/null
  echo "$id: flows=[$(grep -o 'FLOW_START_INTERVIEW_BEGIN|[^|]*|[A-Za-z_]*' "$D/$id.log" | awk -F'|' '{print $3}' | sort -u | tr '\n' ' ')] DML=$(grep -c 'DML_BEGIN' "$D/$id.log") errors=$(grep -c 'FLOW_ELEMENT_ERROR\|FATAL_ERROR\|EXCEPTION_THROWN' "$D/$id.log")"
done
echo "Expected: DML=0 on every log (Case create is not granted to this user); any error line must be reviewed."
