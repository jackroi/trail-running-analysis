# Known Issues

Remaining problems found while reviewing the updated analysis after the first round of 11 fixes (all resolved through commit `4843512`; see git history for the round-1 log). Line numbers refer to the repository as of commit `4843512`.

The order follows the same rule as before: check model diagnostics and code first, apply all prose fixes together before a single re-render of `time.Rmd`, and finish with repository documentation cleanup. Optional analytical follow-ups that would change every number are kept at the end.

## A. Diagnostics & code hygiene

### 1. Hidden fitting warnings, `itra_mod_all` separation, and minor code cruft

**Status: done.** Diagnostics showed that `itra_mod5` and `itra_mod_all` stopped at the default 100 `multinom` iterations without converging; all `multinom` fits now use `maxit = 1000` (this changes the `itra_mod5` and `itra_mod_all` results, noted in the text). The mixed models, GLMs, `glm.nb`, `polr` and the GAM converge. Warnings are now on globally, with the known harmless ones handled per chunk.

Changes results: no (unless diagnostics reveal a convergence problem that needs fixing).

- **Global `warning = FALSE` hides fitting/convergence warnings.** `time.Rmd:47` suppresses warnings across the entire notebook (and sets `error = TRUE`), so any `lmer`, `glm`, `glm.nb`, or `multinom` convergence warnings are invisible in `time.html`. Verify that `mixed_step`, `mixed_short`, `itra_mod*`, and the DNF models converge cleanly (e.g., inspect `model@optinfo$conv`, `model$converged`, or check a test run with `warning = TRUE` on modeling chunks).
- **Unmentioned quasi-complete separation in `itra_mod_all`.** In `time.Rmd:3382-3390`, the rendered output shows `terrain_typeroad` with a Wald statistic of `NaN` at level 5 and `2.58e+09` at level 6 (almost no road races have 5–6 ITRA points), and test accuracy drops from 85.7% (`itra_mod5`) to 82.5% with much worse BIC (4983 vs 4645). Note this instability/overfitting in the prose (or simplify the formula if you want a clean fit, noting that any formula change would alter `itra_mod_all` results).
- **Small code cruft in `time.Rmd`** (none of these change outputs):
  - Empty chunk `itra_points_model6_sig2` (`:3400-3401`).
  - Draft chunk name `itra_points_model2222222222222222` (`:3442`).
  - Empty `formula = ` argument in `ggResidualPlots()` (`:204`).
  - `predict_itra_points()` has `ifelse(itra_points < 0, 1, itra_points)` (`:3460`) instead of `0` (harmless because `probs >= 0` and R rounds `-0.5` to `0`, but reads like a bug).
  - `fit_elevation_mod()` computes an unused `elev_test` (`:1072-1075`).

## B. Factual & statistical inaccuracies in the prose

Fix items 2–5 together before a single re-render of `time.Rmd`.

### 2. Wrong explanation of `glmnet` coefficient scaling

**Status: done.**

Changes results: no (prose only).

- `time.Rmd:1681-1685` (Ridge) and `:1750-1755` (Lasso) state that the printed `coef()` values cannot be compared with `step_mod` because the predictors were scaled to standard deviation 1.
- In reality, `glmnet` standardizes predictors internally during optimization and **returns `coef()` back on the original scale** (e.g., `log(distance)` is 0.93 in lasso vs 0.86 in `step_mod`; `age` is 0.0036 vs 0.0038).
- What actually prevents a 1-to-1 comparison of categorical coefficients with `lm` is that `glmnetUtils` keeps **all factor levels** (one-hot encoding, e.g., both `genderM` and `genderF`, and all six continents) rather than dropping a reference level. Update both paragraphs accordingly.

### 3. Contradiction in Conclusion → Next steps

**Status: done.**

Changes results: no (prose only).

- `time.Rmd:4144-4145` suggests *"fit mixed models also for the winners and the DNFs."*
- A `(1 | race_id)` mixed-effects model isn't possible for the winner dataset because there is only one winner per race — as `time.Rmd:2864-2865` explicitly notes earlier. Restrict this to the runner-level DNF logistic model (or clarify that a mixed model for winners would require grouping recurring race *editions* across years, not `race_id`).

### 4. Inverted statistical terminology and minor methodological caveats

**Status: done.**

Changes results: no (prose only).

- **"Heteroscedasticity assumption"** (`time.Rmd:1373`, `:2781`): both baseline sections say *"the heteroscedasticity assumption seems not to be satisfied"*. The linear-model assumption is **homoscedasticity** (constant variance), not heteroscedasticity.
- **Stepwise CV evaluates the selected formula, not the selection procedure** (`time.Rmd:2274`, `:2971`): `compute_k_fold_cv_errors` refits the already-selected `formula(step_mod)` / `formula(step_mod_w)` in each fold rather than re-running `step()` per fold (unlike ridge and lasso, which re-select $\lambda$ inside each fold). Add a brief caveat that this makes the stepwise CV slightly optimistic compared with full nested selection.
- **Elevation gain domain** (`time.Rmd:1020-1027`): describes `elevation_gain` as *"always positive"*, whereas flat races have `0` gain (which is why the code uses `log1p()`). Change to *"non-negative"*.

## C. Remaining typos & prose polish

### 5. Remaining typos and phrasing slips in `time.Rmd`

**Status: done.**

Changes results: no (prose only; bundle with Group B before re-rendering).

- Remaining typos in untouched paragraphs:
  - `:40` *"unable do finish"* → *"unable to finish"*
  - `:422` *"doesn't contains"* → *"doesn't contain"*
  - `:450` *"Potentially id can help"* → *"Potentially it can help"*
  - `:993` *"where initially quite noisy"* → *"were initially quite noisy"*
  - `:1268` *"as expect"* → *"as expected"*
  - `:1765` *"are the for the most in accordance"* → *"are for the most part in accordance"*
  - `:1955` *"following plot, were"* → *"following plot, where"*
  - `:2580` *"of the space were"* → *"of the space where"*
- Optional light grammar pass on the remaining non-native phrasing (e.g., *"The penalty act"*, *"it induce"*, *"The vertical line indicate"*, *"One of the reason"*, *"Another important assumptions"*, *"less predictors"*, *"it's a good news"*, *"that makes think it suffer"*).

## D. Repository documentation & cleanup

### 6. Stale documentation and scratch files

**Status: done.**

Changes results: no (no R render required).

- **`README.md` (`:53-61`):** the *Reproduction check* section still describes the pre-fix 2026-12-09 check against the 2024 HTML (e.g., mentioning `elevation_gain_res` tying `log1p(elevation_gain)`), and the resource table reflects the pre-fix timing/memory. Update it to clearly distinguish the original reproduction check from the current post-fix state.
- **`TODO.md`:** old university-project scratchpad whose items are either already done or superseded by `ISSUES.md` and the Conclusion's Next steps. Delete it.

## E. Optional analytical & portfolio follow-ups (deferred)

Carried over from round 1; only tackle if desired, since the modeling items would change all numbers:

- **Drop non-classic races flagged by the mixed model** (backyard ultras, vertical kilometers, walking challenges, and suspicious entries such as the 160 km "hike") and refit.
- **Cluster-robust standard errors** (by `race_id`) for `lm` and runner-level DNF logistic models, and/or a mixed-effects logistic model (`glmer`) for runner-level DNFs.
- **Standalone portfolio write-up:** distill a short, self-contained portfolio article from the four strongest findings (distance baseline vs full models, the 42% race-level variance split and difficulty rankings, the ITRA 2019 rule shift + ordinal thresholds, and the DNF overdispersion/calibration findings), linking back to the 4,100-line / 10.8 MB notebook as the full technical appendix.

## Known limitations (not planned)

- **Some weather values come from the wrong place.** Weather was looked up by city name, and some cities were geocoded to the wrong place (e.g. Ultra Mallorca at 18.7, −91.7, in Mexico).
- **About 300 of 5.7M rows are dropped for nationality.** Their codes are missing from `nations.csv` or have no continent. The effect is negligible, and fixing it would shift the random samples and every number.
- **`dataset-analysis.Rmd` fails on small subsets**, because some chunks sample 10 rows from filters that match fewer. This only affects test runs.
