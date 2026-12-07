#!/bin/bash
# CHANGES THE ORG. Always runs at the end of the window, whatever the results.
. "$(dirname "$0")/common.sh"
# --version 16 is mandatory: without it, --json activates the latest version (v21).
sf agent activate --api-name $AGENT --version 16 --target-org $O --json | python3 -c "import json,sys;d=json.load(sys.stdin);print('status',d.get('status'))"
A=$(active_versions); echo "Active version(s): $A"
[ "$A" = "16" ] && echo "Rollback: PASS" || { echo "Rollback: FAIL — retry this script; never run sf agent deactivate"; exit 1; }
