# Staggered Difference-in-Differences and Event Studies

## Contents
- Why TWFE fails with staggered adoption
- Estimator comparison
- Control group, anticipation, covariates
- Pre-trends and HonestDiD sensitivity
- Non-absorbing, continuous, and multi-valued treatments
- Reporting checklist

## Why TWFE fails with staggered adoption

TWFE with a single post dummy is a weighted average of 2x2 DiDs. Some of these use already-treated units as controls ("forbidden comparisons"), and the weights can be negative (Goodman-Bacon 2021; de Chaisemartin & D'Haultfœuille 2020). Dynamic TWFE event studies are also contaminated across leads and lags (Sun & Abraham 2021). Diagnose with `bacondecomp` (balanced panel, binary D) or `twowayfeweights` (share of negative weights).

## Estimator comparison

| Estimator | Stata | R | Comparison group | Strengths | Caveats |
|---|---|---|---|---|---|
| Callaway & Sant'Anna (2021) | `csdid` | `did::att_gt` | never-treated or not-yet-treated | ATT(g,t) building blocks; DR/IPW with covariates; flexible aggregation (`simple`, `group`, `calendar`, `event`) | Covariates must be time-invariant or pre-period; base period choice (`varying` vs `universal`/`long2`) affects pre-period coefficients |
| Sun & Abraham (2021) | `eventstudyinteract` | `fixest::sunab` | never-treated or last-treated cohort | Fixes event-study contamination; regression-based | Needs a clean control cohort; no covariate-specific trends by default |
| Borusyak, Jaravel & Spiess (2024) | `did_imputation` | `didimputation` | all not-yet-treated observations | Efficient under homoskedasticity; imputes Y(0) from untreated observations | Pre-trend test is separate (`pretrends()`); relies on parallel trends across all periods |
| Gardner (2021) two-stage | `did2s` | `did2s` | untreated observations | Same point estimates as imputation; fast; GMM SEs | Same assumptions as imputation |
| de Chaisemartin & D'Haultfœuille (2024) | `did_multiplegt_dyn` | `DIDmultiplegtDYN` | units whose treatment has not changed yet | Handles non-absorbing, continuous, and multi-valued treatment; switchers in and out | Estimand is effect of the first switch, ℓ periods after |
| Synthetic DiD (Arkhangelsky et al. 2021) | `sdid` | `synthdid` | reweighted controls | Good with few treated units | Block (simultaneous) adoption, or staggered via cohort-by-cohort estimation |

Default: CS (not-yet-treated, DR) as the main estimate, with SA and BJS as robustness checks. Report all three in one event-study figure.

## Control group, anticipation, covariates

- **Never-treated** controls give a cleaner comparison but may differ systematically from treated units. **Not-yet-treated** controls give more power, but make the no-anticipation assumption more important.
- **Anticipation**: if units react δ periods before treatment, set `anticipation = δ` (R `did`) or shift the cohort date back. Choose the event-study reference period before anticipation starts.
- **Covariates**: use pre-treatment values only. In CS the DR estimator is robust to misspecifying either the outcome or the propensity model. Time-varying covariates affected by treatment violate the design (Caetano et al. 2022).
- **Unbalanced panels**: CS uses `allow_unbalanced_panel = TRUE` (R) or repeated cross-section mode. BJS handles imbalance natively.

## Pre-trends and HonestDiD sensitivity

- Pre-trend tests have low power, and conditioning on passing them distorts inference (Roth 2022). Report pre-period coefficients, but rely on **Rambachan & Roth (2023)** sensitivity:
  - **Relative magnitudes (Δ^RM, M̄)**: the post-period violation is no larger than M̄ times the maximum pre-period violation. Report the "breakdown M̄" at which the CI first includes 0.
  - **Smoothness (Δ^SD, M)**: limits the change in slope of the trend.
- Stata: `honestdid, pre(..) post(..) mvec(..)` after `csdid` (use `long2` so pre-period coefficients are long differences) or after a regression event study. R: `HonestDiD::createSensitivityResults_relativeMagnitudes(betahat, sigma, numPrePeriods, numPostPeriods, Mbarvec)`.
- Power of the pre-test: `pretrends` (Roth 2022) computes the minimal detectable violation.

## Non-absorbing, continuous, and multi-valued treatments

- **Switching on/off**: use `did_multiplegt_dyn`, or define the event as first treatment and treat later changes as outcomes. Stacked DiD (Cengiz et al. 2019; Wing, Freedman & Hollingsworth 2024 weights) is a transparent alternative.
- **Continuous dose**: Callaway, Goodman-Bacon & Sant'Anna (2024). ATT(d|d) needs "strong parallel trends" to compare across doses. R `contdid`. Otherwise use binned doses with CS.
- **Fuzzy DiD / DiD-IV**: de Chaisemartin & D'Haultfœuille (2018), `fuzzydid`. Miyaji (2024) covers staggered DiD-IV.

## Reporting checklist

1. Number of units per cohort, never-treated count, and calendar window.
2. Event-study figure from CS, SA, and BJS, with a common reference period and 95% (uniform where available) bands.
3. Aggregated ATT (simple and by group), plus TWFE for contrast and the share of negative weights.
4. HonestDiD breakdown M̄ (RM) or M (SD).
5. Robustness to control group (never vs not-yet), anticipation window, and covariates.
6. Inference: clustering level and number of clusters, plus wild bootstrap if there are few clusters.
