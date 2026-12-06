#!/usr/bin/env bash
# Download GRCh38 (no alt) FASTA and bwa index, verify, and build .fai and .dict.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p data/ref && cd data/ref
base=https://ftp.ncbi.nlm.nih.gov/genomes/all/GCA/000/001/405/GCA_000001405.15_GRCh38/seqs_for_alignment_pipelines.ucsc_ids
name=GCA_000001405.15_GRCh38_no_alt_analysis_set
curl -sSf "$base/md5checksums.txt" > md5checksums.txt

get() {
  curl -sSfL -C - -o "$1" "$base/$1"
  grep -F "./$1" md5checksums.txt | sed 's#\./##' | md5sum -c -
}

if [ ! -f "$name.fna.bwt" ]; then
  get "$name.fna.bwa_index.tar.gz"
  tar -xzf "$name.fna.bwa_index.tar.gz" && rm "$name.fna.bwa_index.tar.gz"
fi
if [ ! -f "$name.fna" ]; then
  get "$name.fna.gz"
  gunzip "$name.fna.gz"
fi
[ -f "$name.fna.fai" ] || docker run --rm -u "$(id -u):$(id -g)" -v "$PWD:/w" -w /w somabench-align:0.1 samtools faidx "$name.fna"
[ -f "$name.dict" ] || docker run --rm -u "$(id -u):$(id -g)" -v "$PWD:/w" -w /w broadinstitute/gatk:4.6.2.0 gatk CreateSequenceDictionary -R "$name.fna" -O "$name.dict"
