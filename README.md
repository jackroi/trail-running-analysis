# trail-running-analysis
Statistical analysis of (ultra) trail running

## Reproducing

Data (not tracked by git) goes in `data/`:

- `data/dataset.csv`: raw ITRA dataset (input of `dataset-analysis.Rmd`)
- `data/nations.csv`: nationality code to continent lookup

The R environment (R 4.3.2 + packages pinned in `renv.lock`) runs in Docker:

```sh
docker build -t trail-running-analysis .

# render a notebook (output is written to the project folder)
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD":/project \
  trail-running-analysis Rscript -e 'rmarkdown::render("dataset-analysis.Rmd")'
```
