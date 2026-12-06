// Stream one region of a remote BAM and turn it back into read pairs.
// Reads whose mate falls outside the region are dropped.
process EXTRACT_READS {
    tag "$sample"

    input:
    tuple val(sample), val(url)
    val region

    output:
    tuple val(sample), path("${sample}_R1.fq.gz"), path("${sample}_R2.fq.gz")

    script:
    """
    samtools view -u '$url' '$region' \\
      | samtools collate -u -O - collate_tmp \\
      | samtools fastq -F 0x900 -n -1 ${sample}_R1.fq.gz -2 ${sample}_R2.fq.gz -0 /dev/null -s /dev/null -
    """
}

process ALIGN_MARKDUP {
    tag "$sample"

    input:
    tuple val(sample), path(r1), path(r2)
    path reference
    val fasta

    output:
    tuple val(sample), path("${sample}.bam"), path("${sample}.bam.bai")

    script:
    """
    bwa mem -M -t ${task.cpus} -K 20000000 -R '@RG\\tID:${sample}\\tSM:${sample}\\tPL:ILLUMINA\\tLB:${sample}' $fasta $r1 $r2 \\
      | samtools fixmate -m -u - - \\
      | samtools sort -u -@ 2 -m 400M -T sort_tmp - \\
      | samtools markdup - ${sample}.bam
    samtools index ${sample}.bam
    """
}
