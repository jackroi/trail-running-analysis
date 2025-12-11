# Render itra-points.Rmd (needs common.R, data/trail-clean.csv and data/nations.csv).
#
# Usage: Rscript itra-points.R [output_dir]
args <- commandArgs(trailingOnly = TRUE)
output_dir <- if (length(args) > 0) args[1] else "."

t0 <- Sys.time()
rmarkdown::render("itra-points.Rmd", output_dir = output_dir, quiet = TRUE)
print(Sys.time() - t0)
