#!/usr/bin/env bash
# Purity x depth grid on SEQC2 HCC1395 chr20 (tumour 72x, normal 61x: 30x matched normal, 31x dilution pool,
# so only depths up to 30x). Mixture BAMs are deleted after each seed.
# Usage: scripts/run_seqc2.sh SEED...
set -euo pipefail
cd "$(dirname "$0")/.."
for seed in "$@"; do
    uv run --no-sync nextflow run study.nf -resume --seed "$seed" \
        --bams results/seqc2/bams.tsv --truth data/seqc2/chr20/truth.vcf.gz --bed data/seqc2/chr20/bench.bed \
        --fasta "$PWD/data/ref/GCA_000001405.15_GRCh38_no_alt_analysis_set.fna" \
        --tumour_depth 72 --normal_depth 61 --matched_depth 30 --depths 30,15 --call_in_bed true --outdir results/seqc2
    uv run --no-sync nextflow log last -f 'process,workdir' | awk -F'\t' '$1=="MIX"{print $2}' | xargs -r rm -rf
done
