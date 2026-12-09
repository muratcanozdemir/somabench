# Study protocol: purity and depth

Written before any HG008 calling.

**Question.** How do somatic SNV and indel calling degrade as tumour purity and tumour depth fall?

**Primary data.** GIAB HG008 tumour and matched normal (NYGC Illumina), draft small-variant benchmark v0.4, GRCh38 (GIABv3 reference). Sources and terms are in [data-sources.md](data-sources.md).

**Region.** chr20 first (223 SNVs and 139 indels in the benchmark VCF, before restricting to the benchmark BED). It is a pilot: conclusions need more chromosomes.

**Design.**

- Align the full-depth tumour and normal once, then subsample the BAMs.
- Split the normal reads into two disjoint sets: a 60x matched normal, and a pool used to dilute the tumour.
- Tumour mixtures: total depth 60x, 30x and 15x, each at purity 100, 75, 50, 25 and 10%.
- Purity means the fraction of reads drawn from the tumour cell line. HG008-T is aneuploid, so this is not the same as the fraction of tumour cells.
- Three subsampling seeds per mixture if runtime allows, otherwise one, stated with the results.
- Callers: Mutect2 and Strelka2, same alignments, default filters.

**Scoring.** PASS calls inside the benchmark BED, SNVs and indels separately, with representation-aware comparison. Report precision, recall and 95% intervals, and recall by expected allele fraction. The benchmark covers clonal variants only, so some apparent false positives may be real subclonal variants.

**Plots.** Only completely public data (verdict "Clean" in [data-sources.md](data-sources.md)) may appear in plots whose shape can reveal the underlying data: violin, box, density, histogram, scatter or strip plots, and per-variant tracks. Other sources appear only as summary metrics in tables, or as single aggregate values.

**Limits known in advance.** One cell-line pair; reads sliced from an existing alignment; draft benchmark; in-silico mixtures.

**Acknowledgement.** HG008 data and benchmark: National Institute of Standards and Technology (Genome in a Bottle). Reads are subsampled, mixed and realigned here.

## Results and deviations

Results are in [results-hg008.md](results-hg008.md). Deviations from the protocol above:

- Three seeds were run; they share the same BAMs and the same truth variants.
- Scoring is by plain position and allele matching after normalisation. Missed indels were checked and are not a representation problem: 68 of 82 misses at 60x and full purity have no call of any kind within 10 bp. 95% of the misses have a repeat within 25 bp.
- Indel recall is reported split by repeat context (`scripts/score_strata.sh`).
- SNV false positives were not separated into artefacts and real variants outside the clonal benchmark.

## Other sources

- **GIAB trio** ([results-trio.md](results-trio.md)): one seed; the truth is germline differences between two people, so the allele-fraction bin is uninformative; Mutect2 was limited to the benchmark regions (`--call_in_bed`) because it stalled for hours at centromere pile-ups.
- **SEQC2 HCC1395** ([results-seqc2.md](results-seqc2.md)): one seed; PASS truth variants on chr20 only (1,106 SNVs, 42 indels), with no allele fractions, so no allele-fraction bin. The normal is 61x, so the matched normal is 30x and the dilution pool 31x, and only 30x and 15x tumour depths were run. Only summary tables are published, with no plots that reveal distributions (licence tier "Partly").
- **GIAB Chinese trio** ([results-trio-cn.md](results-trio-cn.md)): HG005 (315x) as tumour, HG006 (106x) as normal, same design as the Ashkenazi trio; one seed; 30x matched normal and 76x dilution pool; depths 60, 30 and 15x. Expected allele fractions are all 0.5, because a hom-alt son variant would need an alt allele from the father and so be excluded from the truth. The Mutect2 SNV recall plateau (about 0.91 at full purity) was traced to `clustered_events` filtering of truth variants at 60x, full purity; the density of the germline-like truth is the likely trigger, which was not tested.
- **GIAB Element AVITI** ([results-aviti.md](results-aviti.md)): same donors and truth as the Illumina Ashkenazi trio, so only platform and aligner differ (AVITI 2x150, BWA-MEM, GRCh38-GIABv3). HG002 89x as tumour, HG003 88x as normal; one seed; 30x matched normal and 58x dilution pool; depths 60, 30 and 15x. It is not an independent sample set, so it is not counted as an independent replicate of the trio result.
