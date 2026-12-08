#!/usr/bin/env bash
# The trio BAMs are coordinate-sorted but their header says SO:unsorted, which makes samtools merge misorder reads.
# Fix the header in place.
set -euo pipefail
cd "$(dirname "$0")/.."
for s in tumour normal; do
  docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:$PWD" -w "$PWD/data/trio" somabench-align:0.1 bash -c "
    samtools reheader -c 'sed s/SO:unsorted/SO:coordinate/' $s.bam > $s.fixed.bam &&
    samtools index -@ 4 $s.fixed.bam && mv $s.fixed.bam $s.bam && mv $s.fixed.bam.bai $s.bam.bai &&
    samtools view -H $s.bam | head -1"
done
