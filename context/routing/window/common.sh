# Shared settings for the CRA validation window (v21 since 2026-12-07). Source, don't run.
O=orgfarm-232477b490-dev-ed
AGENT=Contact_Read_Agent
RUSER=cra.uat.restricted@00djv000003bvbruaw.example
RUSER_ID=005jV000003sYUPQA2
TEMP_SETS="DATA_Case_Read_Only DATA_Case_Create DATA_Knowledge_Read_Only"
STATE=${STATE:-$(dirname "$0")/state}
mkdir -p "$STATE"
q(){ sf data query --target-org $O --query "$1" --json 2>/dev/null; }
active_versions(){ q "SELECT VersionNumber, Status FROM BotVersion WHERE BotDefinition.DeveloperName='$AGENT' AND Status='Active'" | python3 -c "import json,sys;print(' '.join(str(r['VersionNumber']) for r in json.load(sys.stdin)['result']['records']))"; }
