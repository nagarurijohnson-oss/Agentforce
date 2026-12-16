#!/bin/bash
# usage: gen.sh <template> <question> <allowed_file> <outfile>
T=$1; Q=$2; A=$(cat $3); O=$4
jq -n --arg q "$Q" --arg a "$A" '{isPreview:false,inputParams:{valueMap:{"Input:question":{value:$q},"Input:allowed_ids":{value:$a}}},additionalConfig:{applicationName:"PromptBuilderPreview"}}' > /tmp/build-b51a6ffe-1162-447e-9b59-6e18e92c9462/.cache/body.$$.json
sf api request rest "/services/data/v66.0/einstein/prompt-templates/$T/generations" --method POST --body @/tmp/build-b51a6ffe-1162-447e-9b59-6e18e92c9462/.cache/body.$$.json -o orgfarm-232477b490-dev-ed > $O 2>&1
rm -f /tmp/build-b51a6ffe-1162-447e-9b59-6e18e92c9462/.cache/body.$$.json
