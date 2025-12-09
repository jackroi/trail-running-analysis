# Render dataset-analysis.Rmd. Its last chunk writes the cleaned data to
# data/trail-clean.csv and data/races-clean.csv.
# Renders in the global environment, as RStudio does: with a custom
# environment knitr's cache serializes the whole dataset with every
# function and fails ("long vectors not supported").
#
# Usage: Rscript dataset-analysis.R [output_dir]
args <- commandArgs(trailingOnly = TRUE)
output_dir <- if (length(args) > 0) args[1] else "."

t0 <- Sys.time()
rmarkdown::render("dataset-analysis.Rmd", output_dir = output_dir, quiet = TRUE)
print(Sys.time() - t0)
