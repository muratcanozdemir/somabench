#!/usr/bin/env bash
# Split indel recall and precision by repeat context, from stored calls.
# Repeat context: a homopolymer of 6+ bp, or a 2-mer repeated 4+ times, or a
# 3-mer repeated 3+ times, within 25 bp right of the (left-aligned) variant.
# Usage: scripts/score_strata.sh  -> results/study/strata.tsv
set -eu
cd "$(dirname "$0")/.."
FASTA=$(ls "$PWD"/data/ref_giab/*.fasta)
TRUTH=$(ls "$PWD"/data/hg008/*tumorvariants.vcf.gz)
BED=$(ls "$PWD"/data/hg008/*_all.bed)
OUT=$PWD/results/study/strata.tsv
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:$PWD" -w "$PWD/work" \
  -e FASTA="$FASTA" -e TRUTH="$TRUTH" -e BED="$BED" -e OUT="$OUT" -e CALLS="$PWD/results/study/calls" \
  broadinstitute/gatk:4.6.2.0 bash -c '
set -eu
W=$(mktemp -d); cd $W
bcftools view -r chr20 -T $BED -v indels $TRUTH | bcftools norm -m- -f $FASTA -Oz -o t.vcf.gz 
bcftools index -t t.vcf.gz
# repeat flag per truth indel, keyed by pos
bcftools query -f "%CHROM\t%POS\n" t.vcf.gz | while read -r c p; do
  s=$(samtools faidx $FASTA $c:$((p+1))-$((p+25)) | tail -n +2 | tr -d "\n")
  if echo "$s" | grep -qE "(.)\1{5,}|(..)\2{3,}|(...)\3{2,}"; then echo -e "$c\t$p\trepeat"; else echo -e "$c\t$p\tother"; fi
done > flags.tsv
echo -e "mixture\tcaller\tstratum\tkind\tcount" > $OUT
for d in $CALLS/*/; do
  id=$(basename $d)
  for caller in mutect2 strelka2; do
    if [ $caller = mutect2 ]; then
      bcftools view -f PASS -r chr20 -T $BED $d/mutect2.vcf.gz | bcftools norm -m- -f $FASTA -Ou  | bcftools view -v indels -Oz -o c.vcf.gz
    else
      bcftools concat -a $d/run/results/variants/somatic.snvs.vcf.gz $d/run/results/variants/somatic.indels.vcf.gz -Oz -o m.vcf.gz
      bcftools index -f -t m.vcf.gz
      bcftools view -f PASS -r chr20 -T $BED m.vcf.gz | bcftools norm -m- -f $FASTA -Ou | bcftools view -v indels -Oz -o c.vcf.gz
    fi
    bcftools index -f -t c.vcf.gz; rm -rf isec; bcftools isec -p isec t.vcf.gz c.vcf.gz
    for set in 0002:tp 0000:fn; do
      f=${set%:*}; k=${set#*:}
      { grep -v "^#" isec/$f.vcf || true; } | cut -f1,2 | awk -v FS="\t" -v OFS="\t" "NR==FNR{fl[\$1\":\"\$2]=\$3;next}{n[fl[\$1\":\"\$2]]++} END{for(s in n) print s,n[s]}" flags.tsv - \
        | while read -r s n; do echo -e "$id\t$caller\t$s\t$k\t$n"; done >> $OUT
    done
    # false positives: classify by repeat context of the call itself
    { grep -v "^#" isec/0001.vcf || true; } | cut -f1,2 | while read -r c p; do
      s=$(samtools faidx $FASTA $c:$((p+1))-$((p+25)) | tail -n +2 | tr -d "\n")
      if echo "$s" | grep -qE "(.)\1{5,}|(..)\2{3,}|(...)\3{2,}"; then echo repeat; else echo other; fi
    done | sort | uniq -c | while read -r n s; do echo -e "$id\t$caller\t$s\tfp\t$n" >> $OUT; done
  done
done
rm -rf $W'
wc -l "$OUT"
