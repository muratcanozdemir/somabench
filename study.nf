include { SPLIT_NORMAL; MIX; MUTECT2_MIX; STRELKA2_MIX; SCORE } from './modules/study'

// Usage: nextflow run study.nf --bams results/hg008/bams.tsv --truth ... --bed ... --fasta ...
params.bams        = 'results/hg008/bams.tsv'
params.truth       = null
params.bed         = null
params.fasta       = null
params.region      = 'chr20'
params.outdir      = 'results/study'
params.tumour_depth  = 181      // non-duplicate depth of the aligned tumour in the region
params.normal_depth  = 128
params.matched_depth = 60
params.depths      = [60, 30, 15]
params.purities    = [1.0, 0.75, 0.5, 0.25, 0.1]
params.seed        = 1
params.call_in_bed = false   // true: call only inside the benchmark BED (skips centromere pile-ups)

workflow {
    bams = file(params.bams).readLines().collect { it.split('\t') }.collectEntries { [(it[0]): it[1]] }
    tumour = [file(bams.tumour), file(bams.tumour + '.bai')]
    normal = [file(bams.normal), file(bams.normal + '.bai')]
    fasta_name = file(params.fasta).name
    reference = files("${params.fasta}*") + [file(params.fasta.replaceAll(/\.(fna|fasta|fa)$/, '.dict'), checkIfExists: true)]
    truth = file(params.truth); truth_tbi = file(params.truth + '.tbi'); bed = file(params.bed)

    normal_depth = params.normal_depth.toString().toDouble()
    matched_fraction = params.matched_depth.toString().toDouble() / normal_depth
    SPLIT_NORMAL(channel.value(normal), params.region, matched_fraction)
    pool_depth = normal_depth - params.matched_depth.toString().toDouble()

    depths = params.depths instanceof List ? params.depths : params.depths.toString().tokenize(',')*.toDouble()
    grid = channel.fromList(
        depths.collectMany { d -> params.purities.collect { p ->
            ["d${d}_p${Math.round(p * 100)}_s${params.seed}".toString(), p as double, d as double, params.seed] } })
    MIX(grid, channel.value(tumour), SPLIT_NORMAL.out.pool, params.region, params.tumour_depth.toString().toDouble(), pool_depth)

    MUTECT2_MIX(MIX.out, SPLIT_NORMAL.out.matched, reference, fasta_name, params.region, bed, params.call_in_bed.toString() == 'true')
    STRELKA2_MIX(MIX.out, SPLIT_NORMAL.out.matched, reference, fasta_name, params.region)
    SCORE(MUTECT2_MIX.out.mix(STRELKA2_MIX.out), truth, truth_tbi, bed, reference, fasta_name, params.region)
}
