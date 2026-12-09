# Data sources and their terms

Question: how does somatic small-variant calling degrade as tumour purity and depth fall?

Checked 2026-12-06 (rows 6, 11 and 12: 2026-12-09). This is a reading of published pages, not legal advice.

Verdicts:

- **Clean**: an explicit statement permits reuse of both reads and truth set, with open access.
- **Partly**: access is open and no restriction was found, but reads or truth set lack an explicit licence.
- **Hold**: access or terms are restricted or could not be established.

| # | Source | Terms found | Access | Small-variant truth | Illumina depth (tumour / normal) | Verdict |
|---|---|---|---|---|---|---|
| 1 | [GIAB HG008](https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/data_somatic/HG008/) tumour-normal | Donor consented to public release; [NIST terms](https://www.nist.gov/open/license) allow reuse and redistribution with acknowledgement | Open | Draft v0.4: 9,574 SNVs, 9,297 indels | 115x / 118x (mean autosome) | **Clean** |
| 2 | [GIAB Ashkenazi trio](https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/data/AshkenazimTrio/) HG002 (son) and HG003 (father), in-silico mixtures | Donors consented to commercial redistribution; [NIST terms](https://www.nist.gov/open/license) allow reuse with acknowledgement; no access limits stated on the FTP | Open | v4.2.1 germline benchmarks; "somatic" truth = HG002 variants absent from HG003, inside both high-confidence regions | 300x / 300x (HiSeq, novoalign), chr20 slices | **Clean** |
| 3 | [SEQC2 HCC1395](https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/seqc/Somatic_Mutation_WG/) | No data licence found; [NCBI policy](https://www.ncbi.nlm.nih.gov/home/about/policies/) adds no restriction of its own; cell line is research-use | Open | v1.2.1 | about 72x / 61x per BAM used here | Partly; used (summary tables only) |
| 4 | [COLO829](https://doi.org/10.1016/j.xgen.2022.100139), ENA PRJEB27698, includes 10-75% purity series | [SV truth set](https://zenodo.org/records/4716169) is CC BY 4.0; paper says data are usable without access restrictions; no licence on reads | Open | None with a licence (SV only) | 131x / 69x; purity series 98x | Partly |
| 5 | [CASTLE](https://github.com/CASTLE-Panel/castle) cell-line pairs, SRA PRJNA1086849, aligned BAMs on a [public Google bucket](https://console.cloud.google.com/storage/browser/brain-genomics-public/publications/park2024_deepsomatic) | [Calls and benchmarks](https://zenodo.org/records/16595168) are CC BY 4.0; no licence on reads; ethics statement says no consent was received | Open, anonymous range reads | Not usable: the small-variant "benchmarks" are call sets with no confident-region BED. The orthogonal-tools set is Strelka2 output (circular for this study); the orthogonal-technology set is a PacBio+ONT call set | 60-260x / 40-100x, varies by line | Partly; **not used** |
| 6 | [GIAB Chinese trio](https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/data/ChineseTrio/) HG005 (son) and HG006 (father), in-silico mixtures | Personal Genome Project donors, "consented more broadly for many applications, including commercial redistribution" ([Zook et al. 2016, Sci Data](https://www.nature.com/articles/sdata201625)); [NIST terms](https://www.nist.gov/open/license) allow reuse with acknowledgement; no access limits stated on the FTP | Open | v4.2.1 germline benchmarks (GRCh38); "somatic" truth = HG005 variants absent from HG006, inside both high-confidence regions | 300x (son, 2x250) / 100x (father, 2x148), HiSeq, novoalign, GRCh38 hs38d1 BAMs; chr20 slices | **Clean** |
| 7 | [1000 Genomes 30x](https://www.internationalgenome.org/IGSR_disclaimer) | No embargo; "restrictions ... vary"; no named licence | Open | Germline only | 30x | Partly |
| 8 | [SMaHT mixtures](https://doi.org/10.1016/j.xgen.2026.101390) | Paper lists dbGaP phs004193 and a data access committee; truth-set repository has no licence | Unclear | SNV and indel | up to 500x | Hold |
| 9 | [NYGC COLO829 and others](https://github.com/nygenome/3-cancer-cell-lines-on-2-sequencers) | No licence | Raw data in dbGaP | Calls only | not checked | Hold |
| 10 | [DREAM synthetic](https://www.synapse.org/Synapse:syn312572) | Terms page could not be read | Unknown | Yes | not checked | Hold |
| 11 | [GIAB Element AVITI](https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/data/AshkenazimTrio/HG002_NA24385_son/Element_AVITI_20240920/) short-insert 2x150, HG002 and HG003, in-silico mixtures | NIST data-use policy in the README: derivative works and redistribution allowed with acknowledgement; same donors as row 2 | Open | Same "somatic" truth as row 2 (HG002 variants absent from HG003, v4.2.1) | 80x / 79x (89x / 88x non-duplicate on chr20), BWA-MEM on GRCh38-GIABv3; differs from row 2 in platform and aligner, not in samples | **Clean** |
| 12 | [Illumina Platinum Genomes](https://www.illumina.com/platinumgenomes.html) NA12878 and parents, ENA PRJEB3381 | "Freely available", no licence found; README says the other pedigree members' data is "not consented for public release" (dbGaP only) | Open on ENA for NA12878, NA12877 and the grandparents | PG 2017-1.0 for NA12878 and NA12877 only | 50x; raw reads need realigning | Partly; **not used** (a third germline trio adds little; consent picture unclear) |

Not checked: Illumina Platinum Genomes.

## Supporting files

| File | Terms found | Verdict |
|---|---|---|
| [GIAB GRCh38 reference (GIABv3)](https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/release/references/README_GIAB_Mapping_References.md) | CC0, with the NIST data use policy (acknowledge NIST; note modifications) | Clean |

## Plot rule

Only **Clean** sources may appear in plots whose shape can reveal the data (violin, box, density, histogram, scatter, strip, per-variant tracks). All others appear only as summary metrics.
