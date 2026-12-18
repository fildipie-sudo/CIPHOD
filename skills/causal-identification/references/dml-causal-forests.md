# Double/Debiased ML and Causal Forests

## Contents
- When to use ML for causal inference
- DML models and orthogonal scores
- Learners, cross-fitting, and tuning
- Causal forests and CATE
- Validating heterogeneity
- Reporting checklist

## When to use ML for causal inference

ML does not create identification. DML and causal forests still assume unconfoundedness given X (or a valid instrument or DiD structure). ML helps when:
- X is high-dimensional (many controls, interactions, text/sector codes), so regularized OLS would bias the estimate (Belloni, Chernozhukov & Hansen 2014 post-double-selection);
- functional forms are unknown;
- the object of interest is heterogeneity: CATE, targeting, policy learning.

## DML models and orthogonal scores

Chernozhukov et al. (2018, *Econometrics Journal*).

| Model | Structural equation | Estimand | Stata `ddml` | R `DoubleML` |
|---|---|---|---|---|
| Partially linear (PLR) | Y = θD + g(X) + ε | constant θ | `ddml init partial` | `DoubleMLPLR` |
| Interactive (IRM) | Y = g(D,X) + ε, binary D | ATE / ATTE | `ddml init interactive` | `DoubleMLIRM` (`score = "ATE"`/`"ATTE"`) |
| Partially linear IV (PLIV) | Y = θD + g(X) + ε, Z instrument | θ (LATE-type) | `ddml init iv` | `DoubleMLPLIV` |
| Interactive IV (IIVM) | binary D, binary Z | LATE | `ddml init interactiveiv` | `DoubleMLIIVM` |
| DiD | ATT with high-dim X | ATT | — (use `drdid` with ML nuisances) | `DoubleMLDID`, `DoubleMLDIDCS` |

Orthogonal (Neyman) scores plus cross-fitting make θ̂ root-n consistent even when nuisance functions converge slowly.

## Learners, cross-fitting, and tuning

- Use **stacking** across learners: OLS, lasso, random forest, and gradient boosting (`pystacked` in Stata; `mlr3pipelines` in R). Report stacking weights.
- **K = 5 folds**, with **repeated cross-fitting** (`reps(5–10)` / `n_rep`). Report the median θ across repetitions and the dispersion-adjusted SE.
- In IRM, **trim propensity scores** (e.g. [0.01, 0.99]) and report overlap histograms.
- Use cluster-robust DML for panel or grouped data (`DoubleMLClusterData`; `ddml ..., cluster()` via fold variable by cluster). Assign folds by cluster.
- Check nuisance fit: out-of-sample MSE / R² of E[Y|X] and E[D|X]. If E[D|X] has an R² near 1, overlap is poor.

## Causal forests and CATE

Generalized random forests (Athey, Tibshirani & Wager 2019). R `grf`:
- `causal_forest(X, Y, W, Y.hat, W.hat, clusters, num.trees = 4000)`. Supply cross-fitted `Y.hat` and `W.hat` from a regression forest or stacking ("orthogonalization").
- ATE/ATT: `average_treatment_effect(cf, target.sample = "all" | "treated" | "overlap")`.
- Linear summary of heterogeneity: `best_linear_projection(cf, X[, vars])`.
- Variable importance is descriptive only.
- `instrumental_forest` handles IV heterogeneity. `causal_survival_forest` handles duration outcomes.
- Stata: no native GRF. Call R through `rcall`, or use `ddml` with interactive models and subgroup interactions. Stata 18 `cate` (new in 2023) estimates CATE via an AIPW/GRF-like approach with `estat projection`.

## Validating heterogeneity

- **Calibration test**: `test_calibration(cf)`. A significant "differential forest prediction" coefficient indicates real heterogeneity.
- **RATE / TOC** (Yadlowsky et al. 2024): `rank_average_treatment_effect(cf_eval, priorities)`. Train on one half and evaluate on the other.
- **GATES / CLAN** (Chernozhukov, Demirer, Duflo & Fernández-Val 2018): sort by predicted CATE quintile and compare group ATEs and covariate means. R `GenericML`.
- Policy learning: `policytree` gives a shallow optimal treatment rule.

## Reporting checklist

1. Identification assumption and covariate set rationale. No post-treatment variables.
2. Learners, stacking weights, folds, repetitions, trimming rule.
3. θ̂ with SE, plus OLS / PDS-lasso comparison.
4. Overlap diagnostics.
5. For CATE: calibration test, RATE, BLP on pre-specified moderators, GATES table.
