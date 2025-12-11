# trail-running-analysis
Statistical analysis of (ultra) trail running

## Notebooks

- `dataset-analysis.Rmd`: exploration and cleaning of the raw data.
- `time.Rmd`: the main analysis, models of the finishing time of the runners and of the winners.
- `itra-points.Rmd` and `dnf.Rmd`: two side analyses, done mostly for fun and to experiment with other models: reverse engineering the ITRA points, and predicting the runners who don't finish (DNF).

The last three share the libraries, helper functions, data loading and final cleaning in `common.R`, which each notebook reads with `knitr::read_chunk()`.

## Reproducing

Data (not tracked by git) goes in `data/`:

- `data/dataset.csv`: raw ITRA dataset (input of `dataset-analysis.Rmd`)
- `data/nations.csv`: nationality code to continent lookup

`dataset-analysis.Rmd` cleans the raw data into `data/trail-clean.csv`, the input of the other notebooks.

The R environment (R 4.3.2 + packages pinned in `renv.lock`) runs in Docker:

```sh
docker build -t trail-running-analysis .

# fresh run directory (own copy of the notebooks and its own knitr cache)
scripts/mkrun.sh runs/full

# 1. clean the data: renders the notebook and writes data/trail-clean.csv
scripts/run.sh runs/full data da "dataset-analysis.R out"

# 2. main analysis
scripts/run.sh runs/full data time "time.R out"

# 3. side analyses (independent of each other and of step 2)
scripts/run.sh runs/full data itra "itra-points.R out"
scripts/run.sh runs/full data dnf "dnf.R out"
```

Don't run the renders of steps 2 and 3 at the same time: together they can exceed the memory of the machine.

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

Measured on a machine with 6 cores and 31 GB RAM. The subsets of `time.Rmd` take whole races from `data/trail-clean.csv`. The subset timings come from the original reproduction (2026-12-09), before the fixes in `ISSUES.md` added the mixed-effects and ordinal models, and when `time.Rmd` still included the ITRA points and DNF sections; the full runs are current.

| Notebook | Data | Time | Peak memory |
|---|---|---|---|
| `dataset-analysis.Rmd` | full | 14.5 min | 11.4 GB |
| `time.Rmd` | 5% of races | 3 min | 1.5 GB |
| `time.Rmd` | 20% of races | 8 min | 3.6 GB |
| `time.Rmd` | full | 19.5 min | 13.2 GB |
| `itra-points.Rmd` | full | 4 min | 7.5 GB |
| `dnf.Rmd` | full | 5.5 min | 9.4 GB |

Peak memory of the full `time.Rmd` render varies by a few GB between runs (13–21 GB seen), so the 24 GB cap leaves little margin.

### Reproduction check (original analysis)

Before any fix, the committed HTML files were re-rendered from scratch on 2026-12-09 and compared with the originals (2024-01-24). This confirmed that the environment reproduces the original analysis:

- `dataset-analysis.html`: all outputs identical, including random samples.
- `time.html`: all fit statistics identical (R², residual standard errors, AIC, deviances, accuracies, train/test sizes). Differences:
  - Stepwise and lasso reported `log1p(elevation_gain)` instead of `elevation_gain_res`. The two tied exactly once `log(distance)` was in the model, so the fit was the same; only coefficient names and the `log(distance)` coefficient changed.
  - ITRA multinomial coefficients differed at the 5th–6th significant digit (optimizer noise).
  - The winner time test errors changed (MAPE 30% → 13%), and the DNF error tables no longer showed `mape` rows. The original HTML had these from an older code version or a stale knitr cache.

### Current state

The analysis has since been changed on purpose, so the committed HTML files no longer match the 2024 originals. The fixes (bugs, data leakage, collinearity of `elevation_gain_res`, race-level cross-validation folds, mixed-effects models, the DNF methodology, the ITRA scoring change, prose) are listed in the git history, one commit per issue, and `ISSUES.md` tracks the remaining ones. Changes that alter results are also noted in the text of the notebooks. The ITRA points and DNF sections, originally at the end of `time.Rmd`, are now separate notebooks, with the same results. The committed HTML files are rendered from the committed code, from scratch, as described above.
