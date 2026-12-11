# Reproducing the analysis

## Data

The data isn't tracked by git. It goes in `data/`:

- `data/dataset.csv`: raw ITRA dataset (input of `dataset-analysis.Rmd`)
- `data/nations.csv`: nationality code to continent lookup

`dataset-analysis.Rmd` cleans the raw data into `data/trail-clean.csv`, the input of the other notebooks.

## Rendering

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

The figures of the portfolio write-up come from the knitr cache of step 2, so nothing is refitted (about 10 seconds):

```sh
scripts/run.sh runs/full data fig "portfolio-figures.R out/figures"
```

Rendered HTML goes to `runs/full/out/`, and logs and memory timelines go to `runs/full/<label>.{log,mem}`. Each run uses a 28 GB memory cap, so running out of memory kills the container instead of freezing the machine.

Always render in a fresh run directory. The notebooks cache chunks with knitr, and a stale cache silently mixes in results from older code or other data.

To compare two renders, extract their text outputs and diff them:

```sh
python3 scripts/outputs.py time.html > a.txt
python3 scripts/outputs.py runs/full/out/time.html > b.txt
diff a.txt b.txt
```

For quick tests, `scripts/subset.py` writes a subset of whole races (e.g. `0.05` for 5%). `dataset-analysis.Rmd` fails on small subsets, because some chunks sample 10 rows from filters that match fewer.

## Resources

Full renders, measured on a machine with 6 cores and 31 GB RAM.

| Notebook | Time | Peak memory |
|---|---|---|
| `dataset-analysis.Rmd` | 14.5 min | 11.4 GB |
| `time.Rmd` | 31.5 min | 13.4 GB |
| `itra-points.Rmd` | 4 min | 7.5 GB |
| `dnf.Rmd` | 5.5 min | 9.4 GB |

Peak memory varies by a few GB between runs of the same notebook. The 28 GB cap leaves room for that, but little memory for other programs while a render runs.
