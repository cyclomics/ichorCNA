FROM rocker/r-ver:4.3.2

ENV DEBIAN_FRONTEND=noninteractive

# 1. Build tools and system libs (needed for hmmcopy_utils and Bioconductor packages)
RUN apt-get update && apt-get install -y --no-install-recommends \
    cmake \
    git \
    libbz2-dev \
    liblzma-dev \
    libcurl4-openssl-dev \
    libssl-dev \
    libxml2-dev \
    zlib1g-dev \
    libpng-dev \
    libjpeg-dev \
    libfontconfig1-dev \
    libfreetype6-dev \
    libharfbuzz-dev \
    libfribidi-dev \
    && rm -rf /var/lib/apt/lists/*

# 2. Build hmmcopy_utils (provides readCounter)
RUN git clone --depth 1 https://github.com/shahcompbio/hmmcopy_utils.git /tmp/hmmcopy_utils && \
    cd /tmp/hmmcopy_utils && \
    cmake . && make && \
    cp bin/* /usr/local/bin/ && \
    rm -rf /tmp/hmmcopy_utils

# 3. R packages (fail the build if any are missing afterwards)
RUN Rscript -e "install.packages(c('BiocManager', 'remotes', 'optparse', 'plyr'), Ncpus = 4)" && \
    Rscript -e "BiocManager::install(c('HMMcopy', 'GenomicRanges', 'GenomeInfoDb', 'BSgenome.Hsapiens.UCSC.hg19', 'BSgenome.Hsapiens.UCSC.hg38'), update = FALSE, ask = FALSE, Ncpus = 4)" && \
    Rscript -e "for (p in c('optparse','plyr','HMMcopy','GenomicRanges','GenomeInfoDb','BSgenome.Hsapiens.UCSC.hg19','BSgenome.Hsapiens.UCSC.hg38')) if (!requireNamespace(p, quietly = TRUE)) stop('Failed to install: ', p)"

# 4. ichorCNA: install its remaining dependencies (CRAN + Bioconductor), then the package itself
RUN git clone --depth 1 https://github.com/cyclomics/ichorCNA.git /opt/ichorCNA && \
    Rscript -e "options(repos = BiocManager::repositories()); remotes::install_deps('/opt/ichorCNA', dependencies = c('Depends','Imports','LinkingTo'), upgrade = 'never', Ncpus = 4)" && \
    R CMD INSTALL /opt/ichorCNA && \
    Rscript -e "library(ichorCNA)"

WORKDIR /data

CMD ["Rscript", "/opt/ichorCNA/scripts/runIchorCNA.R", "--help"]