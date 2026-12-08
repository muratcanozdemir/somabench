#!/usr/bin/env bash
# The trio BAMs have no read groups. Add RG tumour (HG002) and normal (HG003), then drop the untagged copies
# (scripts/fetch_trio.sh fetches them again). Writes results/trio/bams.tsv for study.nf.
set -euo pipefail
cd "$(dirname "$0")/.."
D=$PWD/data/trio; mkdir -p results/trio
run() { docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:$PWD" -w "$PWD" somabench-align:0.1 "$@"; }
for p in HG002:tumour HG003:normal; do
  h=${p%%:*}; s=${p#*:}
  [ -s $D/$s.bam ] || { run samtools addreplacerg -@ 4 -m overwrite_all -r "@RG\tID:$s\tSM:$s\tPL:ILLUMINA\tLB:$s" -o $D/$s.bam $D/$h.chr20.bam
                        run samtools index -@ 4 $D/$s.bam; }
  rm -f $D/$h.chr20.bam $D/$h.chr20.bam.bai
done
printf 'normal\t%s\ntumour\t%s\n' $D/normal.bam $D/tumour.bam > results/trio/bams.tsv
