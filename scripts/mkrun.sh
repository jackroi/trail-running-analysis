#!/bin/bash
# Create a fresh run directory: copies of the notebooks, their shared code,
# renv files and render scripts. Each run has its own knitr cache, so
# results never come from a cache built with other data or older code.
#
# Usage: scripts/mkrun.sh <run_dir>
set -eu
repo=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$1/renv" "$1/out" "$1/data"
cp "$repo"/*.Rmd "$repo"/common.R "$repo"/.Rprofile "$repo"/renv.lock "$1/"
cp "$repo"/renv/activate.R "$repo"/renv/settings.json "$1/renv/"
cp "$repo"/scripts/*.R "$1/"
