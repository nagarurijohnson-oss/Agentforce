#!/bin/bash
# usage: run.sh <template> <outdir>  -- runs every question in qs.txt, 12 calls at a time
T=$1; O=$2; mkdir -p $O; n=0
while IFS='|' read -r id k exp q; do
  for i in $(seq 1 $k); do
    bash gen.sh $T "$q" allowed_restricted.txt "$O/${id}_$i.json" & n=$((n+1))
    if (( n % 12 == 0 )); then wait; fi
  done
done < qs.txt
wait
