# Trail running analysis

How long does a trail race take, and what makes it take longer? This is a statistical analysis of about **5.7 million results from 39,000 trail and ultra-trail races** (2013–2022) on [ITRA](https://itra.run), the International Trail Running Association. It models the finishing time of runners and of race winners from the race (distance, elevation, terrain, weather) and from the runner (age, gender, continent).

It started as the project for the *Statistical Inference and Learning* course at Ca' Foscari University of Venice (2023–24). Later I revised it to improve a few parts of the analysis and to make it reproducible in Docker.

**Reports:** [finishing time](https://jackroi.github.io/trail-running-analysis/time.html) (main analysis) · [data cleaning](https://jackroi.github.io/trail-running-analysis/dataset-analysis.html) · [ITRA points](https://jackroi.github.io/trail-running-analysis/itra-points.html) · [DNFs](https://jackroi.github.io/trail-running-analysis/dnf.html)

## Main results

- **The distance does most of the work.** `log(distance)` alone explains 86% of the variance of `log(time)`. The other predictors bring the test error (MAPE) from 23.5% down to 17.6%. The lasso, the GAM and a mixed model are the best models, with very similar errors.
- **The race explains a large part of the error.** 42% of the variance the predictors don't explain is shared by the runners of the same race: conditions, course and data quality that the dataset doesn't describe. A mixed model with a random intercept per race accounts for it. Its standard errors are a median 3.4 times those of ordinary least squares, which overstates the precision of the estimates.
- **Runner characteristics.** Within the same race conditions, women's times are about 16% longer than men's at 20 km and 10% longer at 100 km. These are associations: they mostly reflect who enters which races.
- **Winners are easier to predict.** The test MAPE of the winning time goes from 19.2% (distance only) to 14.1%.

Two side analyses, done mostly to try other kinds of models:

- **ITRA points.** ITRA has scored races with its published *km-effort* rule since 2019, and that rule matches 89% of the test races. Races before 2019 were scored differently. A multinomial model reaches 86% accuracy, and an ordinal (proportional odds) model recovers thresholds close to the published ones.
- **DNFs (did not finish).** A logistic model ranks runners by dropout risk with a test AUC of 0.74, but it can't tell who will drop out. The DNF counts per race are strongly overdispersed, and count models cut the error from 10.9 to 8.5 DNFs per race.

## Methods

- **Cleaning and exploration** of every variable of the raw data: missing values, impossible values (e.g. negative elevation gain) and outliers.
- **Feature engineering:** log transforms, and an elevation gain variable made uncorrelated with distance (the residual of a regression on distance).
- **Models of the finishing time:** linear baseline, stepwise selection (AIC), ridge and lasso (`glmnet`), GAM with smoothing splines (`mgcv`), and a linear mixed model with a random race intercept (`lme4`).
- **Validation:** the train/test split and the cross-validation folds keep whole races together. A split by row would put runners of the same race on both sides and give optimistic errors.
- **Side analyses:** multinomial (`nnet`) and ordinal (`MASS::polr`) models of the ITRA points; logistic regression (ROC, AUC) and Poisson, quasi-Poisson and negative binomial models of the DNFs.

Stack: R 4.3.2, R Markdown, tidyverse, glmnet, mgcv, lme4, car, nnet, pROC; `renv` for package versions and Docker for the environment.

## Data

I scraped race results and race characteristics from itra.run and added the weather of each race day from a historical weather API. The dataset isn't distributed with this repository: it contains personal data of the runners.

Known limitations of the data:

- Weather was looked up by city name, and some cities were geocoded to the wrong place (e.g. Ultra Mallorca ended up in Mexico).
- Some races aren't classic trail races (backyard ultras, vertical kilometers, walking events). The mixed model flags them as outliers, but they are still in the fits.
- The data is observational, with no measure of runner ability, which is likely the largest source of the remaining error.

## Repository

| File | Content |
|---|---|
| `dataset-analysis.Rmd` | Exploration and cleaning of the raw data; writes `data/trail-clean.csv` |
| `time.Rmd` | Main analysis: models of the finishing time of the runners and of the winners |
| `itra-points.Rmd`, `dnf.Rmd` | Side analyses: ITRA points and DNFs |
| `common.R` | Code shared by the three analysis notebooks (read with `knitr::read_chunk()`) |
| `*.html` | Rendered notebooks |
| `Dockerfile`, `renv.lock` | Reproducible R environment |
| `scripts/` | Render, subset and comparison helpers |

## Reproducing

```sh
docker build -t trail-running-analysis .
scripts/mkrun.sh runs/full
scripts/run.sh runs/full data time "time.R out"
```

See [REPRODUCING.md](REPRODUCING.md) for the full steps, the memory and time requirements (the full `time.Rmd` render needs about 20 minutes and up to 21 GB of RAM).

## Possible next steps

- Drop the races that aren't classic trail races and refit.
- Cluster-robust (by race) standard errors for the linear models, and a mixed-effects logistic model for the DNFs.
- Add a measure of runner ability (e.g. the ITRA performance index), if it can be collected.

## License

[MIT](LICENSE)
