include { EXTRACT_READS; ALIGN_MARKDUP } from './modules/reads'
include { MUTECT2; FILTER_CALLS }        from './modules/mutect2'

workflow {
    samples = channel.of(
        ['tumour', params.tumour],
        ['normal', params.normal],
    )
    // FASTA plus .fai and bwa index files, and the sequence dictionary
    reference = files("${params.fasta}*") + [file(params.fasta.replaceAll(/\.(fna|fasta)$/, '.dict'), checkIfExists: true)]
    fasta_name = file(params.fasta).name

    EXTRACT_READS(samples, params.region)
    ALIGN_MARKDUP(EXTRACT_READS.out, reference, fasta_name)
    ALIGN_MARKDUP.out.map { sample, bam, _bai -> "${sample}\t${bam}" }
        .collectFile(name: "bams.tsv", storeDir: params.outdir, newLine: true)

    if (params.call.toString() == 'true') {
        bams = ALIGN_MARKDUP.out.branch { sample, bam, bai ->
            tumour: sample == 'tumour'
            normal: sample == 'normal'
        }
        MUTECT2(
            bams.tumour.map { _sample, bam, bai -> [bam, bai] },
            bams.normal.map { _sample, bam, bai -> [bam, bai] },
            reference, fasta_name, params.region,
        )
        FILTER_CALLS(MUTECT2.out, reference, fasta_name)
    }
}
