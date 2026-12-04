FROM rocker/r-ver:4.3.2

ENV DEBIAN_FRONTEND=noninteractive

# 1. System libraries and build tools
RUN apt-get update && apt-get install -y --no-install-recommends \
    cmake git \
    libbz2-dev liblzma-dev zlib1g-dev \
    libcurl4-openssl-dev libssl-dev libxml2-dev \
    libpng-dev libjpeg-dev libfontconfig1-dev libfreetype6-dev \
    libharfbuzz-dev libfribidi-dev \
    && rm -rf /var/lib/apt/lists/*

RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
    && update-ca-certificates && rm -rf /var/lib/apt/lists/*

# 2. hmmcopy_utils
RUN git clone --depth 1 https://github.com/shahcompbio/hmmcopy_utils.git /tmp/hmmcopy_utils && \
    cd /tmp/hmmcopy_utils && cmake . && make && \
    cp bin/* /usr/local/bin/ && \
    rm -rf /tmp/hmmcopy_utils

# 3. Core R dependencies, then verify with library() so any failure stops the build
RUN Rscript -e "options(timeout = 3600); \
      install.packages(c('BiocManager','remotes','optparse','data.table','RCurl','XML'), Ncpus = 4); \
      BiocManager::install(c('HMMcopy','GenomicRanges','GenomeInfoDb','rtracklayer','BSgenome'), update = FALSE, ask = FALSE, Ncpus = 4); \
      pkgs <- c('optparse','data.table','BiocManager','remotes','RCurl','XML','HMMcopy','GenomicRanges','GenomeInfoDb','rtracklayer','BSgenome'); \
      ok <- sapply(pkgs, require, character.only = TRUE, quietly = TRUE); \
      if (!all(ok)) { message('Missing: ', paste(pkgs[!ok], collapse = ', ')); quit(status = 1, save = 'no') }"

# 4. Genome packages in their own layer, so a failure here doesn't redo step 3
RUN Rscript -e "options(timeout = 3600); \
      BiocManager::install(c('BSgenome.Hsapiens.UCSC.hg19','BSgenome.Hsapiens.UCSC.hg38'), update = FALSE, ask = FALSE); \
      pkgs <- c('BSgenome.Hsapiens.UCSC.hg19','BSgenome.Hsapiens.UCSC.hg38'); \
      ok <- sapply(pkgs, require, character.only = TRUE, quietly = TRUE); \
      if (!all(ok)) { message('Missing: ', paste(pkgs[!ok], collapse = ', ')); quit(status = 1, save = 'no') }"

# 5. ichorCNA
RUN git clone --depth 1 https://github.com/cyclomics/ichorCNA.git /opt/ichorCNA && \
    Rscript -e "options(repos = BiocManager::repositories()); remotes::install_deps('/opt/ichorCNA', upgrade = 'never', Ncpus = 4)" && \
    R CMD INSTALL /opt/ichorCNA && \
    Rscript -e "library(ichorCNA)"

WORKDIR /data
CMD ["Rscript", "/opt/ichorCNA/scripts/runIchorCNA.R", "--help"]