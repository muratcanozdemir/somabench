#!/usr/bin/env bash
# Purity x depth grid on the GIAB trio (HG002 "tumour", HG003 "normal"), chr20. Mixture BAMs are deleted after each seed.
# Usage: scripts/run_trio.sh SEED...
set -euo pipefail
cd "$(dirname "$0")/.."
for seed in "$@"; do
    uv run --no-sync nextflow run study.nf -resume --seed "$seed" \
        --bams results/trio/bams.tsv --truth data/trio/truth.vcf.gz --bed data/trio/bench.bed \
        --fasta "$PWD/data/ref_hs38d1/ref.fa" --tumour_depth 282 --normal_depth 287 --call_in_bed true --outdir results/trio
    uv run --no-sync nextflow log last -f 'process,workdir' | awk -F'\t' '$1=="MIX"{print $2}' | xargs -r rm -rf
done
