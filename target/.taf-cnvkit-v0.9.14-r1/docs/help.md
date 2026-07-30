cnvkit 0.9.14-r1

Purpose:
  Run CNVkit copy-number analysis for targeted, amplicon, exome, whole-genome,
  and RNA sequencing data in a reproducible container.

Usage:
  taf-cnvkit -- --help
  taf-cnvkit cnvkit.py version
  taf-cnvkit cnvkit.py SUBCOMMAND [OPTIONS]
  taf-cnvkit COMMAND [ARGS]

Common workflows:
  taf-cnvkit cnvkit.py batch tumor.bam --normal normal1.bam normal2.bam \
    --targets panel.bed --fasta hg38.fa --output-reference reference.cnn \
    --output-dir cnvkit-out --scatter --diagram --processes 8
  taf-cnvkit cnvkit.py batch tumor.bam --reference reference.cnn \
    --output-dir cnvkit-out --scatter --diagram --processes 8

Individual stages:
  taf-cnvkit cnvkit.py fix targetcoverage.cnn antitargetcoverage.cnn reference.cnn -o sample.cnr
  taf-cnvkit cnvkit.py segment sample.cnr -m cbs -o sample.cns
  taf-cnvkit cnvkit.py call sample.cns -m threshold -o sample.call.cns

Key subcommands:
  batch, target, access, antitarget, autobin, coverage, reference, fix
  segment, call, purity, bintest, segmetrics, metrics, genemetrics, sex
  scatter, diagram, heatmap, breaks, import-rna, import-seg, export

Segmentation:
  cbs            Default; uses packaged Rscript and Bioconductor DNAcopy.
  haar, hmm      Pure Python HaarSeg and general HMM implementations.
  hmm-tumor and hmm-germline are specialized pure Python HMM variants.
  none           Chromosome-arm averages without breakpoint inference.

Packaged commands:
  cnvkit.py, cnv_annotate.py, cnv_expression_correlate.py
  cnv_gene_info.py, cnv_updater.py, genome_instability_index.py
  guess_baits.py, reference2targets.py, skg_convert.py, snpfilter.sh
  python, Rscript, samtools, bcftools, bgzip, tabix

Command-mode note:
  CNVkit subcommands are arguments to cnvkit.py, not executable names.
  Use "taf-cnvkit cnvkit.py batch ...", not "taf-cnvkit batch ...".

RNA copy-number import:
  taf-cnvkit cnvkit.py import-rna sample1.counts.tsv sample2.counts.tsv \
    --format counts \
    --gene-resource /opt/cnvkit/share/data/ensembl-gene-info.hg38.tsv \
    --output-dir rna-cnv --output rna-summary.tsv

Bundled data:
  /opt/cnvkit/share/data contains official release hg38/hg19 access BEDs,
  hg38 annotation/RNA metadata, TCGA SKCM correlation data and examples.
  These are static release assets, not a production genome database.

Inputs and outputs:
  Supply BAM/CRAM, reference FASTA, targets, annotations, VCFs, and cohort
  references explicitly. A batch run normally writes .cnn, .cnr, .cns,
  .call.cns, .bintest.cns, and optional plot files under --output-dir.

Helper boundary:
  guess_baits.py --access invokes packaged samtools depth.
  snpfilter.sh invokes BCFtools, Samtools and bgzip and writes _snps.vcf,
  sites.txt and calls.vcf in the current directory. Modern BCFtools replaces
  the removed Samtools VCF mpileup mode while preserving upstream usage.

Platform and resources:
  Native platforms: linux/amd64 and linux/arm64.
  Memory, CPU, and storage requirements depend on sample count, BAM/CRAM size,
  bin count and --processes. Plotting is headless and needs no display server.

Boundaries:
  No production reference genome, panel, cohort reference, BAM, VCF, or remote
  database is embedded or downloaded automatically. CRAM and snpfilter may need
  a matching user-provided FASTA. Smoke does not establish clinical suitability
  or scientific accuracy on a production cohort.

Detailed documentation:
  https://cnvkit.readthedocs.io/en/stable/
  https://github.com/etal/cnvkit/releases/tag/v0.9.14

Wrapper options:
  taf-cnvkit --help       Show this TAFFISH help.
  taf-cnvkit --version    Show TAFFISH wrapper version.
  taf-cnvkit -- --help    Pass --help to the default cnvkit.py command.

Notes:
  TAFFISH packaging and upstream CNVkit are Apache-2.0.
  Cite Talevich et al. 2016, doi:10.1371/journal.pcbi.1004873.
