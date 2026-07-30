FROM python:3.12-slim-bookworm AS builder

ARG CNVKIT_VERSION=0.9.14
ARG CNVKIT_COMMIT=888b0da80696b7ba26a4ee2676e2456b0339c0bf
ARG CNVKIT_TARBALL_URL=https://github.com/etal/cnvkit/archive/refs/tags/v0.9.14.tar.gz
ARG CNVKIT_TARBALL_SHA256=800cbdf0250e06f5e295f6d71be1707a550a18547b7d442e1df80252dce13e53

ENV DEBIAN_FRONTEND=noninteractive
ENV PIP_DISABLE_PIP_VERSION_CHECK=1
ENV PYTHONNOUSERSITE=1
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV PATH=/opt/cnvkit/venv/bin:/usr/local/bin:/usr/local/sbin:/usr/sbin:/usr/bin:/sbin:/bin

RUN set -eux; \
    for attempt in 1 2 3 4 5; do \
      if apt-get -o Acquire::Retries=5 update \
       && apt-get -o Acquire::Retries=5 install -y --no-install-recommends \
            ca-certificates \
            curl; then \
        break; \
      fi; \
      if [ "${attempt}" = "5" ]; then exit 1; fi; \
      sleep 5; \
    done; \
    rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*.deb

WORKDIR /tmp/build

RUN --mount=type=cache,target=/root/.cache/pip set -eux; \
    curl --retry 5 --retry-delay 2 --retry-all-errors -fsSL \
      "${CNVKIT_TARBALL_URL}" -o cnvkit.tar.gz; \
    echo "${CNVKIT_TARBALL_SHA256}  cnvkit.tar.gz" | sha256sum -c -; \
    mkdir -p src; \
    tar -xzf cnvkit.tar.gz -C src --strip-components=1; \
    test "$(cat src/cnvlib/_version.py)" = "__version__ = \"${CNVKIT_VERSION}\""; \
    python -m venv --copies /opt/cnvkit/venv; \
    /opt/cnvkit/venv/bin/python -m pip install --root-user-action=ignore \
      --only-binary=:all: -r src/requirements/min.txt; \
    /opt/cnvkit/venv/bin/python -m pip install --root-user-action=ignore \
      --no-deps ./src; \
    /opt/cnvkit/venv/bin/python -m pip check; \
    /opt/cnvkit/venv/bin/python -c 'import importlib.metadata as md; assert md.version("CNVkit") == "0.9.14"'

RUN set -eux; \
    mkdir -p \
      /opt/cnvkit/bin \
      /opt/cnvkit/share/data \
      /opt/cnvkit/share/doc/cnvkit/upstream-doc \
      /opt/cnvkit/share/upstream/scripts \
      /opt/cnvkit/share/licenses/cnvkit \
      /opt/cnvkit/share/testdata; \
    cp src/scripts/snpfilter.sh /opt/cnvkit/share/upstream/scripts/snpfilter.sh; \
    cp -a src/data/. /opt/cnvkit/share/data/; \
    cp -a src/doc/. /opt/cnvkit/share/doc/cnvkit/upstream-doc/; \
    cp src/README.rst src/pyproject.toml src/requirements/core.txt \
      src/requirements/min.txt /opt/cnvkit/share/doc/cnvkit/; \
    cp src/LICENSE /opt/cnvkit/share/licenses/cnvkit/LICENSE; \
    cp src/test/formats/amplicon.cnr /opt/cnvkit/share/testdata/amplicon.cnr; \
    cp src/test/formats/rna-gene-resource.tsv \
      src/test/formats/rna-sample-A.counts.txt \
      src/test/formats/rna-sample-B.counts.txt \
      src/test/formats/rna-sample-C.counts.txt \
      /opt/cnvkit/share/testdata/; \
    { \
      printf 'upstream_name=CNVkit\n'; \
      printf 'upstream_repo=https://github.com/etal/cnvkit\n'; \
      printf 'upstream_tag=v%s\n' "${CNVKIT_VERSION}"; \
      printf 'upstream_commit=%s\n' "${CNVKIT_COMMIT}"; \
      printf 'runtime_source=official GitHub tag archive\n'; \
      printf 'source_url=%s\n' "${CNVKIT_TARBALL_URL}"; \
      printf 'source_sha256=%s\n' "${CNVKIT_TARBALL_SHA256}"; \
      printf 'python_requirements=upstream requirements/min.txt\n'; \
      printf 'bundled_data=/opt/cnvkit/share/data\n'; \
    } > /opt/cnvkit/share/doc/cnvkit/source.txt

RUN /opt/cnvkit/venv/bin/python <<'PY' > /opt/cnvkit/share/doc/cnvkit/pip-freeze.txt
import importlib.metadata as md

rows = []
for dist in md.distributions():
    name = dist.metadata.get("Name")
    if name:
        rows.append((name.lower(), f"{name}=={dist.version}"))
for _, row in sorted(rows):
    print(row)
PY

RUN set -eux; \
    site_packages="$(/opt/cnvkit/venv/bin/python -c 'import sysconfig; print(sysconfig.get_paths()["purelib"])')"; \
    find "$site_packages" -depth -type d \( -name test -o -name tests \) -exec rm -rf '{}' +; \
    rm -rf "$site_packages/numpy/_core/include" \
      "$site_packages/pysam/include" /opt/cnvkit/venv/include; \
    find /opt/cnvkit/venv -type d -name '__pycache__' -prune -exec rm -rf '{}' +; \
    find /opt/cnvkit/venv -type f \( -name '*.pyc' -o -name '*.pyo' -o -name '*.a' \) -delete; \
    rm -rf \
      "$site_packages/pip" "$site_packages"/pip-*.dist-info \
      "$site_packages/setuptools" "$site_packages"/setuptools-*.dist-info; \
    rm -f /opt/cnvkit/venv/bin/pip /opt/cnvkit/venv/bin/pip3 \
      /opt/cnvkit/venv/bin/pip3.12; \
    rm -rf /root/.cache /tmp/build

FROM python:3.12-slim-bookworm AS runtime

ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONNOUSERSITE=1
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV MPLBACKEND=Agg
ENV MPLCONFIGDIR=/tmp/matplotlib
ENV XDG_CACHE_HOME=/tmp/xdg-cache
ENV XDG_CONFIG_HOME=/tmp/xdg-config
ENV XDG_DATA_HOME=/tmp/xdg-data
ENV PATH=/opt/cnvkit/bin:/opt/cnvkit/venv/bin:/usr/local/bin:/usr/local/sbin:/usr/sbin:/usr/bin:/sbin:/bin

RUN set -eux; \
    for attempt in 1 2 3 4 5; do \
      if apt-get -o Acquire::Retries=5 update \
       && apt-get -o Acquire::Retries=5 install -y --no-install-recommends \
            bash \
            bcftools \
            bzip2 \
            ca-certificates \
            coreutils \
            findutils \
            fonts-dejavu-core \
            gawk \
            grep \
            gzip \
            libgomp1 \
            libstdc++6 \
            r-base-core \
            r-bioc-dnacopy \
            samtools \
            sed \
            tabix \
            xz-utils \
            zlib1g; then \
        break; \
      fi; \
      if [ "${attempt}" = "5" ]; then exit 1; fi; \
      sleep 5; \
    done; \
    rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*.deb \
      /root/.cache

COPY --from=builder /opt/cnvkit /opt/cnvkit
COPY docker/cnvkit-smoke.sh /opt/cnvkit/share/testdata/cnvkit-smoke.sh
COPY docker/snpfilter.sh /opt/cnvkit/bin/snpfilter.sh

RUN set -eux; \
    chmod 0755 /opt/cnvkit/bin/snpfilter.sh \
      /opt/cnvkit/share/testdata/cnvkit-smoke.sh; \
    ln -s /opt/cnvkit/share/data /opt/cnvkit/data; \
    ln -s /opt/cnvkit/share/doc/cnvkit/upstream-doc /opt/cnvkit/doc; \
    dpkg-query -W -f='${binary:Package}\t${Version}\n' | sort \
      > /opt/cnvkit/share/doc/cnvkit/system-packages.tsv; \
    { \
      printf 'r_dnacopy_source=Debian bookworm r-bioc-dnacopy\n'; \
      printf 'r_dnacopy_version='; \
      Rscript -e 'cat(as.character(packageVersion("DNAcopy")), "\\n", sep = "")'; \
      printf 'samtools_version='; \
      samtools --version | sed -n '1s/^samtools //p'; \
      printf 'bcftools_version='; \
      bcftools --version | sed -n '1s/^bcftools //p'; \
    } >> /opt/cnvkit/share/doc/cnvkit/source.txt; \
    /opt/cnvkit/share/testdata/cnvkit-smoke.sh buildtime; \
    find /opt/cnvkit/venv /usr/lib/R/site-library/DNAcopy -type f \
      -name '*.so' ! -path '*/*.libs/*' -print0 \
      | xargs -0 -r ldd > /tmp/cnvkit-ldd.txt 2>&1 || true; \
    if grep -F 'not found' /tmp/cnvkit-ldd.txt; then exit 1; fi; \
    rm -rf /tmp/cnvkit-* /tmp/matplotlib /tmp/xdg-cache \
      /tmp/xdg-config /tmp/xdg-data /root/.cache

WORKDIR /root

ENV TAFFISH_ENV=TAFFISH
ENV TAFFISH_NAME=cnvkit
