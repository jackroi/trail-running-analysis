# Known Issues

Problems found while reviewing and reproducing the analysis, in the suggested order of fixing. Line numbers refer to the notebooks as of commit `398c7fc`.

The order follows one rule: fix what changes the numbers first, and rewrite the prose last, so the text is only rewritten once. "Changes results" marks fixes that alter the rendered output; per the guidelines, those must be noted in the text.

## A. Code bugs

### 1. Bugs in `time.Rmd` evaluation code ✅ Done

Changes results: yes (only the affected tables).

**Fixed:** the GAM CV fits `time_formula_splines` (CV MAPE 17.6%, MSE 9.4, in line with train and test); the stepwise CV passes `fix_data_fun`, in the time and winner sections (the numbers don't change, because the selected models use `log1p(elevation_gain)`, not the residual); the DNF count predictions use `type = "response"`; the example data takes its factor levels from the training data, uses `log1p()`, and stops on NAs. Also found and fixed: the DNF test set wasn't reduced to one row per race (only the train set was), so the count test errors were weighted by runners. The text notes each change. The corrected DNF predictions show the negative binomial blowing up (train MSE ≈ 3×10¹⁶), which is the missing offset of issue 6.

- **GAM cross-validation fits the wrong model.** `:2004` fits `gam(time_formula_full, ...)`, which has no smooth terms, instead of `time_formula_splines`. This explains the absurd CV MSE (2.7×10⁸). The reported GAM CV errors don't describe the spline model.
- **DNF count predictions are on the log scale.** `:3334` and the following error tables and predicted-vs-true plots call `predict()` without `type = "response"`. The DNF errors and the "predictions larger than participants" counts are meaningless.
- **Stepwise CV is inconsistent with the other models.** `:1964-1971` doesn't pass `fix_data_fun`, so `elevation_gain_res` comes from an elevation model fitted on all the training data, including the validation fold. The other models refit it per fold.
- **The example data uses wrong factor levels.** `:2228` uses `"tracks"`, `"roads"`, `"paths"`, but the levels are `"track"`, `"road"`, `"path"`, so the example predictions silently use the wrong terrain. `:2221-2225` also uses `log()` where the model uses `log1p()` (a negligible difference).

### 2. Bugs in `dataset-analysis.Rmd` ✅ Done

Changes results: no effect on `time.Rmd` (checked).

**Fixed:** the no-op date fix is removed and the text says the date of `2022/78956` is left as is; `2021/71789` now gets `elevation_loss / 10` (3360); the typo is fixed; the two plots set their limits inside the scales; the save chunk runs, and `scripts/dataset-analysis.R` no longer writes the CSVs itself. The new `data/trail-clean.csv` differs from the old one only in the elevation loss of `2021/71789` (72 rows), a relay that `time.Rmd` drops.

- **The date fix does nothing, and the text is wrong.** `:280-294` says it fixes a race dated after 2022, but that race (`2022/78956`) is already dated 2023-09-23. The code replaces races dated 2013-01-01, and there are none. The data is unchanged, but the text and code should be removed or corrected. The race is also outside the stated 2013–2022 range (it's dropped later as "last-man-standing").
- **The elevation loss fix uses the wrong variable.** `:959-967` sets the loss of `2021/71789` to `elevation_gain / 10` (350) instead of `elevation_loss / 10` (3360). `time.Rmd` drops this race as a relay, so only the cleaning notebook is affected.
- **Typo.** `:1575` reads `summary(races$elevation_max1)`, which prints `NULL`.
- **Some plots don't zoom.** In `:844-846` and `:1232-1235`, `scale_*_continuous()` comes after `xlim()`/`ylim()` and replaces those scales, so the zoom is lost (ggplot warns about this). Use `coord_cartesian()` or pass `limits =` to the scale.
- **The save chunk never runs.** `:2579` has `eval = FALSE`, so rendering never writes `data/trail-clean.csv`. `scripts/dataset-analysis.R` works around this; either enable the chunk or keep the script.

## B. Methodology

### 3. `elevation_gain_res` is exactly collinear with the log terms ✅ Done

Changes results: yes.

**Fixed:** the six formulas with both terms (time, winner, and the four DNF models) keep only `elevation_gain_res`; the GAM keeps `s(elevation_gain_res)` and drops `s(elevation_gain)`; the two ITRA models built on `log(distance) * log1p(elevation_gain)` drop the residual instead (issue 7 revisits them). No model has singular coefficients any more, and stepwise adds the residual second, after `log(distance)`. Test MAPE: stepwise and lasso 17.75% (unchanged), ridge 18.2% → 18.5%, GAM 17.55% → 17.65%. The text notes the change, and the predictor lists in the stepwise, ridge, and lasso paragraphs are updated.

Also: the change shifted the shared random stream, and with it the samples of the winner, ITRA, and DNF sections. Those sections now set their own seed before their split, so code changes above them no longer reshuffle their samples; this changed their samples once. The main section's split depends only on the fixed EDA chunks before it, so it keeps its seed and its numbers.

`elevation_gain_res = log1p(elevation_gain) − a − b·log(distance)`, and both of those terms are already in the formulas. As a result:
- stepwise picks one of two exactly tied terms, and the choice flipped between the 2024 and 2026 renders (same fit, different coefficients)
- the coefficient is `NA` in the DNF models
- ridge and lasso split the weight between the terms arbitrarily

Use either the residual or `log1p(elevation_gain)` in each model, not both. The residual is the more interpretable choice ("more climbing than usual for this distance").

### 4. Cross-validation leaks between races ✅ Done

Changes results: yes (CV errors will likely go up).

**Fixed:** a new `race_folds()` assigns whole races to folds. `compute_k_fold_cv_errors` uses it, and so does every `cv.glmnet` call (`foldid`), so the choice of λ no longer leaks either. CV MAPE: ridge 18.4% → 18.85%, lasso 17.8% → 18.0%, GAM 17.7% → 17.8%. The stepwise CV MSE jumps to 1754 (MAPE 17.9%): a few predictions are extremely wrong, likely because `I(distance^3)` and `I(elevation_gain^2)` extrapolate when a fold leaves out races outside the training range. Ridge and lasso choose a larger λ, so their test errors change slightly (lasso test MAPE 17.75% → 17.83%). The text notes the change and explains the stepwise result.

`compute_k_fold_cv_errors` (`:301`) builds folds from rows, so runners from the same race land in both the training and validation folds. Their errors are strongly correlated (shown at `:1736` onward), so the CV errors are optimistic. Build the folds by `race_id`, as the train/test split already does.

### 5. Race-level clustering is not modelled ✅ Done

Changes results: yes (adds a model; changes standard errors and inference).

**Fixed:** a new "Mixed-effects model" section fits `mixed_step` (the stepwise predictors + `(1 | race_id)`) and `mixed_short` (a short readable formula + `(1 | race_id)`). Results:
- Variance split: the race accounts for 42% (stepwise predictors) and 46% (short formula) of the unexplained variance.
- Standard errors: median 3.4× those of `lm`; about 3–4× for race-level predictors, about 0.8× for age and gender (compared within races), in between for continent.
- The short model reports Wald 95% CIs as multiplicative effects on time; the race effects are listed. Their extremes are mostly unusual formats the cleaning missed (backyard ultras, vertical kilometers, a downhill race, walking challenges, a 160 km "hike") and elite championships.
- Both models join the error tables (fixed effects only, `re.form = NA`). `mixed_step` is close to the lasso (test MSE 7.83 vs 7.65) and robust in CV (MSE 9.0, where `lm` with the same predictors gets 1754).

Also: the stepwise text says its p-values and CIs are invalid (clustering, selection on the same data, heavy tails) and leaves inference to the mixed model; the "race indicator isn't possible" paragraph points to the new section; the comparison section mentions the retransformation bias of `exp(predict())`. Cluster-robust SEs for the `lm` fit are left as future work.

Follow-up (not done): the race effects surface races that probably should be dropped, like backyard ultras, vertical kilometers and walking events. Filtering them would change every number, so it's not part of this fix.

The residuals are clearly correlated within each race (`:1736-1886`), but the text says a race indicator isn't possible (`:1768`). A mixed-effects model with a random intercept per race (`lme4::lmer(... + (1 | race_id))`, already in `renv.lock`) handles exactly this. It gives:
- honest standard errors
- a variance split: how much variation comes from the race vs the runner
- a cleaner story for the portfolio

Related problems to address at the same point:
- **The p-values and confidence intervals are invalid.** They ignore the clustering (the effective sample size is closer to the number of races than to 443k rows), they come after stepwise selection, and the residuals are heavy-tailed. The text half-acknowledges this; it should say so clearly, or report cluster-robust or mixed-model inference instead.
- **`exp(predict(...))` predicts the median, not the mean** (retransformation bias). This affects the MSE comparisons; MAPE is less affected. At least mention it.

### 6. DNF analysis methodology ✅ Done

Changes results: yes.

**Fixed:**
- Logistic model: evaluated on the 2022 test set too. The text explains why the 95% accuracy at 0.5 is meaningless (220 predicted DNFs out of 65k), and reports AUC (0.75 train, 0.74 test), the Youden threshold chosen on train (0.052) and applied to test (sensitivity 61%, specificity 74%), and a calibration table and plot by decile (slight under-prediction).
- Count models: shared formula with `offset(log(true_participants))` and `log(true_participants)` as a predictor. Quasipoisson dispersion 33.5, negative binomial θ = 0.11 (the text no longer says "geometric"). New quasibinomial model of the DNF proportion. A baseline (average DNF share × participants) to compare with.
- Test MAE per race: Poisson and quasibinomial 8.5, negative binomial 9.5, baseline 10.9. The negative binomial weights races evenly, so it fits large races worse, and its coefficients differ (`log(distance)` 0.50 vs 1.27); the text explains this. Doubling the participants multiplies the DNF rate by about 1.1 (quasipoisson).
- Also found and fixed: the race-level data was built from a 50% sample of runners, which keeps almost all large races and drops some small ones (15,670 → 15,755 train races; a small effect at full scale). It's now built before sampling.
- Only the negative binomial residual plots are kept (the Poisson ones repeated the same pattern).

- **The Poisson and negative binomial models have no exposure offset.** `true_participants` enters as a linear predictor. A count of DNFs should use `offset(log(true_participants))`, or model the proportion with a binomial GLM (DNFs out of participants).
- **The logistic model looks accurate only because DNFs are rare.** At a 0.5 threshold its 95% accuracy equals the share of finishers, and it predicts only 194 DNFs out of about 65k. Report AUC and calibration, and use the ROC threshold consistently in the text.

### 7. ITRA points: the definition changed over time ✅ Done

Changes results: yes.

**Fixed** (kept light: the section is a side analysis):
- A year-by-year table and plot of how often the published km-effort rule matches the points: 46–60% in 2014–2018, 88–91% from 2019. The models now use only the races from 2019 on.
- The published rule is the baseline. Test accuracy: rule 89%, `multinom_mod5` 86%, `polr1`/`polr2` 84%, `multinom_all` 83%, binomial proxy 64–66%. No model beats the rule.
- Two ordinal models (`MASS::polr`) are added next to the multinomial models and the binomial proxy, which stays as an instructive attempt. `polr2` on km-effort alone recovers thresholds of 27, 47, 76, 118, 157, 221 (published: 25, 45, 75, 115, 155, 210).
- `polr` needs explicit starting values, because the rule separates some levels almost perfectly and the default start diverges.

Note: `time.Rmd` sets `error = TRUE`, so a failing chunk prints its error in the HTML and the render goes on. No committed render has errors (checked with `grep "^## Error"` on the extracted outputs), but it's worth checking after every render.

- **The scoring changed around 2019.** ITRA publishes that points come from km-effort (distance + elevation gain / 100) with fixed thresholds (0–24, 25–44, 45–74, 75–114, 115–154, 155–209, 210+). On the cleaned data, these thresholds match **81–90%** of races from 2019–2022 but only **35–55%** from 2013–2018. Points were assigned differently before 2019, so a single model across all years mixes two scoring systems. Split by period, or add the year, and use the public formula as the baseline to beat (70% overall vs the multinomial model's 76%).
- **The models ignore that points are ordered.** Use ordinal regression (`MASS::polr`) instead of the multinomial model plus the binomial-proxy workaround (`:2976` onward), which the text already finds doesn't work well.

## C. Prose (after re-rendering)

### 8. The text doesn't match the output ✅ Done

The rendered output changed after parts of the text were written, and the 2026 render changed some numbers again (winner errors, stepwise labels). Go through every interpretive paragraph and every inline number. Known mismatches:
- **Stepwise interpretation** (`:1494-1515`): it describes terrain and gender interactions that aren't in the selected model, and says Asian runners are fastest, but the Asia coefficient is +0.32 (slower).
- **VIF** (`:1442`): "seems not to be a problem", but the GVIF is about 4×10⁷ for `runner_continent` and about 135 for `distance`.
- **Lasso λ** (`:1637-1641`): printed as "0" after rounding, and the text calls it "definitely bigger" than ridge's 0.07. Use more digits.
- **Negative binomial** (`:3318`): "theta is 1, so it's equivalent to a geometric distribution", but θ ≈ 0.10, which means strong overdispersion, not a geometric distribution.
- **Winner errors** (`:2613-2622`): the "Possible problem" paragraph explains disappointing test errors that the fresh render no longer shows (MAPE: baseline 18.4%, stepwise 12.9%, lasso 13.3%).
- **GAM considerations** (`:1712-1723`): check against the new smooth plots.
- **Headline**: state the honest gain. `log(distance)` alone explains 86% of the variance (test MAPE 23.5%); the best model reaches about 17.8%.

**Fixed:** checked every interpretive paragraph against the fresh render, and replaced hard-coded numbers with inline R wherever the text quotes a result.
- Stepwise: the interpretation is now built from a table of effects (`step_effects`, in % at 20, 50 and 100 km) for gender, continent and terrain, plus inline values for age and temperature. Asian runners are slower, not faster. The weather predictors enter late, with small BIC gains.
- VIF (main and winner): explains that the huge GVIFs come from the polynomial and interaction terms (structural multicollinearity), so they don't affect the predictions, but the single coefficients can't be read in isolation.
- Lasso and ridge λ: printed with `signif()`. The text no longer compares the two λ (the L1 and L2 penalties have different scales), and says how many coefficients the lasso sets to zero.
- Negative binomial: the θ text was already fixed in issue 6.
- Winner: the "Possible problem" paragraph is replaced by an inline comparison of the test MAPEs. The coefficients, VIF, CI and lasso sparsity texts use the new output.
- GAM considerations rewritten against the new smooth plots, with a caveat on the p-values.
- Model comparison: ridge errors are "slightly higher", not "similar". The stepwise model has a comparable MAPE but some very large errors (huge CV MSE). The bad cluster of points is where the models perform *badly*.
- Headline: the MAPE paragraph states that `log(distance)` alone explains 86% of the variance, and the best models reduce the typical error from about 23% to 18%.
- ITRA: the 81% explained by the points is compared with log(distance) on the same data (86%).

### 9. Causal-sounding claims ✅ Done

"Runners from Africa/Asia are faster" and "females are faster at very long distances" (`:1240-1244`, `:1496-1501`) mostly reflect who enters which races (selection), not runner ability. Phrase them as associations and name the selection effect.

**Fixed:** the gender and continent statements (EDA and stepwise) are phrased as associations, and both sections say they mostly reflect who enters which races: the runners of a continent mostly run the races of their own region, and the women who enter the longest races are likely a more selected group than the men. The stepwise section adds that the mixed-effects model, which compares runners within the same race, finds smaller continent differences (e.g. Asia 0.41 vs 0.66 on the log scale).

## D. Presentation

### 10. No conclusion ✅ Done

`time.Rmd` ends after the DNF residual plots. Add a short summary: what was modelled, the main results, the limitations, and the next steps.

**Fixed:** `time.Rmd` ends with a "Conclusion" section: what was modelled, the main results (with inline values: the share explained by the distance, the MAPE gain, the race share of the variance, the gender and continent associations, the winner, ITRA and DNF results), the limitations (observational data, no measure of runner ability, approximate inference, data quality, sampling) and the next steps (drop non-classic races, cluster-robust SEs and more mixed models, a runner-level measure). Two hidden chunks keep the error tables of the time and winner sections (`time_test_errors`, `winner_test_errors`), since `t` is reused.

### 11. Repository and readability ✅ Done

- **The data links are dead.** The Google Drive links at `time.Rmd:15-16` return 404. Remove them, or point to wherever the data will be available.
- **Old drafts.** `time-simple.Rmd` and `time-winner.Rmd` are drafts: delete them, or move them to an archive folder.
- **The HTML is 27 MB.** `time.html` embeds hundreds of full-size plots, some with millions of points (e.g. the ITRA residual plots on 2.9M rows). Sample the points in plots and reduce the figure count.
- **Typos.** For example "heteroschedasticity", "hypotesis", "intrepretation", "caputres", "partecipated", "individued".

**Fixed:**
- Data links: replaced with a short data-source note (ITRA results with the race-day weather, not distributed with the repository, see the README).
- Old drafts: `time-simple.Rmd` and `time-winner.Rmd` deleted (they stay in the git history); `AGENTS.md` updated.
- HTML size: `time.html` goes from 25.5 MB to 10.8 MB. The plots draw at most 10,000–20,000 points: `ggResidualPlots` keeps the first rows after its existing `sample_frac()`, `gg_qqplot` and the predicted-vs-true plots keep evenly spaced rows (`thin_idx()`), and the EDA scatterplots keep the first 10,000 rows of their samples. None of this uses the random number generator, so every number is unchanged (the text outputs are identical to the previous render). Thinning alone saved little, since the size comes mostly from the resolution: the images are now 1× (`fig.retina = 1`, 960 px wide, about the width of the page) instead of 2×. The figure count is unchanged.
- Typos: the listed ones and others found by scanning the vocabulary of the prose (heteroscedasticity, hypothesis, perform, powerful, prediction, inherent, relay, interested, "residuals seem", "its distribution", ...). Only the prose was changed, not the code.

## Known limitations (not planned)

- **Some weather values come from the wrong place.** Weather was looked up by city name, and some cities were geocoded to the wrong place (e.g. Ultra Mallorca at 18.7, −91.7, in Mexico). Mention it as a limitation.
- **About 300 of 5.7M rows are dropped for nationality.** Their codes are missing from `nations.csv` or have no continent. The effect is negligible, and fixing it would shift the random samples and every number.
- **`dataset-analysis.Rmd` fails on small subsets**, because some chunks sample 10 rows from filters that match fewer. This only affects test runs.
