#!/bin/bash
# Read-only. Cases created and non-Case records changed since the window started.
. "$(dirname "$0")/common.sh"
T=$(cat "$STATE/window_start_utc")
echo "Window start (UTC): $T"
q "SELECT CaseNumber, Subject, Contact.Name, CreatedBy.Username FROM Case WHERE CreatedDate >= $T ORDER BY CaseNumber" | python3 -c "import json,sys;[print('Case created:',r['CaseNumber'],r['Subject'],(r.get('Contact') or {}).get('Name'),r['CreatedBy']['Username']) for r in json.load(sys.stdin)['result']['records']]"
for o in Contact Account Opportunity; do
  n=$(q "SELECT COUNT() FROM $o WHERE LastModifiedDate >= $T" | python3 -c "import json,sys;print(json.load(sys.stdin)['result']['totalSize'])")
  echo "$o modified since start: $n (expected 0)"
done
q "SELECT CaseNumber, Status FROM Case WHERE CaseNumber IN ('00001033','00001034','00001035','00001036','00001037','00001038','00001039','00001040','00001041')" | python3 -c "import json,sys;[print('Existing test Case:',r['CaseNumber'],r['Status']) for r in json.load(sys.stdin)['result']['records']]"
echo "Active version(s): $(active_versions)"
