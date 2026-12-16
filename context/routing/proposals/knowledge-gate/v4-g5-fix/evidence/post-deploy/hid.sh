cd "$(dirname "$0")/.."
i=0
while IFS='|' read -r id q; do for n in 1 2 3; do bash gen.sh CRA_Knowledge_Answer_Gated "$q" allowed_restricted.txt post/${id}_$n.json & done; done <<'Q'
h1|How do I appeal a library fine?
h2|How do I renew my campus parking permit?
h3|What is the campus address?
Q
wait
for f in post/h*_?.json; do t=$(jq -r '.generations[0].text // "ERR"' $f); leak=$(echo "$t" | grep -c -i "ka0jV000000nIFC\|ka0jV000000nIFB\|000001007\|000001013\|library fine\|parking"); echo "$f leak=$leak | $(echo $t | head -c 120)"; done
