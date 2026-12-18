---
name: causal-identification
description: Identification toolkit for applied causal econometrics with full STATA and R templates. Covers IV/2SLS with weak-instrument diagnostics (Stock-Yogo, Kleibergen-Paap, Montiel Olea-Pflueger effective F, Anderson-Rubin, tF, JIVE/UJIVE), heterogeneity-robust staggered DiD (Callaway-Sant'Anna csdid, Sun-Abraham eventstudyinteract, de Chaisemartin-D'Haultfoeuille did_multiplegt_dyn, Borusyak-Jaravel-Spiess imputation, Gardner did2s, Rambachan-Roth HonestDiD), sharp/fuzzy/geographic RD (CCT rdrobust bandwidths, rddensity manipulation tests, covariate balance, local randomization), and Double/Debiased ML and causal forests for high-dimensional controls and heterogeneous effects. Use when choosing or defending an identification strategy, estimating treatment effects with IV, DiD, event studies, RD, DML, or grf, diagnosing weak instruments or pre-trends, or answering referee requests about robustness of causal estimates.
---

# Causal Identification Toolkit

Decision rules, diagnostics, and code templates for the four main identification families. Each reference file gives the required diagnostic battery and reporting standard. Each script pair (`.do` / `.R`) implements it end to end.

## Overview: choosing the design

| Source of variation | Design | Estimand | Reference | Templates |
|---|---|---|---|---|
| Excluded shifter of treatment | IV / 2SLS | LATE for compliers | `references/iv-2sls.md` | `scripts/iv_weak_instruments.do`, `.R` |
| Treatment adopted at different dates (absorbing or not) | Staggered DiD / event study | ATT(g,t), dynamic ATT | `references/staggered-did.md` | `scripts/did_staggered.do`, `.R` |
| Assignment by a cutoff in a score, or a border | Sharp / fuzzy / geographic RD | Local ATE at cutoff | `references/regression-discontinuity.md` | `scripts/rd_toolkit.do`, `.R` |
| Selection on observables with many controls; effect heterogeneity | DML (PLR/IRM), causal forest | ATE / ATT / CATE | `references/dml-causal-forests.md` | `scripts/dml_causal_forest.do`, `.R` |

Combine them where a design calls for it: fuzzy RD is IV at the cutoff, DiD-IV covers staggered adoption with imperfect take-up, and DML-DiD (Chang 2020; `DoubleML` DID classes) handles high-dimensional conditional parallel trends.

## Workflow

1. **State the estimand and identifying assumption in one sentence** before writing any code. For example: "ATT of grant receipt for firms treated in 2016–2019, under parallel trends conditional on pre-period size and sector."
2. **Assess assumption plausibility with design-specific diagnostics** (listed in each reference file). Run them before looking at the main estimate.
3. **Estimate with the heterogeneity-robust estimator first**. Report naive TWFE/OLS only as a benchmark, with an explanation of why it differs.
4. **Run the robustness battery**: alternative estimators within the family, alternative control groups and bandwidths, inference robust to few clusters (wild bootstrap) or weak instruments (AR/tF), and sensitivity analysis (HonestDiD, Oster δ, or Cinelli-Hazlett).
5. **Report** using the checklist at the end of each reference file (first-stage F, effective N, bandwidths, cohort counts, cluster count).

## Universal rules

- Cluster at the level of treatment assignment. With fewer than about 40 clusters, use `boottest` (Stata) or `fwildclusterboot` (R) with Webb weights.
- Never condition on post-treatment variables, including covariates measured after treatment in DiD/RD.
- Pre-register the main specification in the do-file header, and label everything else as robustness.
- Treat pre-trend tests as low-power. Use HonestDiD bounds instead of "insignificant pre-trends" (Roth 2022).
- For multiple outcomes, report sharpened q-values (Anderson 2008) or Romano-Wolf (`rwolf`).

## Reference Files

- `references/iv-2sls.md`: instrument validity, weak-IV diagnostics and thresholds, robust inference, JIVE, shift-share and judge designs.
- `references/staggered-did.md`: TWFE bias, estimator comparison table, control-group choice, anticipation, HonestDiD, non-absorbing and continuous treatments.
- `references/regression-discontinuity.md`: sharp/fuzzy RD, CCT bandwidths, density and balance tests, local randomization, geographic RD, multi-cutoff and kink designs.
- `references/dml-causal-forests.md`: DML setup (PLR, IRM, PLIV), learner choice, cross-fitting, causal forests, CATE validation (BLP, RATE, calibration).

## Dependencies

STATA 17+:

```stata
foreach p in ivreg2 ranktest ivreghdfe reghdfe ftools weakivtest weakiv avar csdid drdid ///
             eventstudyinteract twowayfeweights event_plot did_multiplegt_dyn did_imputation did2s rdrobust rddensity ///
             lpdensity rdlocrand rdmulti rdpower boottest coefplot estout jive ddml pystacked pdslasso lassopack plausexog {
    ssc install `p', replace
}
net install honestdid, from("https://raw.githubusercontent.com/mcaceresb/stata-honestdid/main") replace
```

`pystacked` requires Stata 16+ with Python and scikit-learn. Stata 18 users can use native `xporegress`/`dsregress` instead.
R: `fixest`, `ivmodel`, `ivreg`, `SteinIV`, `did`, `didimputation`, `did2s`, `DIDmultiplegtDYN`, `HonestDiD`, `rdrobust`, `rddensity`, `rdlocrand`, `DoubleML`, `mlr3`, `mlr3learners`, `ranger`, `grf`, `modelsummary`, `fwildclusterboot`.
