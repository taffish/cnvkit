# CNVkit

CNVkit detects and visualizes copy number variation in targeted, exome, whole-genome and RNA sequencing data.

CNVkit is developed by the [CNVkit project](https://cnvkit.readthedocs.io/en/stable/). [TAFFISH](https://taffish.com) maintains this package and its container images.

> If you find TAFFISH useful in your research, please [cite our paper](https://doi.org/10.1093/bioinformatics/btag825).

**TAFFISH Tool** · `cnvkit` · `0.9.14-r1`

📖 **Usage guide** — See how to install and use this version on [TAFFISH Hub](https://taffish.github.io/en/apps/cnvkit/0.9.14-r1/).\
📦 **Container images** — Available on [Docker Hub](https://hub.docker.com/r/taffish/cnvkit) and [GHCR](https://github.com/taffish/cnvkit/pkgs/container/cnvkit).

**[Installation](#installation) · [Quick Start](#quick-start) · [Usage](#usage) · [Inputs and Outputs](#inputs-and-outputs) · [Technical Details](#technical-details) · [Citation](#license-and-citation)**

## What's Included

CNVkit 0.9.14 uses `cnvkit.py` for copy-number analysis and plotting. The release includes hg19 and hg38 interval files and hg38 annotations. Supply project-specific references separately.

- `guess_baits.py` and `reference2targets.py` recover target regions. `cnv_updater.py` and `skg_convert.py` convert tables.
- `cnv_annotate.py` and `cnv_gene_info.py` handle gene annotations. `cnv_expression_correlate.py` and `genome_instability_index.py` summarize associations and instability.
- The updated `snpfilter.sh` uses BCFtools for variant calls and writes `_snps.vcf`, `sites.txt` and `calls.vcf` in the working directory. Existing files with these names can be overwritten.

## Installation

New to TAFFISH? [Install TAFFISH](https://github.com/taffish/taffish-docs/blob/main/en/quick-start.en.md#install-taffish) and prepare a supported container backend first.

Container platforms: `linux/amd64`, `linux/arm64`.

```sh
taf update
taf install cnvkit 0.9.14-r1
```

## Quick Start

Use a coordinate-sorted, indexed `sample.bam` and `targets.bed` with matching reference coordinates.

```sh
taf-cnvkit-v0.9.14-r1 cnvkit.py coverage targets.bed sample.bam -o sample.targetcoverage.cnn
```

Check `sample.targetcoverage.cnn` for coverage by target interval. This command does not produce copy-number calls.

## Usage

Show wrapper and upstream help:

```sh
taf-cnvkit --help
taf-cnvkit -- --help
taf-cnvkit cnvkit.py version
taf-cnvkit cnvkit.py batch --help
```

Build a pooled reference and process tumor BAMs:

```sh
taf-cnvkit cnvkit.py batch tumor1.bam tumor2.bam \
  --normal normal1.bam normal2.bam normal3.bam \
  --targets panel.bed \
  --fasta hg38.fa \
  --output-reference panel-reference.cnn \
  --output-dir cnvkit-out \
  --scatter --diagram \
  --processes 8
```

Reuse an existing reference:

```sh
taf-cnvkit cnvkit.py batch tumor.bam \
  --reference panel-reference.cnn \
  --output-dir cnvkit-out \
  --scatter --diagram \
  --processes 8
```

Run individual stages:

```sh
taf-cnvkit cnvkit.py coverage targets.bed sample.bam -o sample.targetcoverage.cnn
taf-cnvkit cnvkit.py fix sample.targetcoverage.cnn sample.antitargetcoverage.cnn reference.cnn -o sample.cnr
taf-cnvkit cnvkit.py segment sample.cnr -m cbs -o sample.cns
taf-cnvkit cnvkit.py call sample.cns -m threshold -o sample.call.cns
taf-cnvkit cnvkit.py scatter sample.cnr -s sample.call.cns -o sample-scatter.pdf
```

Use a pure Python segmenter when R/CBS is not desired:

```sh
taf-cnvkit cnvkit.py segment sample.cnr -m haar -o sample.haar.cns
taf-cnvkit cnvkit.py segment sample.cnr -m hmm -o sample.hmm.cns
```

Import RNA gene counts with the bundled hg38 gene resource:

```sh
taf-cnvkit cnvkit.py import-rna sample1.counts.tsv sample2.counts.tsv \
  --format counts \
  --gene-resource /opt/cnvkit/share/data/ensembl-gene-info.hg38.tsv \
  --output-dir rna-cnv \
  --output rna-summary.tsv
```

Use the Python API from a mounted script:

```python
# analysis.py
import cnvlib
from cnvlib import commands

print(cnvlib.__version__)
```

```sh
taf-cnvkit python analysis.py
```

### Command Mode

The default upstream command is `cnvkit.py`. Option-leading arguments go to it
through the TAFFISH separator:

```sh
taf-cnvkit -- --help
```

CNVkit subcommands are arguments to `cnvkit.py`, not container executables.
Use `taf-cnvkit cnvkit.py batch ...`, not bare `taf-cnvkit batch ...`.

Automatic command mode is available for real packaged executables such as:

```sh
taf-cnvkit guess_baits.py --help
taf-cnvkit snpfilter.sh sample.bam germline-sites.vcf.gz
taf-cnvkit Rscript analysis.R
taf-cnvkit samtools view -H sample.bam
```

### TAFFISH help

```sh
taf-cnvkit-v0.9.14-r1 --help
```

See [this release on TAFFISH Hub](https://taffish.github.io/en/apps/cnvkit/0.9.14-r1/) for the original help and, where available, structured guides, parameters and command previews.

## Inputs and Outputs

### Outputs and Resources

CNVkit follows upstream output naming. A typical `batch` run produces coverage
`.cnn`, corrected `.cnr`, segmented `.cns`, called `.call.cns`, bintest tables,
and optional scatter/diagram files under `--output-dir`.

Memory, CPU, and temporary-space needs scale with BAM/CRAM size, bin count,
sample count, and `--processes`. Large cohorts and WGS analyses should use an
explicit output directory on sufficiently provisioned storage. Plotting uses a
headless Matplotlib backend and does not require X11 or a browser.

Native container platforms are `linux/amd64` and `linux/arm64`. Both use the
same CNVkit source and exact Python requirement set; R/DNAcopy and HTS helpers
come from the corresponding Debian architecture packages.

## Technical Details

Release: [v0.9.14-r1](https://github.com/taffish/cnvkit/tree/v0.9.14-r1) · [Package manifest](https://github.com/taffish/cnvkit/blob/b62c16d39a022ad9dfe8390b075b4b74204e8b6e/taffish.toml) · Image: `ghcr.io/taffish/cnvkit:0.9.14-r1`

<details>
<summary>Package overview</summary>

`cnvkit` packages [CNVkit](https://github.com/etal/cnvkit) for TAFFISH.

Package identity:

- name: `cnvkit`
- command: `taf-cnvkit`
- kind: `tool`
- version: `0.9.14-r1`
- container image: `ghcr.io/taffish/cnvkit:0.9.14-r1`
- native platforms: `linux/amd64`, `linux/arm64`
- default upstream command: `cnvkit.py`
- TAFFISH app license: Apache-2.0
- upstream release: `etal/cnvkit` `v0.9.14`
- upstream runtime identity: `0.9.14`

</details>

<details>
<summary>What This App Packages</summary>

This app installs CNVkit 0.9.14 from the checksum-pinned official GitHub tag
archive. CNVkit detects and visualizes copy-number variation from targeted,
amplicon, whole-exome, whole-genome, and gene-expression sequencing data.

The image includes the complete declared Python dependency graph, R with the
Bioconductor `DNAcopy` package for the default CBS segmenter, and the upstream
helper runtime: Samtools, BCFtools, bgzip, and tabix. It also retains all nine
Python console scripts and a compatibility-maintained `snpfilter.sh` helper;
the unmodified upstream script remains in the image for auditability.

Python dependency minima are pinned to the exact versions in upstream
`requirements/min.txt`. Resolved Python and Debian package inventories are
stored at `/opt/cnvkit/share/doc/cnvkit/pip-freeze.txt` and
`/opt/cnvkit/share/doc/cnvkit/system-packages.tsv`.

</details>

<details>
<summary>Scope</summary>

This app supports the complete CNVkit 0.9.14 command surface, including:

- reference construction and sample processing with `batch`
- target, antitarget, access, autobin, coverage, reference, and fix stages
- CBS, Haar, HMM, tumor-HMM, germline-HMM, and no-segmentation modes
- copy-number calling, purity/ploidy estimation, bin and segment statistics
- scatter, chromosome-diagram, and heatmap output in a headless container
- BED, SEG, VCF, THetA, Nexus, CDT/JTV, and GISTIC-oriented import/export paths
- RNA expression import with user-supplied or bundled gene metadata
- the packaged CNVkit Python API through the isolated `python` interpreter

CNVkit is a research analysis toolkit. Packaging smoke tests verify executable
and representative data paths; they do not constitute clinical validation or
scientific validation for a production cohort.

</details>

<details>
<summary>Packaged Commands</summary>

- `cnvkit.py`: main CNVkit dispatcher and default command
- `cnv_annotate.py`: annotate genes with external information
- `cnv_expression_correlate.py`: calculate expression/CNV correlations
- `cnv_gene_info.py`: normalize Ensembl BioMart gene metadata
- `cnv_updater.py`: update older CNVkit coverage tables
- `genome_instability_index.py`: summarize genome instability
- `guess_baits.py`: infer captured regions from BAM depth
- `reference2targets.py`: recover target and antitarget regions from a reference
- `skg_convert.py`: convert supported genomic table formats
- `snpfilter.sh`: call provided germline-heterozygous sites in a tumor BAM
- `python`, `Rscript`, `samtools`, `bcftools`, `bgzip`, and `tabix`: declared runtime helpers

`snpfilter.sh` preserves the upstream interface and writes `_snps.vcf`,
`sites.txt`, and `calls.vcf` in the current working directory. CNVkit 0.9.14
still calls the VCF mode removed from modern `samtools mpileup`; this image uses
the maintained `bcftools mpileup` equivalent and retains the original script at
`/opt/cnvkit/share/upstream/scripts/snpfilter.sh`. An optional reference must be
bgzip-compressed and compatible with the BAM/VCF chromosome names.

</details>

<details>
<summary>Boundaries</summary>

- Default CBS segmentation requires the packaged `Rscript` and `DNAcopy`.
- Haar and HMM modes are Python implementations and do not require R.
- CRAM decoding may require a matching reference FASTA supplied by the user.
- `guess_baits.py --access` invokes the packaged Samtools executable.
- `snpfilter.sh` invokes BCFtools, Samtools, and bgzip; all are included. The
  packaged helper replaces only the removed Samtools VCF call.
- The bundled hg38 data does not replace project-specific reference validation.
- Host-only executables are not visible inside the container and are not used
  as hidden fallbacks.

</details>

<details>
<summary>Testing</summary>

Independent offline smoke containers cover:

- exact runtime version, top-level/subcommand help, all console-script entry
  points, direct Python imports, R/DNAcopy, Samtools, BCFtools, and bgzip
- bundled hg38 gene-resource parsing and provenance inventories
- real Haar and HMM segmentation, threshold calling, SEG/VCF export, scatter,
  and heatmap generation on an upstream fixture
- an end-to-end synthetic amplicon BAM workflow through coverage, reference,
  fix, default CBS, call, bintest, scatter, and diagram outputs
- real `guess_baits.py` Samtools depth use and `snpfilter.sh` HTS helper use
- real RNA count import and BioMart gene-resource normalization

The Dockerfile runs only an architecture-safe identity/import subset during
buildx construction. Full R segmentation and rendering remain runtime smoke
tests so emulated arm64 image construction is not coupled to heavy plotting.

</details>

## License and Citation

TAFFISH packaging: `Apache-2.0`.

Upstream license information: Apache-2.0.

### Data and References

No production genome, BAM/CRAM, panel design, cohort reference, or sample VCF is
embedded. Supply those project resources explicitly.

The 44 MB data directory distributed in the official CNVkit release is retained
at `/opt/cnvkit/share/data` and linked as `/opt/cnvkit/data`. It includes:

- hg38/hg19 accessible-region BED files
- hg38 `refFlat` annotation
- hg38 Ensembl gene metadata for `import-rna`
- the TCGA SKCM CNV/expression correlation table
- upstream interval examples

These are static release assets, not a networked database. They may be useful
defaults, but their genome build and biological assumptions must match the
analysis. For other organisms or assemblies, create and pass corresponding
resources rather than reusing hg38 tables.

CNVkit core local-file workflows and all packaging smoke paths run offline.
The app does not download references or databases during normal execution.

TAFFISH app packaging is Apache-2.0. Upstream CNVkit is also Apache-2.0; the
upstream license and documentation are retained under `/opt/cnvkit/share/`.

Please cite:

> Talevich E, Shain AH, Botton T, Bastian BC. CNVkit: Genome-Wide Copy Number
> Detection and Visualization from Targeted DNA Sequencing. PLoS Comput Biol.
> 2016;12(4):e1004873. <https://doi.org/10.1371/journal.pcbi.1004873>

Also cite the method-specific literature requested by upstream for the chosen
segmentation method.

### Citing TAFFISH

Han K et al. [TAFFISH: shell-native command-level reproducibility for bioinformatics](https://doi.org/10.1093/bioinformatics/btag825). *Bioinformatics*. 2026;42(12):btag825.
