# Panel VAR, Markov-Switching, and Forecast Evaluation

## Contents
- Panel VAR (Abrigo-Love GMM)
- Markov-switching models
- Forecast evaluation tests
- Forecasting practice

## Panel VAR (Abrigo-Love GMM)

Abrigo & Love (2016, *Stata Journal*): homogeneous-slope PVAR with unit fixed effects, estimated by GMM.
- Fixed effects with lagged dependent variables create Nickell bias, so remove FE with **forward orthogonal deviations** (Helmert, the `fod` default) and instrument with lagged levels (`instlags(1/4)`). `gmmstyle` uses zero-filled GMM-style instruments, which saves observations.
- Workflow:
  1. `pvarsoc y1 y2 y3, maxlag(4) pvaropts(instlags(1/4))`: choose the lag by MBIC/MAIC/MQIC (Andrews-Lu) and check Hansen J.
  2. `pvar y1 y2 y3, lags(2) instlags(1/4) fod gmmstyle`.
  3. `pvarstable, graph`: all eigenvalues inside the unit circle.
  4. `pvargranger`: panel Granger causality Wald tests.
  5. `pvarirf, oirf mc(500) step(10) byoption(yrescale)`: Cholesky IRFs with Monte Carlo bands. Order slow to fast.
  6. `pvarfevd, mc(500) step(10)`.
- Remove common time effects by cross-sectional demeaning (subtract year means) before estimation, or include exogenous common factors (`exog()`).
- Heterogeneous dynamics or large T: use mean-group PVAR or CCE-type estimators instead. R `panelvar::pvargmm(dependent_vars, lags, transformation = "fod", data, panel_identifier, steps = c("twostep"), system_instruments = FALSE, max_instr_dependent_vars = 4)`.

## Markov-switching models

Hamilton (1989): parameters depend on an unobserved discrete state s_t ∈ {1..K} following a first-order Markov chain with transition matrix P.
- Stata `mswitch`:
  - Dynamic regression (fast adjustment, good for quarterly data): `mswitch dr y, states(2) switchvar(x) varswitch`
  - Markov-switching AR (Hamilton): `mswitch ar y, ar(1/4) states(2) arswitch`
  - Post-estimation: `estat transition` (P matrix), `estat duration` (expected regime durations), `predict pr*, pr` (filtered probabilities), `predict pr*, pr smethod(smooth)` (smoothed).
- R: `MSwM::msmFit(lm(y ~ x), k = 2, sw = c(TRUE, TRUE, TRUE), p = 1)`; `plotProb()`.
- Practice: use multiple starting values (`mswitch ..., emiterate(50)` / several seeds) because the likelihood is multimodal. Label regimes by economic interpretation (e.g. recession = low mean, high variance). Compare with smooth transition (STAR) and threshold models (`threshold` in Stata 15+).
- Testing the number of regimes is non-standard (nuisance parameters unidentified under H0), so the LR test does not have a χ² distribution. Use Hansen (1992), Garcia (1998) critical values, or information criteria as an informal guide.

## Forecast evaluation tests

| Test | Setting | H0 | Implementation |
|---|---|---|---|
| Diebold-Mariano (1995) + Harvey-Leybourne-Newbold (1997) correction | Non-nested models; fixed or rolling scheme | Equal expected loss | Stata `dmariano y f1 f2, crit(MSE) maxlag(h-1) kernel(bartlett)`; R `forecast::dm.test(e1, e2, h, power = 2, alternative = "two.sided")` |
| Clark-West (2007) | Nested models (e.g. random walk vs model) | Equal MSPE (adjusted for noise from estimating extra parameters) | Manual: f_t = e1² − (e2² − (ŷ1 − ŷ2)²); t-test with HAC, one-sided |
| Giacomini-White (2006) | Conditional predictive ability; rolling window; nested or not | Equal conditional loss | R `GWtest` code (or `murphydiagram`); manual regression of the loss differential on instruments |
| Model Confidence Set (Hansen-Lunde-Nason 2011) | Many models | Set of best models | R `MCS::MCSprocedure` |
| Mincer-Zarnowitz | Forecast efficiency | a = 0, b = 1 in y = a + b ŷ | OLS with HAC |

Notes:
- DM tests forecasts, not models. With nested models under a recursive scheme, DM is undersized, so use Clark-West.
- Multi-step horizons: the loss differential is MA(h−1), so use HAC with h−1 lags and the HLN small-sample correction.
- Density forecasts: CRPS or log score, with the Amisano-Giacomini (2007) test.

## Forecasting practice

- Rolling-origin (pseudo) out-of-sample evaluation, with real-time vintages where revisions matter (ALFRED for the US; ECB RTDB for the euro area).
- Benchmarks: random walk, AR(p) by BIC, and the survey forecast (SPF).
- Report relative RMSE (model/benchmark), DM p-values, and the cumulative sum of squared forecast error differences over time (Welch-Goyal plot) to show where the gains occur.
