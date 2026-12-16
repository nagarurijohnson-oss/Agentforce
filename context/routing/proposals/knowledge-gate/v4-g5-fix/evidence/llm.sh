#!/bin/bash
# usage: llm.sh <prompt_file> <out>
jq -n --rawfile p "$1" '{promptTextorId:$p,provider:"OpenAI",additionalConfig:{applicationName:"PromptTemplateGenerationsInvocable",model:"sfdc_ai__DefaultGPT4Omni"}}' > /tmp/build-b51a6ffe-1162-447e-9b59-6e18e92c9462/.cache/l.$$.json
sf api request rest "/services/data/v66.0/einstein/llm/prompt/generations" --method POST --body @/tmp/build-b51a6ffe-1162-447e-9b59-6e18e92c9462/.cache/l.$$.json -o orgfarm-232477b490-dev-ed > $2 2>&1
rm -f /tmp/build-b51a6ffe-1162-447e-9b59-6e18e92c9462/.cache/l.$$.json
