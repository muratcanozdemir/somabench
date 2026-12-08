#!/usr/bin/env bash
# GIAB Chinese trio, Illumina HiSeq, GRCh38 hs38d1 (novoalign), chr20 only: HG005 (son, 300x, "tumour") and
# HG006 (father, 100x, "normal"). Fetches the v4.2.1 benchmark files, streams the chr20 slices, builds the
# in-silico "somatic" truth (HG005 variants absent from HG006, inside both high-confidence regions; FORMAT/VAF is
# the allele fraction expected at 100% HG005, 0.5 het or 1.0 hom), tags read groups tumour/normal, fixes the
# SO:unsorted header and writes results/trio_cn/bams.tsv. Same reference as scripts/fetch_trio.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
G=https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab
R=$G/release/ChineseTrio
A=$G/data/ChineseTrio
D=$PWD/data/trio_cn; mkdir -p "$D" results/trio_cn
REF=$PWD/data/ref_hs38d1/ref.fa
[ -s "$REF" ] && [ -s "$REF.fai" ] && [ -s "${REF%.fa}.dict" ] || { echo "run scripts/fetch_trio.sh first (reference)"; exit 1; }
IMG=somabench-align:0.1; GATK=broadinstitute/gatk:4.6.2.0
run() { docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:$PWD" -w "$PWD" "$@"; }

for s in HG005:HG005_NA24631_son HG006:HG006_NA24694_father; do
  h=${s%%:*}; p=${s#*:}
  for f in ${h}_GRCh38_1_22_v4.2.1_benchmark.vcf.gz ${h}_GRCh38_1_22_v4.2.1_benchmark.vcf.gz.tbi ${h}_GRCh38_1_22_v4.2.1_benchmark.bed; do
    [ -s "$D/$f" ] || curl -fsS -C - -o "$D/$f" "$R/$p/latest/GRCh38/$f"
  done
done

# chr20 slices, streamed through the BAM indexes
H5=$A/HG005_NA24631_son/HG005_NA24631_son_HiSeq_300x/NHGRI_Illumina300X_Chinesetrio_novoalign_bams/HG005.GRCh38_full_plus_hs38d1_analysis_set_minus_alts.300x.bam
H6=$A/HG006_NA24694-huCA017E_father/NA24694_Father_HiSeq100x/NHGRI_Illumina100X_Chinesetrio_novoalign_bams/HG006.GRCh38_full_plus_hs38d1_analysis_set_minus_alts.100x.bam
for p in "tumour:$H5" "normal:$H6"; do
  s=${p%%:*}; u=${p#*:}
  [ -s "$D/$s.bam" ] || {
    run $IMG bash -c "samtools view -@ 4 -h -b -o $D/$s.raw.bam $u chr20 &&
      samtools addreplacerg -@ 4 -m overwrite_all -r '@RG\tID:$s\tSM:$s\tPL:ILLUMINA\tLB:$s' -o $D/$s.tag.bam $D/$s.raw.bam &&
      rm $D/$s.raw.bam &&
      samtools reheader -c 'sed s/SO:unsorted/SO:coordinate/' $D/$s.tag.bam > $D/$s.bam &&
      rm $D/$s.tag.bam && samtools index -@ 4 $D/$s.bam"
  }
done
printf 'normal\t%s\ntumour\t%s\n' "$D/normal.bam" "$D/tumour.bam" > results/trio_cn/bams.tsv

# truth
python3 -I - "$D" <<'PY'
import sys
d = sys.argv[1]
def load(p):
    iv = []
    for l in open(p):
        c, s, e = l.split()[:3]
        if c == 'chr20': iv.append((int(s), int(e)))
    return sorted(iv)
a = load(f'{d}/HG005_GRCh38_1_22_v4.2.1_benchmark.bed')
b = load(f'{d}/HG006_GRCh38_1_22_v4.2.1_benchmark.bed')
i = j = 0; out = []
while i < len(a) and j < len(b):
    s, e = max(a[i][0], b[j][0]), min(a[i][1], b[j][1])
    if s < e: out.append((s, e))
    if a[i][1] < b[j][1]: i += 1
    else: j += 1
open(f'{d}/bench.bed', 'w').write(''.join(f'chr20\t{s}\t{e}\n' for s, e in out))
print('intersection:', len(out), 'regions,', sum(e - s for s, e in out), 'bp')
PY
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:$PWD" -w "$D" -e REF="$REF" $GATK bash -c '
set -eu
for h in HG005 HG006; do
  bcftools view -r chr20 -T bench.bed -c1 ${h}_GRCh38_1_22_v4.2.1_benchmark.vcf.gz | bcftools norm -m- -f $REF -Oz -o $h.n.vcf.gz
  bcftools index -f -t $h.n.vcf.gz
done
bcftools view -i "GT=\"alt\"" HG005.n.vcf.gz -Oz -o HG005.alt.vcf.gz; bcftools index -f -t HG005.alt.vcf.gz
bcftools isec -C -p isec HG005.alt.vcf.gz HG006.n.vcf.gz
bcftools view isec/0000.vcf -i "TYPE=\"snp\" || TYPE=\"indel\"" | \
  bcftools query -f "%CHROM\t%POS\t%REF\t%ALT[\t%GT]\n" | awk "{v=(\$5==\"1/1\"||\$5==\"1|1\")?1.0:0.5; print \$1\"\t\"\$2\"\t\"\$3\"\t\"\$4\"\t\"v}" | bgzip -c > vaf.tsv.gz
tabix -f -s1 -b2 -e2 vaf.tsv.gz
echo "##FORMAT=<ID=VAF,Number=1,Type=Float,Description=\"Expected allele fraction at 100% HG005\">" > h2.txt
bcftools annotate -s HG005 -a vaf.tsv.gz -c CHROM,POS,REF,ALT,FORMAT/VAF -h h2.txt isec/0000.vcf -Oz -o truth.vcf.gz 2>&1 | head -2
bcftools index -f -t truth.vcf.gz
echo "truth:"; for t in snps indels; do echo $t $(bcftools view -H -v $t truth.vcf.gz | wc -l); done
rm -rf isec'
# mean depth of the slices (for --tumour_depth / --normal_depth)
for s in tumour normal; do
  echo -n "$s mean depth: "; run $IMG samtools coverage -r chr20 "$D/$s.bam" | awk 'NR==2{print $7}'
done
