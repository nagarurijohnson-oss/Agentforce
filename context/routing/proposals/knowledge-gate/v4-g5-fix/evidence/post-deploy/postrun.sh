#!/bin/bash
# Post-deploy checks of CRA_Knowledge_Answer_Gated _4 (restricted allowed list).
cd "$(dirname "$0")"
mkdir -p post
cat > post/qs.txt <<'EOF'
p0|What are the Merit renewal requirements?
p1|What are the Graduate renewal requirements?
p2|What are the renewal requirements?
p3|When is the STEM deadline?
p4|When is the deadline?
p5|What are the merit renewal requirements?
EOF
sed 's/^/r/' rq.idx >> post/qs.txt
while IFS='|' read -r id q; do
  case $id in p*) n=5;; *) n=3;; esac
  for i in $(seq 1 $n); do
    bash gen.sh CRA_Knowledge_Answer_Gated "$q" allowed_restricted.txt "post/${id}_$i.json" &
  done
done < post/qs.txt
wait
ls post/*.json | wc -l
