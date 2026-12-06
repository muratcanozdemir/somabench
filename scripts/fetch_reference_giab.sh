#!/usr/bin/env bash
# GIAB GRCh38 reference recommended for the HG008 benchmark; builds the bwa index locally.
set -euo pipefail
dir=$(realpath "$(dirname "$0")/..")/data/ref_giab
name=GRCh38_GIABv3_no_alt_analysis_set_maskedGRC_decoys_MAP2K3_KMT2C_KCNJ18.fasta
base=https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/release/references/GRCh38
mkdir -p "$dir"
cd "$dir"
if [[ ! -s $name ]]; then
    curl -fsSL -o "$name.gz" "$base/$name.gz"
    gunzip "$name.gz"
fi
run() { docker run --rm -u "$(id -u):$(id -g)" -v "$dir:/ref" -w /ref "$@"; }
[[ -s $name.fai ]] || run somabench-align:0.1 samtools faidx "$name"
[[ -s ${name%.fasta}.dict ]] || run broadinstitute/gatk:4.6.2.0 gatk CreateSequenceDictionary -R "$name"
[[ -s $name.sa ]] || run --memory 9g somabench-align:0.1 bwa index "$name"
