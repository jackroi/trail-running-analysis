# Reproducible R environment for the analysis.
# R version matches renv.lock (4.3.2); packages are restored from renv.lock.
#
# Build:  docker build -t trail-running-analysis .
# Render: see README.md

FROM rocker/r-ver:4.3.2

# System libraries needed by packages in renv.lock
# (curl/openssl/httr, xml, qqconf -> fftw, nloptr -> nlopt/cmake)
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        libcurl4-openssl-dev \
        libssl-dev \
        libxml2-dev \
        libfftw3-dev \
        libnlopt-dev \
        cmake \
    && rm -rf /var/lib/apt/lists/*

# pandoc, required by rmarkdown to render HTML
RUN /rocker_scripts/install_pandoc.sh

# Keep the renv library outside the project directory, so mounting the
# project at runtime doesn't hide the installed packages.
ENV RENV_PATHS_LIBRARY=/opt/renv/library \
    RENV_PATHS_CACHE=/opt/renv/cache \
    RENV_CONFIG_REPOS_OVERRIDE=https://packagemanager.posit.co/cran/__linux__/jammy/latest

WORKDIR /project

COPY renv.lock .Rprofile ./
COPY renv/activate.R renv/settings.json renv/

RUN Rscript -e 'renv::restore(prompt = FALSE)' \
    && chmod -R a+rX /opt/renv

# Allow running as the host user (docker run --user ...)
ENV HOME=/tmp
