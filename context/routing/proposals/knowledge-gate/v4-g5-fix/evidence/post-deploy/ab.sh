cd "$(dirname "$0")/.."
for v in live:post/preview_p1.txt tested:q1.v5.txt fixapos:post/p1_fixapos.txt; do n=${v%%:*}; f=${v#*:}; for i in 1 2 3 4 5; do bash llm.sh $f post/ab_${n}_$i.json & done; done; wait
for f in post/ab_*.json; do echo "$f $(jq -r '.generationDetails.generations[0].content // .generations[0].text // .' $f | head -c 70 | tr '\n' ' ')"; done
