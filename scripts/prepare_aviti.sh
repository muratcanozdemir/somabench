#!/usr/bin/env bash
# GIAB Element AVITI short-insert data (2x150, BWA-MEM on GRCh38-GIABv3), chr20 only: HG002 (80x, "tumour") and
# HG003 (79x, "normal"). Same donors and same "somatic" truth as the Illumina trio (data/trio, from
# scripts/make_trio_truth.sh), so this source differs in sequencing platform and aligner, not in samples.
# Tags read groups tumour/normal, fixes an SO:unsorted header if present, checks the truth REF alleles against
# the GIABv3 reference and writes results/aviti/bams.tsv.
set -euo pipefail
cd "$(dirname "$0")/.."
A=https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/data/AshkenazimTrio
D=$PWD/data/aviti; mkdir -p "$D" results/aviti
REF=$PWD/data/ref_giab/GRCh38_GIABv3_no_alt_analysis_set_maskedGRC_decoys_MAP2K3_KMT2C_KCNJ18.fasta
[ -s "$REF" ] || { echo "run scripts/fetch_reference_giab.sh first"; exit 1; }
[ -s data/trio/truth.vcf.gz ] || { echo "run scripts/make_trio_truth.sh first"; exit 1; }
IMG=somabench-align:0.1
run() { docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:$PWD" -w "$PWD" "$@"; }
U2=$A/HG002_NA24385_son/Element_AVITI_20240920/HG002_Element-StdInsert_80x_GRCh38-GIABv3.bam
U3=$A/HG003_NA24149_father/Element_AVITI_20240920/HG003_Element-StdInsert_79x_GRCh38-GIABv3.bam
for p in "tumour:$U2" "normal:$U3"; do
  s=${p%%:*}; u=${p#*:}
  [ -s "$D/$s.bam" ] || run $IMG bash -c "samtools view -@ 4 -h -b -o $D/$s.raw.bam $u chr20 &&
      samtools addreplacerg -@ 4 -m overwrite_all -r '@RG\tID:$s\tSM:$s\tPL:ILLUMINA\tLB:$s' -o $D/$s.tag.bam $D/$s.raw.bam &&
      rm $D/$s.raw.bam &&
      samtools reheader -c 'sed s/SO:unsorted/SO:coordinate/' $D/$s.tag.bam > $D/$s.bam &&
      rm $D/$s.tag.bam && samtools index -@ 4 $D/$s.bam"
done
printf 'normal\t%s\ntumour\t%s\n' "$D/normal.bam" "$D/tumour.bam" > results/aviti/bams.tsv
# the truth was built against hs38d1; check its REF alleles against the GIABv3 reference
run broadinstitute/gatk:4.6.2.0 bash -c "bcftools norm -c e -f $REF data/trio/truth.vcf.gz -Ou -o /dev/null && echo 'truth REF alleles match GIABv3'"
for s in tumour normal; do
  echo -n "$s mean depth: "; run $IMG samtools coverage -r chr20 "$D/$s.bam" | awk 'NR==2{print $7}'
  run $IMG samtools view -H "$D/$s.bam" | grep -E '^@HD|^@RG'
done
