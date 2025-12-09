# Render dataset-analysis.Rmd and write the cleaned data, exactly as its
# save chunk (eval=FALSE in the notebook) would.
# Renders in the global environment, as RStudio does: with a custom
# environment knitr's cache serializes the whole dataset with every
# function and fails ("long vectors not supported").
#
# Usage: Rscript dataset-analysis.R [output_dir]
args <- commandArgs(trailingOnly = TRUE)
output_dir <- if (length(args) > 0) args[1] else "."

t0 <- Sys.time()
rmarkdown::render("dataset-analysis.Rmd", output_dir = output_dir, quiet = TRUE)
write.csv(trail, "data/trail-clean.csv", quote = TRUE, na = "", row.names = FALSE)
write.csv(races, "data/races-clean.csv", quote = TRUE, na = "", row.names = FALSE)
print(Sys.time() - t0)
