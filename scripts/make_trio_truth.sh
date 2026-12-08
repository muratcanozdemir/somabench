#!/usr/bin/env bash
# In-silico "somatic" truth from the GIAB Ashkenazi trio, chr20.
# Truth = HG002 benchmark variants (SNV and indel, het or hom-alt) that are absent from HG003's benchmark
# variants, inside the intersection of both high-confidence regions. FORMAT/VAF is the allele fraction
# expected at 100% HG002 (0.5 het, 1.0 hom), before dilution.
set -euo pipefail
cd "$(dirname "$0")/.."
D=$PWD/data/trio; REF=$PWD/data/ref_hs38d1/ref.fa
python3 -I - "$D" <<'PY'
import sys
d = sys.argv[1]
def load(p):
    iv = []
    for l in open(p):
        c, s, e = l.split()[:3]
        if c == 'chr20': iv.append((int(s), int(e)))
    return sorted(iv)
a = load(f'{d}/HG002_GRCh38_1_22_v4.2.1_benchmark_noinconsistent.bed')
b = load(f'{d}/HG003_GRCh38_1_22_v4.2.1_benchmark_noinconsistent.bed')
i = j = 0; out = []
while i < len(a) and j < len(b):
    s, e = max(a[i][0], b[j][0]), min(a[i][1], b[j][1])
    if s < e: out.append((s, e))
    if a[i][1] < b[j][1]: i += 1
    else: j += 1
open(f'{d}/bench.bed', 'w').write(''.join(f'chr20\t{s}\t{e}\n' for s, e in out))
print('intersection:', len(out), 'regions,', sum(e - s for s, e in out), 'bp')
PY
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:$PWD" -w "$D" -e REF="$REF" -e D="$D" broadinstitute/gatk:4.6.2.0 bash -c '
set -eu
for h in HG002 HG003; do
  bcftools view -r chr20 -T bench.bed -c1 ${h}_GRCh38_1_22_v4.2.1_benchmark.vcf.gz | bcftools norm -m- -f $REF -Oz -o $h.n.vcf.gz
  bcftools index -f -t $h.n.vcf.gz
done
bcftools view -i "GT=\"alt\"" HG002.n.vcf.gz -Oz -o HG002.alt.vcf.gz; bcftools index -f -t HG002.alt.vcf.gz
bcftools isec -C -p isec HG002.alt.vcf.gz HG003.n.vcf.gz
bcftools view isec/0000.vcf -i "TYPE=\"snp\" || TYPE=\"indel\"" | \
  bcftools query -f "%CHROM\t%POS\t%REF\t%ALT[\t%GT]\n" | awk "{v=(\$5==\"1/1\"||\$5==\"1|1\")?1.0:0.5; print \$1\"\t\"\$2\"\t\"\$3\"\t\"\$4\"\t\"v}" | bgzip -c > vaf.tsv.gz
tabix -f -s1 -b2 -e2 vaf.tsv.gz
echo "##fileformat=VCFv4.2" > h.txt
echo "##FORMAT=<ID=VAF,Number=1,Type=Float,Description=\"Expected allele fraction at 100% HG002\">" > h2.txt
bcftools annotate -s HG002 -a vaf.tsv.gz -c CHROM,POS,REF,ALT,FORMAT/VAF -h h2.txt isec/0000.vcf -Oz -o truth.vcf.gz 2>&1 | head -2
bcftools index -f -t truth.vcf.gz
echo "truth:"; for t in snps indels; do echo $t $(bcftools view -H -v $t truth.vcf.gz | wc -l); done
rm -rf isec'
