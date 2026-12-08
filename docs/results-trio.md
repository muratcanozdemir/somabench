# GIAB trio (HG002 vs HG003) chr20 results (seeds 1)

One seed. Seeds share the same BAMs and the same truth variants, so the spread reflects read sampling only, not uncertainty over variants.

Design: HG002 reads play the tumour and HG003 reads the normal and dilution pool (Illumina 300x, chr20: 282x and 287x). Truth is 15,043 SNVs and 2,414 indels that HG002's v4.2.1 benchmark has and HG003's does not, inside the intersection of both high-confidence regions. All are heterozygous in HG002 (expected allele fraction 0.5 at 100% HG002). Mutect2 was run inside the benchmark regions only, because the chr20 centromere region (about 500x here) made it take over 20 hours per mixture; Strelka2 ran on all of chr20 and was scored inside the same regions.

Limits: the differences are germline, so there is no copy-number change, subclonality or somatic mutational signature. HG003 is HG002's father, so the truth holds only maternally inherited and de novo variants. Reads were aligned with novoalign to a different reference from HG008's, and duplicates are not marked. Each mixture was run once. With 15,043 SNVs, a 95% Wilson interval on SNV recall is about ±0.5 points (about ±2 points for indels); this does not cover the limits above.

## SNVs

| Depth | Purity | Mutect2 recall | Strelka2 recall | Mutect2 precision | Strelka2 precision |
|---|---|---|---|---|---|
| 60x | 100% | 0.91 | 0.99 | 1.00 | 1.00 |
| 60x | 75% | 0.91 | 0.99 | 1.00 | 1.00 |
| 60x | 50% | 0.91 | 0.98 | 1.00 | 1.00 |
| 60x | 25% | 0.85 | 0.86 | 0.99 | 1.00 |
| 60x | 10% | 0.44 | 0.28 | 0.97 | 1.00 |
| 30x | 100% | 0.91 | 0.99 | 1.00 | 1.00 |
| 30x | 75% | 0.91 | 0.97 | 1.00 | 1.00 |
| 30x | 50% | 0.88 | 0.90 | 0.99 | 1.00 |
| 30x | 25% | 0.69 | 0.52 | 0.98 | 1.00 |
| 30x | 10% | 0.23 | 0.10 | 0.94 | 0.99 |
| 15x | 100% | 0.90 | 0.93 | 1.00 | 1.00 |
| 15x | 75% | 0.86 | 0.82 | 1.00 | 1.00 |
| 15x | 50% | 0.74 | 0.58 | 0.99 | 1.00 |
| 15x | 25% | 0.40 | 0.20 | 0.98 | 0.99 |
| 15x | 10% | 0.10 | 0.03 | 0.93 | 0.94 |

## Indels

| Depth | Purity | Mutect2 recall | Strelka2 recall | Mutect2 precision | Strelka2 precision |
|---|---|---|---|---|---|
| 60x | 100% | 0.73 | 0.73 | 1.00 | 0.99 |
| 60x | 75% | 0.61 | 0.70 | 1.00 | 0.99 |
| 60x | 50% | 0.42 | 0.64 | 1.00 | 0.99 |
| 60x | 25% | 0.37 | 0.45 | 1.00 | 0.99 |
| 60x | 10% | 0.17 | 0.11 | 0.99 | 1.00 |
| 30x | 100% | 0.61 | 0.72 | 1.00 | 0.99 |
| 30x | 75% | 0.46 | 0.68 | 1.00 | 0.99 |
| 30x | 50% | 0.38 | 0.58 | 1.00 | 0.99 |
| 30x | 25% | 0.26 | 0.28 | 0.99 | 0.99 |
| 30x | 10% | 0.06 | 0.03 | 0.99 | 1.00 |
| 15x | 100% | 0.46 | 0.66 | 1.00 | 0.99 |
| 15x | 75% | 0.38 | 0.55 | 1.00 | 0.99 |
| 15x | 50% | 0.29 | 0.38 | 0.99 | 0.99 |
| 15x | 25% | 0.13 | 0.13 | 0.99 | 1.00 |
| 15x | 10% | 0.01 | 0.02 | 1.00 | 1.00 |

The Mutect2 SNV recall plateau of about 0.91 also appears on the Chinese trio, where it was traced to the `clustered_events` filter (see [results-trio-cn.md](results-trio-cn.md) and docs/study.md); it was not re-checked on this trio.
