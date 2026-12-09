# Shared settings for the v24 supervised Lightning window (prepared 2026-12-09). Source, don't run.
O=orgfarm-232477b490-dev-ed
AGENT=Contact_Read_Agent
CANDIDATE=24            # 0X9jV000001EEP7SAO
RELEASED=21             # 0X9jV000001DzwLSAS, the rollback target
RUSER=cra.uat.restricted@00djv000003bvbruaw.example
RUSER_ID=005jV000003sYUPQA2
TRACE_LEVEL=CRA_P6_Trace   # existing DebugLevel 7dljV000001H3KHQA0
STATE=${STATE:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/state}
mkdir -p "$STATE"
q(){ sf data query --target-org $O --query "$1" --json 2>/dev/null; }
qt(){ sf data query --target-org $O --use-tooling-api --query "$1" --json 2>/dev/null; }
now(){ date -u +%Y-%m-%dT%H:%M:%SZ; }
active_versions(){ q "SELECT VersionNumber FROM BotVersion WHERE BotDefinition.DeveloperName='$AGENT' AND Status='Active'" | python3 -c "import json,sys;print(' '.join(str(r['VersionNumber']) for r in json.load(sys.stdin)['result']['records']))"; }
version_status(){ q "SELECT Status FROM BotVersion WHERE BotDefinition.DeveloperName='$AGENT' AND VersionNumber=$1" | python3 -c "import json,sys;r=json.load(sys.stdin)['result']['records'];print(r[0]['Status'] if r else 'missing')"; }
