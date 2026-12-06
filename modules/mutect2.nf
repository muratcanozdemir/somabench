// Matched tumour-normal calling. No germline resource or panel of normals yet.
process MUTECT2 {
    publishDir "${params.outdir}/mutect2", mode: 'copy'

    input:
    tuple path(tumour_bam), path(tumour_bai)
    tuple path(normal_bam), path(normal_bai)
    path reference
    val fasta
    val region

    output:
    tuple path('unfiltered.vcf.gz'), path('unfiltered.vcf.gz.tbi'), path('unfiltered.vcf.gz.stats')

    script:
    """
    gatk --java-options '-Xmx6g' Mutect2 -R $fasta -I $tumour_bam -I $normal_bam -normal normal \\
        -L '$region' --native-pair-hmm-threads ${task.cpus} -O unfiltered.vcf.gz
    """
}

process FILTER_CALLS {
    publishDir "${params.outdir}/mutect2", mode: 'copy'

    input:
    tuple path(vcf), path(tbi), path(stats)
    path reference
    val fasta

    output:
    tuple path('filtered.vcf.gz'), path('filtered.vcf.gz.tbi')

    script:
    """
    gatk --java-options '-Xmx6g' FilterMutectCalls -R $fasta -V $vcf -O filtered.vcf.gz
    """
}
