#!/bin/bash
Q=$1; O=$2; B=/tmp/build-b51a6ffe-1162-447e-9b59-6e18e92c9462/.cache/b21.$$.json
jq -n --arg q "$Q" '{isPreview:false,inputParams:{valueMap:{"Input:question":{value:$q}}},additionalConfig:{applicationName:"PromptBuilderPreview"}}' > $B
sf api request rest "/services/data/v66.0/einstein/prompt-templates/CRA_Knowledge_Answer/generations" --method POST --body @$B -o orgfarm-232477b490-dev-ed > $O 2>&1; rm -f $B
