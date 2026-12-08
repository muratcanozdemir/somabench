// Purity x depth mixtures from one aligned tumour and one aligned normal.
// "Purity" is the fraction of reads drawn from the tumour BAM. The normal BAM is split into two
// disjoint read sets: the matched normal, and a pool used to dilute the tumour.

process SPLIT_NORMAL {
    input:
    tuple path(normal), path(normal_bai)
    val region
    val matched_fraction

    output:
    tuple path('matched.bam'), path('matched.bam.bai'), emit: matched
    tuple path('pool.bam'), path('pool.bam.bai'), emit: pool

    script:
    """
    samtools view -@ 4 -s 7${matched_fraction.toString().substring(1)} -U pool.bam -b -o matched.bam $normal '$region'
    samtools index -@ 4 matched.bam
    samtools index -@ 4 pool.bam
    """
}

// One mixture: tumour reads at purity*depth, pool reads at (1-purity)*depth, merged under one sample name.
process MIX {
    tag { id }
    maxForks 1

    input:
    tuple val(id), val(purity), val(depth), val(seed)
    tuple path(tumour), path(tumour_bai)
    tuple path(pool), path(pool_bai)
    val region
    val tumour_depth
    val pool_depth

    output:
    tuple val(id), path('mix.bam'), path('mix.bam.bai')

    script:
    def tf = (purity * depth / tumour_depth)
    def pf = ((1 - purity) * depth / pool_depth)
    def rg = '@RG\\tID:tumour\\tSM:tumour\\tPL:ILLUMINA\\tLB:tumour'
    """
    samtools view -b -s ${seed}${String.format('%.6f', tf).substring(1)} -o t.bam $tumour '$region'
    if [ "${pf}" != "0.0" ]; then
      samtools view -b -s ${seed}${String.format('%.6f', pf).substring(1)} $pool '$region' \\
        | samtools addreplacerg -w -m overwrite_all -r '$rg' -o p.bam -
      samtools merge -@ 4 -c -f mix.bam t.bam p.bam
    else
      mv t.bam mix.bam
    fi
    rm -f t.bam p.bam
    samtools index -@ 4 mix.bam
    """
}

process MUTECT2_MIX {
    tag { id }
    publishDir { "${params.outdir}/calls/${id}" }, mode: "copy"

    input:
    tuple val(id), path(tumour), path(tumour_bai)
    tuple path(normal), path(normal_bai)
    path reference
    val fasta
    val region
    path call_bed
    val use_bed

    output:
    tuple val(id), val('mutect2'), path('mutect2.vcf.gz'), path('mutect2.vcf.gz.tbi')

    script:
    """
    gatk --java-options '-Xmx5g' Mutect2 -R $fasta -I $tumour -I $normal -normal normal \\
        -L '${use_bed ? call_bed : region}' --native-pair-hmm-threads ${task.cpus} -O raw.vcf.gz
    gatk --java-options '-Xmx5g' FilterMutectCalls -R $fasta -V raw.vcf.gz -O mutect2.vcf.gz
    """
}

process STRELKA2_MIX {
    tag { id }
    publishDir { "${params.outdir}/calls/${id}" }, mode: "copy"

    input:
    tuple val(id), path(tumour), path(tumour_bai)
    tuple path(normal), path(normal_bai)
    path reference
    val fasta
    val region

    output:
    tuple val(id), val('strelka2'), path('run/results/variants/somatic.*.vcf.gz'), path('run/results/variants/somatic.*.vcf.gz.tbi')

    script:
    """
    region='$region'
    chrom=\${region%%:*}
    if [[ \$region == *:* ]]; then
      range=\${region#*:}; start=\$(( \${range%-*} - 1 )); end=\${range#*-}
    else
      start=0; end=\$(awk -v c=\$chrom '\$1==c{print \$2}' ${fasta}.fai)
    fi
    libexec=\$(dirname \$(readlink -f \$(which configureStrelkaSomaticWorkflow.py)))/../libexec
    printf '%s\\t%s\\t%s\\n' \$chrom \$start \$end | \$libexec/bgzip > region.bed.gz
    \$libexec/tabix -p bed region.bed.gz
    configureStrelkaSomaticWorkflow.py --normalBam $normal --tumorBam $tumour --referenceFasta $fasta \\
        --callRegions region.bed.gz --runDir run
    run/runWorkflow.py -m local -j ${task.cpus}
    """
}

// Compare PASS calls with the benchmark inside its confident regions.
// Output: one row per variant type and truth-VAF bin (TP, FN) plus a precision row (TP, FP).
process SCORE {
    tag { "${id} ${caller}" }
    publishDir "${params.outdir}/scores", mode: 'copy', pattern: '*.tsv'

    input:
    tuple val(id), val(caller), path(calls), path(calls_tbi)
    path truth
    path truth_tbi
    path bed
    path reference
    val fasta
    val region

    output:
    path "${id}.${caller}.tsv"

    script:
    """
    files=($calls)
    if [ \${#files[@]} -gt 1 ]; then bcftools concat -a \${files[@]} -Oz -o merged.vcf.gz; else cp \${files[0]} merged.vcf.gz; fi
    bcftools index -f -t merged.vcf.gz
    for v in snps indels; do
      bcftools view -r '$region' -T $bed -v \$v $truth | bcftools norm -m- -f $fasta -c w -Oz -o t.vcf.gz 2>/dev/null
      bcftools view -f PASS -r '$region' -T $bed merged.vcf.gz | bcftools norm -m- -f $fasta -c w -Ou 2>/dev/null | bcftools view -v \$v -Oz -o c.vcf.gz
      bcftools index -f -t t.vcf.gz; bcftools index -f -t c.vcf.gz
      rm -rf isec; bcftools isec -p isec t.vcf.gz c.vcf.gz
      fp=\$(grep -vc '^#' isec/0001.vcf || true)
      tp=\$(grep -vc '^#' isec/0002.vcf || true)
      printf '%s\\t%s\\t%s\\t%s\\t%s\\t%s\\n' $id $caller \$v precision \$tp \$fp >> out.tsv
      for set in 0002:tp 0000:fn; do
        f=\${set%:*}; k=\${set#*:}
        bcftools query -f '[%VAF]\\n' isec/\$f.vcf | awk -v k=\$k -v id=$id -v c=$caller -v v=\$v '{b=int(\$1*5); if(b>4)b=4; n[b]++} END{for(b=0;b<5;b++) printf "%s\\t%s\\t%s\\tvaf%d\\t%s\\t%s\\n", id,c,v,b,k,n[b]+0}' >> bins.tsv
      done
    done
    { echo -e 'mixture\\tcaller\\ttype\\tmeasure\\tkind\\tcount'; \\
      awk -F'\\t' '{print \$1"\\t"\$2"\\t"\$3"\\tprecision\\ttp\\t"\$5"\\n"\$1"\\t"\$2"\\t"\$3"\\tprecision\\tfp\\t"\$6}' out.tsv; cat bins.tsv; } > ${id}.${caller}.tsv
    """
}
