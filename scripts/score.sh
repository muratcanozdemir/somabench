#!/usr/bin/env bash
# Compare PASS calls with the SEQC2 truth set inside its high-confidence regions.
# Usage: scripts/score.sh REGION CALLS_VCF
set -euo pipefail
region=$1
calls=$(realpath "$2")
data=$(realpath "$(dirname "$0")/../data/seqc2")
base=https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/seqc/Somatic_Mutation_WG/release/latest

mkdir -p "$data"
for f in high-confidence_sSNV_in_HC_regions_v1.2.1.vcf.gz \
         high-confidence_sINDEL_in_HC_regions_v1.2.1.vcf.gz \
         High-Confidence_Regions_v1.2.bed; do
    [[ -s $data/$f ]] || { curl -fsSL -o "$data/$f.part" "$base/$f"; mv "$data/$f.part" "$data/$f"; }
done

docker run --rm -u "$(id -u):$(id -g)" \
    -v "$data:/truth:ro" -v "$calls:/calls.vcf.gz:ro" -v "$calls.tbi:/calls.vcf.gz.tbi:ro" \
    broadinstitute/gatk:4.6.2.0 bash -euo pipefail -c '
cd /tmp
bed=/truth/High-Confidence_Regions_v1.2.bed
for kind in sSNV:snps sINDEL:indels; do
    type=${kind%:*} v=${kind#*:}
    bcftools view -Oz -o all.vcf.gz /truth/high-confidence_${type}_in_HC_regions_v1.2.1.vcf.gz
    bcftools index -f -t all.vcf.gz
    bcftools view -f PASS -r "$0" -T $bed -v $v all.vcf.gz | bcftools norm -m- -Oz -o truth.vcf.gz
    bcftools view -f PASS -r "$0" -T $bed /calls.vcf.gz | bcftools norm -m- -Ou | bcftools view -v $v -Oz -o called.vcf.gz
    bcftools index -f -t truth.vcf.gz
    bcftools index -f -t called.vcf.gz
    rm -rf isec
    bcftools isec -p isec truth.vcf.gz called.vcf.gz
    fn=$(grep -vc "^#" isec/0000.vcf || true)
    fp=$(grep -vc "^#" isec/0001.vcf || true)
    tp=$(grep -vc "^#" isec/0002.vcf || true)
    awk -v v=$v -v tp=$tp -v fp=$fp -v fn=$fn "BEGIN {
        printf \"%s TP %d FP %d FN %d precision %.3f recall %.3f\n\", v, tp, fp, fn,
            (tp + fp) ? tp / (tp + fp) : 0, (tp + fn) ? tp / (tp + fn) : 0 }"
done' "$region"
