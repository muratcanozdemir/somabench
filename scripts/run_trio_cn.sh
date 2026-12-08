#!/usr/bin/env bash
# Purity x depth grid on the GIAB Chinese trio (HG005 "tumour" 315x, HG006 "normal" 106x), chr20.
# Normal 106x -> 30x matched normal + 76x dilution pool; tumour depths 60, 30, 15x.
# Mixture BAMs are deleted after each seed. Usage: scripts/run_trio_cn.sh SEED...
set -euo pipefail
cd "$(dirname "$0")/.."
for seed in "$@"; do
    uv run --no-sync nextflow run study.nf -resume --seed "$seed" \
        --bams results/trio_cn/bams.tsv --truth data/trio_cn/truth.vcf.gz --bed data/trio_cn/bench.bed \
        --fasta "$PWD/data/ref_hs38d1/ref.fa" --tumour_depth 315 --normal_depth 106 --matched_depth 30 \
        --depths 60,30,15 --call_in_bed true --outdir results/trio_cn
    uv run --no-sync nextflow log last -f 'process,workdir' | awk -F'\t' '$1=="MIX"{print $2}' | xargs -r rm -rf
done
