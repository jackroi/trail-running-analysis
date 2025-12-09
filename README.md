# trail-running-analysis
Statistical analysis of (ultra) trail running

## Reproducing

Data (not tracked by git) goes in `data/`:

- `data/dataset.csv`: raw ITRA dataset (input of `dataset-analysis.Rmd`)
- `data/nations.csv`: nationality code to continent lookup

`dataset-analysis.Rmd` cleans the raw data into `data/trail-clean.csv`, the input of `time.Rmd`.

The R environment (R 4.3.2 + packages pinned in `renv.lock`) runs in Docker:

```sh
docker build -t trail-running-analysis .

# fresh run directory (own copy of the notebooks and its own knitr cache)
scripts/mkrun.sh runs/full

# 1. clean the data: renders the notebook and writes data/trail-clean.csv
scripts/run.sh runs/full data da "dataset-analysis.R out"

# 2. main analysis
scripts/run.sh runs/full data time "time.R out"
```

Rendered HTML goes to `runs/full/out/`, and logs and memory timelines go to `runs/full/<label>.{log,mem}`. Each run uses a 24 GB memory cap, so running out of memory kills the container instead of freezing the machine.

Always render in a fresh run directory. The notebooks cache chunks with knitr, and a stale cache silently mixes in results from older code or other data.

To compare two renders, extract their text outputs and diff them:

```sh
python3 scripts/outputs.py time.html > a.txt
python3 scripts/outputs.py runs/full/out/time.html > b.txt
diff a.txt b.txt
```

For quick tests, `scripts/subset.py` writes a subset of whole races (e.g. `0.05` for 5%). `dataset-analysis.Rmd` fails on small subsets, because some chunks sample 10 rows from filters that match fewer.

### Resources

Measured on 2026-12-09 (6 cores, 31 GB RAM). The subsets of `time.Rmd` take whole races from `data/trail-clean.csv`.

| Notebook | Data | Time | Peak memory |
|---|---|---|---|
| `dataset-analysis.Rmd` | full | 14.5 min | 11.4 GB |
| `time.Rmd` | 5% of races | 3 min | 1.5 GB |
| `time.Rmd` | 20% of races | 8 min | 3.6 GB |
| `time.Rmd` | full | 34 min | 17.2 GB |

### Reproduction check

The committed HTML files were re-rendered from scratch on 2026-12-09 and compared with the originals (2024-01-24):

- `dataset-analysis.html`: all outputs identical, including random samples.
- `time.html`: all fit statistics identical (R², residual standard errors, AIC, deviances, accuracies, train/test sizes). Differences:
  - Stepwise and lasso report `log1p(elevation_gain)` instead of `elevation_gain_res`. The two tie exactly once `log(distance)` is in the model, so the fit is the same; only coefficient names and the `log(distance)` coefficient change.
  - ITRA multinomial coefficients differ at the 5th–6th significant digit (optimizer noise).
  - The winner time test errors changed (MAPE 30% → 13%), and the DNF error tables no longer show `mape` rows. The original HTML had these from an older code version or a stale knitr cache. The new values come from the committed code.
