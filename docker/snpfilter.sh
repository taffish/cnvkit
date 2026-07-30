#!/bin/bash
set -euo pipefail

# Call the given germline-heterozygous SNPs in a tumor sample.
# Output filenames intentionally match the upstream helper contract.
if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
    echo "usage: $0 bam vcf [fasta]" >&2
    exit 1
fi

bam="$1"
vcf="$2"
fasta="${3:-}"

fa_opts=(--no-reference)
if [ -n "$fasta" ]; then
    bgzip -r "$fasta"
    if [ ! -e "${fasta}.fai" ]; then
        samtools faidx "$fasta"
    fi
    fa_opts=(--fasta-ref "$fasta")
fi

bcftools view --exclude-uncalled --trim-alt-alleles --genotype ^miss \
    --output-type v --output-file _snps.vcf "$vcf"
bcftools query -f '%CHROM\t%POS\n' _snps.vcf > sites.txt
test -s sites.txt

# Samtools removed its legacy VCF-generating mpileup mode. BCFtools provides
# the maintained equivalent and preserves the DP/AD fields CNVkit consumes.
bcftools mpileup \
    --ignore-RG --skip-indels --count-orphans \
    --annotate FORMAT/DP,FORMAT/AD \
    "${fa_opts[@]}" \
    --regions-file sites.txt \
    --output-type v --output calls.vcf \
    "$bam"
