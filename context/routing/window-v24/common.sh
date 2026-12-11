# Shared settings for the v24 supervised Lightning window (prepared 2026-12-09). Source, don't run.
O=orgfarm-232477b490-dev-ed
AGENT=Contact_Read_Agent
CANDIDATE=24            # 0X9jV000001EEP7SAO
RELEASED=21             # 0X9jV000001DzwLSAS, the rollback target
RUSER=cra.uat.restricted@00djv000003bvbruaw.example
RUSER_ID=005jV000003sYUPQA2
TRACE_LEVEL=CRA_P6_Trace   # existing DebugLevel 7dljV000001H3KHQA0
KIT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# State (baseline, timestamps, logs) must survive a continuation run: export STATE to a folder that persists
# (e.g. the session working folder) before 00_precheck.sh. Default is the gitignored state/ folder in the kit.
STATE=${STATE:-$KIT/state}
mkdir -p "$STATE"; STATE=$(cd "$STATE" && pwd)
# sf agent commands must run inside an SFDX project, so every script runs from the repository root.
REPO_ROOT=$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel) && cd "$REPO_ROOT" || { echo "STOP: cannot find the repository root"; exit 1; }
[ -f sfdx-project.json ] || { echo "STOP: sfdx-project.json not found in $REPO_ROOT"; exit 1; }
q(){ sf data query --target-org $O --query "$1" --json 2>/dev/null; }
qt(){ sf data query --target-org $O --use-tooling-api --query "$1" --json 2>/dev/null; }
now(){ date -u +%Y-%m-%dT%H:%M:%SZ; }
active_versions(){ q "SELECT VersionNumber FROM BotVersion WHERE BotDefinition.DeveloperName='$AGENT' AND Status='Active'" | python3 -c "import json,sys;print(' '.join(str(r['VersionNumber']) for r in json.load(sys.stdin)['result']['records']))"; }
version_status(){ q "SELECT Status FROM BotVersion WHERE BotDefinition.DeveloperName='$AGENT' AND VersionNumber=$1" | python3 -c "import json,sys;r=json.load(sys.stdin)['result']['records'];print(r[0]['Status'] if r else 'missing')"; }
