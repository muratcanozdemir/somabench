# somabench

Nextflow pipeline for tumour-normal somatic variant calling, and a benchmarking study of how Mutect2 and Strelka2 degrade as tumour purity and depth fall. Research use only.

**Status: early.** Extract, align, mark duplicates, Mutect2 and Strelka2 run end to end on chr20. The purity and depth study is done for five data sources on chr20 (GIAB HG008 with three seeds; the GIAB Ashkenazi trio, the GIAB Chinese trio, the same Ashkenazi donors on Element AVITI, and SEQC2 HCC1395, each with one seed). More sources, annotation, scoring inside the pipeline and CI are not done.

## Run

Needs Linux, Docker, Java 21 and [uv](https://docs.astral.sh/uv/). Aligners and callers run in containers. Plan for 16 GB RAM and about 30 GB of disk, of which about 9 GB is reference files.

```bash
docker build -t somabench-align:0.1 -f containers/align.Dockerfile containers
docker pull broadinstitute/gatk:4.6.2.0
./scripts/fetch_reference.sh
uv sync
uv run nextflow run . -profile test   # 1 Mb of chr20
uv run nextflow run .                 # all of chr20
scripts/score.sh chr20 results/mutect2/filtered.vcf.gz
```

## Purity and depth study

How do the callers degrade as tumour purity and depth fall? Full report: [docs/report.md](docs/report.md). Design: [docs/study.md](docs/study.md). Results on GIAB HG008 chr20: [docs/results-hg008.md](docs/results-hg008.md); on a GIAB trio in-silico mixture (HG002 vs HG003, 17,457 truth variants): [docs/results-trio.md](docs/results-trio.md). Data terms for each source: [docs/data-sources.md](docs/data-sources.md).

```bash
scripts/fetch_reference_giab.sh
uv run nextflow run main.nf --call false ...   # align both samples once (see docs/study.md)
scripts/run_study.sh 1 2 3                      # HG008: mixtures, both callers, scoring, per seed
scripts/score_strata.sh                         # indel recall by repeat context
python3 -I scripts/aggregate.py > docs/results-hg008.md
```

![Recall and precision against tumour read depth](docs/figure-summary.svg)

Findings on HG008 chr20 (216 truth SNVs, 130 truth indels; purity is the fraction of reads from the tumour BAM):

- SNV recall follows tumour read depth (depth × purity): about 0.9 at 30x or more, 0.8 at 15x, 0.5 at about 8x, and 0.15 or less at 3x or below.
- Strelka2 has higher SNV recall; Mutect2 has higher precision, and the gap widens at low depth (15x: 0.7 against 0.9 or more).
- 115 of the 130 truth indels sit in repeats, and recall there is about 0.3 at full purity and 60x for both callers, against about 0.73 for the 15 other indels. Read indel results as "in repeat-rich benchmark regions".
- On the trio mixtures (germline differences, so no subclonality or copy-number change), precision is 0.99 or more for both callers down to 25% purity at 60x, and the caller ranking changes: Strelka2 has higher SNV recall at 50% purity or more (0.98 against 0.91 at 60x, full purity), while Mutect2 is better when purity is low (60x, 10%: 0.44 against 0.28; 15x, 50%: 0.74 against 0.58). Strelka2 keeps higher indel recall at 30x and 15x.
- On a second GIAB trio (Chinese, HG005 vs HG006; 12,976 truth SNVs, 1,698 indels, one seed) the picture matches the first: precision 0.98 or more for both callers down to 25% purity, Strelka2 higher SNV recall at 50% purity or more (60x, 100%: 0.99 against 0.91), Mutect2 better at low purity (30x, 25%: 0.72 against 0.52; 15x, 50%: 0.74 against 0.57), and Strelka2 higher indel recall almost everywhere (30x, 100%: 0.77 against 0.60). Mutect2's SNV recall plateau of about 0.91 comes from its `clustered_events` filter, not from missing evidence: at 60x and full purity 11,869 truth SNVs pass, about 880 are filtered (mostly `clustered_events`) and 225 are never emitted. [docs/results-trio-cn.md](docs/results-trio-cn.md).
- On Element AVITI reads of the Ashkenazi donors (same truth as the Illumina trio; 89x and 88x, one seed) the caller ranking is unchanged, so it does not depend on the sequencing platform here: Strelka2 0.98 against Mutect2 0.91 SNV recall at 60x and full purity, Mutect2 ahead at low purity. Both callers recover more at low purity than on Illumina (60x, 10%: 0.65 and 0.41, against 0.44 and 0.28). Different samples were not tested, only a different platform and aligner. [docs/results-aviti.md](docs/results-aviti.md).
- On SEQC2 HCC1395 (1,106 truth SNVs, 42 indels, one seed; 30x and 15x only, since the normal is 61x), Mutect2 has higher SNV recall at every purity and depth (30x, 100%: 0.84 against 0.83; 15x, 25%: 0.30 against 0.18), and much higher indel recall (30x, 100%: 0.90 against 0.76), but indel precision of about 0.5 against 0.77 to 0.79 for Strelka2 at full purity. Summary tables only: [docs/results-seqc2.md](docs/results-seqc2.md).
- One chromosome of one cell-line pair, a draft benchmark that covers clonal variants only, and scoring by plain position and allele matching. The seeds share the same reads, so their spread understates uncertainty.

## Plan

- Take reads for one or two chromosomes of the HCC1395 tumour and matched normal.
- Align, call somatic variants with two callers, and annotate.
- Report precision and recall against the truth set inside its high-confidence regions.
- Run in containers, with tests in CI.
- Possibly later: a filter that re-ranks calls, trained on one chromosome and tested on another.

## Results on chr20

Mutect2, PASS calls inside the high-confidence regions, against SEQC2 truth set v1.2.1:

| Variant type | TP | FP | FN | Precision | Recall |
|---|---|---|---|---|---|
| SNV | 997 | 36 | 109 | 0.965 | 0.901 |
| Indel | 38 | 24 | 3 | 0.613 | 0.927 |

Read these with care:

- No germline resource, panel of normals or base quality score recalibration was used.
- Reads are sliced from an existing alignment, so any originally placed elsewhere are missing. Results may look better than from raw reads.
- Only 41 truth indels fall on chr20, too few to judge indel accuracy.
- This is one chromosome of one cell-line pair.

Runtime with 8 alignment threads and one sample aligned at a time (about 2 hours 20 minutes in total):

| Step | Time | Peak memory |
|---|---|---|
| Extract reads (per sample) | 9 min | 0.5 GB |
| Align and mark duplicates (per sample) | 45-50 min | 7 GB |
| Mutect2 | 32 min | 1.9 GB |
| Filter calls | under 1 min | 0.8 GB |

Memory figures are as reported by the Nextflow trace. `bwa mem` against the full reference needs more than 9 GB of container memory on chr20, so the alignment step is given 11 GB.

## Data

[SEQC2 somatic mutation benchmark](https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/seqc/Somatic_Mutation_WG/). Whole-genome BAMs are over 120 GB each, so only the requested region is streamed. Mean depth in a 1 Mb slice of chr20 is about 62x (tumour) and 63x (normal). Data is downloaded to `data/` and not committed. Terms of use for each source are in [docs/data-sources.md](docs/data-sources.md). The SEQC2 results above are published as summary metrics only.

## What was tried first

Two machine-learning ideas were dropped after a data check with pass thresholds.

| Idea | Required | Found |
|---|---|---|
| Evidence strength of missense predictors, oncogenes vs tumour suppressors | at least 100 harmless (negative) variants per gene role | 12 for oncogenes, 2 for suppressors (ClinVar and CIViC) |
| Chemical-similarity drug split for [DrEval](https://github.com/daisybio/drevalpy) | at least 20% of held-out drugs with a close training analogue (Tanimoto 0.6) | 12.9% (CTRPv2, own random folds) |

Existing work also already covered much of the first idea ([koel](https://github.com/notaaaronfr/koel)). The code for these checks is not part of this repository.
