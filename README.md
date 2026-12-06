# somabench

Nextflow pipeline for tumour-normal somatic variant calling, benchmarked against the SEQC2 HCC1395 truth set. Research use only.

**Status: early.** Extract, align, mark duplicates and Mutect2 run end to end on chr20. A second caller, annotation, benchmarking inside the pipeline and CI are not done.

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

[SEQC2 somatic mutation benchmark](https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/seqc/Somatic_Mutation_WG/). Whole-genome BAMs are over 120 GB each, so only the requested region is streamed. Mean depth in a 1 Mb slice of chr20 is about 62x (tumour) and 63x (normal). Data is downloaded to `data/` and not committed. The data's terms of use have not been checked.

## What was tried first

Two machine-learning ideas were dropped after a data check with pass thresholds.

| Idea | Required | Found |
|---|---|---|
| Evidence strength of missense predictors, oncogenes vs tumour suppressors | at least 100 harmless (negative) variants per gene role | 12 for oncogenes, 2 for suppressors (ClinVar and CIViC) |
| Chemical-similarity drug split for [DrEval](https://github.com/daisybio/drevalpy) | at least 20% of held-out drugs with a close training analogue (Tanimoto 0.6) | 12.9% (CTRPv2, own random folds) |

Existing work also already covered much of the first idea ([koel](https://github.com/notaaaronfr/koel)). The code for these checks is not part of this repository.
