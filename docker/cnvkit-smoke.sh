#!/bin/bash
set -euo pipefail

if [ "$#" -ne 1 ]; then
    echo "usage: $0 {buildtime|identity|segments|batch|helpers|rna}" >&2
    exit 2
fi

mode="$1"
fixture=/opt/cnvkit/share/testdata
data_dir=/opt/cnvkit/share/data
tmp_dirs=()

cleanup() {
    local path
    for path in "${tmp_dirs[@]}"; do
        rm -rf "$path"
    done
}

trap cleanup EXIT
trap 'cleanup; exit 130' HUP INT TERM

assert_file() {
    test -s "$1"
}

assert_calls_vcf() {
    local vcf="$1"
    assert_file "$vcf"
    grep -F '##FORMAT=<ID=DP' "$vcf" >/dev/null
    grep -F '##FORMAT=<ID=AD' "$vcf" >/dev/null
    test "$(grep -vc '^#' "$vcf")" -eq 2
}

make_alignment() {
    local outdir="$1"
    mkdir -p "$outdir"
    python - "$outdir" <<'PY'
from pathlib import Path
import sys

out = Path(sys.argv[1])
reference = "ACGT" * 300
(out / "reference.fa").write_text(">chr1\n" + reference + "\n")
(out / "targets.bed").write_text(
    "chr1\t100\t250\tGENE1\n"
    "chr1\t300\t450\tGENE2\n"
    "chr1\t500\t650\tGENE3\n"
    "chr1\t700\t850\tGENE4\n"
)
(out / "access.bed").write_text("chr1\t90\t900\n")

starts = [101, 126, 151, 176, 201, 301, 326, 351, 376, 401,
          501, 526, 551, 576, 601, 701, 726, 751, 776, 801]
header = "@HD\tVN:1.6\tSO:coordinate\n@SQ\tSN:chr1\tLN:1200\n"
for sample in ("normal", "tumor"):
    rows = [header]
    idx = 0
    for start in starts:
        copies = 1 if sample == "normal" else 1 + (start // 200)
        for copy in range(copies):
            idx += 1
            seq = reference[start - 1 : start - 1 + 50]
            rows.append(
                f"{sample}{idx}\t0\tchr1\t{start}\t60\t50M\t*\t0\t0\t"
                f"{seq}\t{'I' * 50}\n"
            )
    (out / f"{sample}.sam").write_text("".join(rows))

(out / "sites.vcf").write_text(
    "##fileformat=VCFv4.2\n"
    "##contig=<ID=chr1,length=1200>\n"
    "##FORMAT=<ID=GT,Number=1,Type=String,Description=Genotype>\n"
    "#CHROM\tPOS\tID\tREF\tALT\tQUAL\tFILTER\tINFO\tFORMAT\tNORMAL\n"
    "chr1\t101\t.\tA\tC\t60\tPASS\t.\tGT\t0/1\n"
    "chr1\t301\t.\tA\tG\t60\tPASS\t.\tGT\t0/1\n"
)
PY
    samtools faidx "$outdir/reference.fa"
    for sample in normal tumor; do
        samtools view -bS "$outdir/$sample.sam" \
          | samtools sort -o "$outdir/$sample.bam" -
        samtools index "$outdir/$sample.bam"
    done
}

check_runtime_closure() {
    test "$(cnvkit.py version)" = "0.9.14"
    cnvkit.py --help 2>&1 | grep -F 'batch' >/dev/null
    cnvkit.py segment --help 2>&1 | grep -F -- '--rscript-path' >/dev/null
    python - <<'PY'
import importlib.metadata as md
import bioframe
import Bio
import cnvlib
import matplotlib
import numpy
import pandas
import pyfaidx
import pysam
import reportlab
import scipy
import sklearn
import statsmodels

expected = {
    "bioframe": "0.8.0",
    "biopython": "1.87",
    "CNVkit": "0.9.14",
    "matplotlib": "3.10.7",
    "numpy": "2.3.5",
    "pandas": "2.3.3",
    "pyfaidx": "0.8.1.3",
    "pysam": "0.23.3",
    "reportlab": "4.4.10",
    "scikit-learn": "1.7.2",
    "scipy": "1.16.3",
    "statsmodels": "0.14.6",
}
for package, version in expected.items():
    assert md.version(package) == version, (package, md.version(package), version)
PY
    Rscript -e 'stopifnot(requireNamespace("DNAcopy", quietly = TRUE)); cat(as.character(packageVersion("DNAcopy")), "\n")' >/dev/null
    samtools --version | grep -F 'samtools ' >/dev/null
    bcftools --version | grep -F 'bcftools ' >/dev/null
    bgzip --version 2>&1 | grep -F 'bgzip ' >/dev/null
}

smoke_buildtime() {
    check_runtime_closure
}

smoke_identity() {
    check_runtime_closure
    cnvkit.py purity --help 2>&1 | grep -F 'purity' >/dev/null
    for command in \
      cnv_annotate.py cnv_expression_correlate.py cnv_gene_info.py \
      cnv_updater.py genome_instability_index.py guess_baits.py \
      reference2targets.py skg_convert.py; do
        "$command" --help >/dev/null 2>&1
    done
    test -x /opt/cnvkit/bin/snpfilter.sh
    assert_file "$data_dir/access-10kb.hg38.bed"
    assert_file "$data_dir/refFlat_hg38.txt"
    assert_file "$data_dir/ensembl-gene-info.hg38.tsv"
    assert_file "$data_dir/tcga-skcm.cnv-expr-corr.tsv"
    assert_file /opt/cnvkit/share/doc/cnvkit/source.txt
    assert_file /opt/cnvkit/share/doc/cnvkit/pip-freeze.txt
    assert_file /opt/cnvkit/share/doc/cnvkit/system-packages.tsv
    python - "$data_dir/ensembl-gene-info.hg38.tsv" <<'PY'
from pathlib import Path
import sys

from cnvlib import rna

path = Path(sys.argv[1])
table = rna.load_gene_info(path, None)
assert len(table) > 10_000
assert {"chromosome", "start", "end", "gene"}.issubset(table.columns)
PY
}

smoke_segments() {
    local tmp
    tmp="$(mktemp -d /tmp/taf-cnvkit-segments.XXXXXX)"
    tmp_dirs+=("$tmp")
    cp "$fixture/amplicon.cnr" "$tmp/sample.cnr"
    cnvkit.py segment "$tmp/sample.cnr" --method haar \
      --output "$tmp/sample.haar.cns"
    cnvkit.py segment "$tmp/sample.cnr" --method hmm \
      --output "$tmp/sample.hmm.cns"
    cnvkit.py call "$tmp/sample.haar.cns" --method threshold \
      --output "$tmp/sample.call.cns"
    cnvkit.py export seg "$tmp/sample.call.cns" --output "$tmp/sample.seg"
    cnvkit.py export vcf "$tmp/sample.call.cns" --output "$tmp/sample.vcf"
    cnvkit.py scatter "$tmp/sample.cnr" --segment "$tmp/sample.haar.cns" \
      --output "$tmp/scatter.png"
    cnvkit.py heatmap "$tmp/sample.haar.cns" "$tmp/sample.hmm.cns" \
      --output "$tmp/heatmap.pdf"
    for output in sample.haar.cns sample.hmm.cns sample.call.cns \
      sample.seg sample.vcf scatter.png heatmap.pdf; do
        assert_file "$tmp/$output"
    done
    grep -F $'chromosome\tstart\tend' "$tmp/sample.call.cns" >/dev/null
    grep -F '##fileformat=VCF' "$tmp/sample.vcf" >/dev/null
}

smoke_batch() {
    local tmp
    tmp="$(mktemp -d /tmp/taf-cnvkit-batch.XXXXXX)"
    tmp_dirs+=("$tmp")
    make_alignment "$tmp/input"
    mkdir -p "$tmp/output"
    cnvkit.py batch "$tmp/input/tumor.bam" \
      --normal "$tmp/input/normal.bam" \
      --targets "$tmp/input/targets.bed" \
      --fasta "$tmp/input/reference.fa" \
      --method amplicon \
      --segment-method cbs \
      --processes 1 \
      --output-reference "$tmp/output/reference.cnn" \
      --output-dir "$tmp/output" \
      --scatter \
      --diagram
    for output in reference.cnn tumor.targetcoverage.cnn \
      tumor.antitargetcoverage.cnn tumor.cnr tumor.cns tumor.call.cns \
      tumor.bintest.cns tumor-scatter.png tumor-diagram.pdf; do
        assert_file "$tmp/output/$output"
    done
    grep -F $'chromosome\tstart\tend' "$tmp/output/tumor.cnr" >/dev/null
    grep -F $'chromosome\tstart\tend' "$tmp/output/tumor.call.cns" >/dev/null
}

smoke_helpers() {
    local tmp
    tmp="$(mktemp -d /tmp/taf-cnvkit-helpers.XXXXXX)"
    tmp_dirs+=("$tmp")
    make_alignment "$tmp/input"
    guess_baits.py --access "$tmp/input/access.bed" \
      --min-depth 1 --min-length 10 --processes 1 \
      --output "$tmp/guessed.bed" "$tmp/input/tumor.bam"
    assert_file "$tmp/guessed.bed"
    grep -F 'chr1' "$tmp/guessed.bed" >/dev/null

    mkdir -p "$tmp/no-reference" "$tmp/with-reference"
    (
      cd "$tmp/no-reference"
      snpfilter.sh ../input/normal.bam ../input/sites.vcf
    )
    assert_calls_vcf "$tmp/no-reference/calls.vcf"

    bgzip -c "$tmp/input/reference.fa" > "$tmp/input/reference.fa.gz"
    bgzip -t "$tmp/input/reference.fa.gz"
    (
      cd "$tmp/with-reference"
      snpfilter.sh ../input/normal.bam ../input/sites.vcf \
        ../input/reference.fa.gz
    )
    assert_calls_vcf "$tmp/with-reference/calls.vcf"
    grep -F '##reference=file:' "$tmp/with-reference/calls.vcf" >/dev/null

    cat > "$tmp/legacy.targetcoverage.cnn" <<'EOF'
chromosome	start	end	gene	log2
chr1	100	200	GENE1	0
chr1	300	400	Background	-1
EOF
    mkdir -p "$tmp/updated"
    cnv_updater.py "$tmp/legacy.targetcoverage.cnn" \
      --output-dir "$tmp/updated" --suffix .new
    assert_file "$tmp/updated/legacy.new.targetcoverage.cnn"
    grep -F 'Antitarget' "$tmp/updated/legacy.new.targetcoverage.cnn" >/dev/null
}

smoke_rna() {
    local tmp
    tmp="$(mktemp -d /tmp/taf-cnvkit-rna.XXXXXX)"
    tmp_dirs+=("$tmp")
    mkdir -p "$tmp/out"
    cnvkit.py import-rna \
      "$fixture/rna-sample-A.counts.txt" \
      "$fixture/rna-sample-B.counts.txt" \
      "$fixture/rna-sample-C.counts.txt" \
      --format counts \
      --gene-resource "$fixture/rna-gene-resource.tsv" \
      --no-gc --no-txlen \
      --output-dir "$tmp/out" \
      --output "$tmp/summary.tsv"
    for output in rna-sample-A.cnr rna-sample-B.cnr rna-sample-C.cnr; do
        assert_file "$tmp/out/$output"
    done
    assert_file "$tmp/summary.tsv"
    grep -F 'GENE1' "$tmp/summary.tsv" >/dev/null

    cnv_gene_info.py "$fixture/rna-gene-resource.tsv" \
      --output "$tmp/normalized-gene-resource.tsv"
    assert_file "$tmp/normalized-gene-resource.tsv"
    grep -F 'Gene stable ID' "$tmp/normalized-gene-resource.tsv" >/dev/null
}

case "$mode" in
    buildtime) smoke_buildtime ;;
    identity) smoke_identity ;;
    segments) smoke_segments ;;
    batch) smoke_batch ;;
    helpers) smoke_helpers ;;
    rna) smoke_rna ;;
    *)
        echo "unknown smoke mode: $mode" >&2
        exit 2
        ;;
esac
