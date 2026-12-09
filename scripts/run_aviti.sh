#!/usr/bin/env bash
# Purity x depth grid on GIAB Element AVITI data (HG002 "tumour" 89x, HG003 "normal" 88x), chr20, GIABv3 reference.
# Normal 88x -> 30x matched normal + 58x dilution pool; tumour depths 60, 30, 15x. Same truth as the Illumina trio.
# Mixture BAMs are deleted after each seed. Usage: scripts/run_aviti.sh SEED...
set -euo pipefail
cd "$(dirname "$0")/.."
for seed in "$@"; do
    uv run --no-sync nextflow run study.nf -resume --seed "$seed" \
        --bams results/aviti/bams.tsv --truth data/trio/truth.vcf.gz --bed data/trio/bench.bed \
        --fasta "$PWD/data/ref_giab/GRCh38_GIABv3_no_alt_analysis_set_maskedGRC_decoys_MAP2K3_KMT2C_KCNJ18.fasta" \
        --tumour_depth 89 --normal_depth 88 --matched_depth 30 --depths 60,30,15 --call_in_bed true --outdir results/aviti
    uv run --no-sync nextflow log last -f 'process,workdir' | awk -F'\t' '$1=="MIX"{print $2}' | xargs -r rm -rf
done
