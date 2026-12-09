#!/bin/bash
# CHANGES THE ORG. ALWAYS runs at the end of the window (unless Lal separately approves permanent release of v24),
# and immediately on any security failure. Re-activates v21; activation makes v24 Inactive.
# --version 21 is mandatory: with --json and no --version the CLI activates the LATEST version (v24).
# Never use `sf agent deactivate`: it would leave the agent with no Active version.
. "$(dirname "$0")/common.sh"
sf agent activate --api-name $AGENT --version $RELEASED --target-org $O --json | python3 -c "import json,sys;d=json.load(sys.stdin);print('activate status',d.get('status'),d.get('message',''))"
A=$(active_versions); echo "Active version(s): $A"
if [ "$A" = "$RELEASED" ]; then now > "$STATE/v21_restored_utc"; echo "Rollback: PASS (v$CANDIDATE now $(version_status $CANDIDATE))"
else echo "Rollback: FAIL. Retry this script once; if it fails again activate v21 in Setup > Agentforce Agents > Contact_Read_Agent > v21 > Activate"; exit 1; fi
