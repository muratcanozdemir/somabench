#!/usr/bin/env bash
# GIAB Ashkenazi trio, Illumina 300x, GRCh38 (novoalign), chr20 only: HG002 (son, "tumour")
# and HG003 (father, "normal"), plus their v4.2.1 benchmark VCFs and regions.
# Only chr20 is fetched. The reference is the one the BAMs were aligned to.
set -euo pipefail
cd "$(dirname "$0")/.."
G=https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab
A=$G/data/AshkenazimTrio
R=$G/release/AshkenazimTrio
D=data/trio; mkdir -p $D data/ref_hs38d1
IMG=somabench-align:0.1
run() { docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:$PWD" -w "$PWD" "$@"; }

for s in HG002:HG002_NA24385_son/NISTv4.2.1 HG003:HG003_NA24149_father/NISTv4.2.1; do
  h=${s%%:*}; p=${s#*:}
  for f in ${h}_GRCh38_1_22_v4.2.1_benchmark.vcf.gz ${h}_GRCh38_1_22_v4.2.1_benchmark.vcf.gz.tbi ${h}_GRCh38_1_22_v4.2.1_benchmark_noinconsistent.bed; do
    [ -s $D/$f ] || curl -fsS -C - -o $D/$f $R/$p/GRCh38/$f
  done
done

if [ ! -s data/ref_hs38d1/ref.fa ]; then
  curl -fsS -C - -o data/ref_hs38d1/ref.fa.gz "https://ftp.ncbi.nlm.nih.gov/genomes/all/GCA/000/001/405/GCA_000001405.15_GRCh38/seqs_for_alignment_pipelines.ucsc_ids/GCA_000001405.15_GRCh38_no_alt_plus_hs38d1_analysis_set.fna.gz"
  gunzip -f data/ref_hs38d1/ref.fa.gz
fi
[ -s data/ref_hs38d1/ref.fa.fai ] || run $IMG samtools faidx data/ref_hs38d1/ref.fa
[ -s data/ref_hs38d1/ref.dict ] || run broadinstitute/gatk:4.6.2.0 gatk CreateSequenceDictionary -R data/ref_hs38d1/ref.fa -O data/ref_hs38d1/ref.dict

# chr20 slices. HG002 has a ready-made chr20 BAM; HG003 is streamed from the full BAM through its index.
H2=$A/HG002_NA24385_son/NIST_HiSeq_HG002_Homogeneity-10953946/NHGRI_Illumina300X_AJtrio_novoalign_bams/HG002.GRCh38.300x_chr20.bam
H3=$A/HG003_NA24149_father/NIST_HiSeq_HG003_Homogeneity-12389378/NHGRI_Illumina300X_AJtrio_novoalign_bams/HG003.GRCh38.300x.bam
[ -s $D/HG002.chr20.bam ] || curl -fsS -C - -o $D/HG002.chr20.bam $H2
[ -s $D/HG003.chr20.bam ] || run $IMG samtools view -@ 4 -b -o $D/HG003.chr20.bam $H3 chr20
for h in HG002 HG003; do [ -s $D/$h.chr20.bam.bai ] || run $IMG samtools index -@ 4 $D/$h.chr20.bam; done
