#!/usr/bin/env bash
# One chr20 truth VCF (SNV + indel, PASS only) from the SEQC2 v1.2.1 files, plus the chr20 high-confidence BED.
# SEQC2 truth has no allele fractions, so FORMAT/VAF is a placeholder (0.5): everything falls in one VAF bin.
set -euo pipefail
cd "$(dirname "$0")/.."
D=$PWD/data/seqc2; mkdir -p "$D/chr20"
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:$PWD" -w "$D/chr20" -e D="$D" -e REF="$PWD/data/ref/GCA_000001405.15_GRCh38_no_alt_analysis_set.fna" broadinstitute/gatk:4.6.2.0 bash -c '
set -eu
awk "\$1==\"chr20\"" $D/High-Confidence_Regions_v1.2.bed > bench.bed
for t in sSNV sINDEL; do
  bcftools view -f PASS $D/high-confidence_${t}_in_HC_regions_v1.2.1.vcf.gz | bcftools view -t chr20 -Oz -o $t.vcf.gz 2>/dev/null || true
done
for t in sSNV sINDEL; do
  bcftools index -f -t $t.vcf.gz
done
bcftools concat -a sSNV.vcf.gz sINDEL.vcf.gz -Oz -o all.vcf.gz && bcftools index -f -t all.vcf.gz
bcftools view -h all.vcf.gz | head -n -1 > h.txt
echo "##FORMAT=<ID=GT,Number=1,Type=String,Description=\"Genotype\">" >> h.txt
echo "##FORMAT=<ID=VAF,Number=1,Type=Float,Description=\"Placeholder, SEQC2 truth has no allele fractions\">" >> h.txt
echo -e "#CHROM\tPOS\tID\tREF\tALT\tQUAL\tFILTER\tINFO\tFORMAT\ttumour" >> h.txt
bcftools view -H all.vcf.gz | awk -v OFS="\t" "{print \$1,\$2,\$3,\$4,\$5,\$6,\$7,\$8,\"GT:VAF\",\"0/1:0.5\"}" > body.txt
cat h.txt body.txt | bcftools view -Oz -o truth.vcf.gz && bcftools index -f -t truth.vcf.gz
echo "chr20 truth: snps $(bcftools view -H -v snps truth.vcf.gz | wc -l) indels $(bcftools view -H -v indels truth.vcf.gz | wc -l)"
rm -f h.txt body.txt sSNV.* sINDEL.* all.vcf.gz*'
