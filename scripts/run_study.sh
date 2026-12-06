#!/usr/bin/env bash
# Run the purity x depth grid for the given seeds. Mixture BAMs are deleted after each seed;
# calls and scores are kept.
# Usage: scripts/run_study.sh SEED...
set -euo pipefail
cd "$(dirname "$0")/.."
ref=$PWD/data/ref_giab/GRCh38_GIABv3_no_alt_analysis_set_maskedGRC_decoys_MAP2K3_KMT2C_KCNJ18.fasta
for seed in "$@"; do
    uv run --no-sync nextflow run study.nf -resume --seed "$seed" \
        --truth data/hg008/HG008-T_somatic_smvar_benchmark_v0.4_GRCh38_tumorvariants.vcf.gz \
        --bed data/hg008/HG008-T_somatic_smvar_benchmark_v0.4_GRCh38_all.bed \
        --fasta "$ref" --outdir results/study
    uv run --no-sync nextflow log last -f 'process,workdir' | awk -F'\t' '$1=="MIX"{print $2}' | xargs -r rm -rf
done
