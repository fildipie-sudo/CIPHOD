---
name: time-series-macro
description: Macroeconometric time-series toolkit with full STATA and R templates. Covers ARIMA/SARIMA Box-Jenkins modelling; unit-root and stationarity tests (ADF, Phillips-Perron, KPSS, Zivot-Andrews structural break, panel CIPS); cointegration (Johansen trace/max-eigenvalue, ARDL bounds test of Pesaran-Shin-Smith, Westerlund panel); VAR, SVAR, and VECM (lag selection, stability, Granger causality, Cholesky and structural/long-run/sign identification, IRFs, FEVD, historical decomposition); Local Projections (Jordà 2005, LP-IV, state-dependent and panel LP); Panel VAR (Abrigo-Love GMM); Markov-switching models; and forecast evaluation (Diebold-Mariano, Clark-West, Giacomini-White). Use when analysing macro or regional time series or panels, testing integration order or long-run relationships, estimating monetary/fiscal shock transmission, impulse responses or multipliers, regime dependence, or comparing forecast accuracy.
---

# Macro Time-Series Toolkit

A decision-driven pipeline from integration order, through long-run relationships, to dynamic causal effects and forecasts. Templates are in `scripts/` (STATA primary, R mirror). Test logic, identification schemes, and pitfalls are in `references/`.

## Overview

| Step | Question | Tools | Reference |
|---|---|---|---|
| 1. Integration order | I(0), I(1), or breaks? | ADF + KPSS confirmation, PP, Zivot-Andrews; panel: CIPS | `references/unit-roots-cointegration.md` |
| 2. Long run | Is there cointegration, and what rank? | Johansen; ARDL bounds (mixed I(0)/I(1)); Westerlund (panel) | `references/unit-roots-cointegration.md` |
| 3. Univariate dynamics/forecast | Benchmark model | ARIMA/SARIMA Box-Jenkins | `references/unit-roots-cointegration.md` |
| 4. Multivariate dynamics | Shock transmission | VAR/VECM, SVAR identification, IRF/FEVD/HD | `references/var-svar-lp.md` |
| 5. Robust dynamic effects | IRFs without VAR restrictions; external instruments; state dependence | LP, LP-IV, state-dependent LP, panel LP | `references/var-svar-lp.md` |
| 6. Panels and regimes | Heterogeneous units; nonlinearity | Panel VAR (GMM), Markov-switching | `references/panel-regimes-forecasting.md` |
| 7. Forecast comparison | Is model A better than B? | DM, Clark-West (nested), Giacomini-White, MCS | `references/panel-regimes-forecasting.md` |

## Workflow

1. **Inspect and transform**: plot levels and growth rates. Use logs for trending positive series. Seasonally adjust (X-13) or model seasonality explicitly. Document transformations (e.g. FRED-MD tcodes).
2. **Determine integration order** with the confirmatory ADF + KPSS strategy. If the conclusions conflict or the plot shows a level shift, run Zivot-Andrews.
3. **Branch on the result**:
   - All I(1) and cointegrated: VECM (or VAR in levels for IRFs, following Sims-Stock-Watson 1990).
   - All I(1), no cointegration: VAR in differences.
   - Mixed I(0)/I(1), single equation: ARDL bounds test.
   - Panel: CIPS, then Westerlund, then panel ECM/PMG, or PVAR in stationary transforms.
4. **Specify the VAR**: lag length by AIC/BIC/HQ (prefer HQ/BIC for IRFs, AIC for forecasting). Check stability (all roots inside the unit circle), LM autocorrelation, and normality.
5. **Identify shocks**: recursive (Cholesky) when timing restrictions are credible, long-run (Blanchard-Quah), sign restrictions, or external instruments (proxy-SVAR / LP-IV). State the economic justification for the ordering.
6. **Cross-validate the IRFs** between SVAR and LP. Large divergence at long horizons is expected (bias-variance trade-off; Li, Plagborg-Møller & Wolf 2024), but sign reversals at short horizons signal misspecification.
7. **Report**: IRFs with 68% and 90/95% bands, FEVD, historical decomposition for narrative episodes, and robustness to lag length, ordering, and sample (exclude COVID 2020Q1–2021Q2, or use Lenza-Primiceri 2022 volatility scaling).

## Key pitfalls

- Low power of unit-root tests in short samples: with T < 50 annual observations, combine tests and rely on economic theory.
- Structural breaks look like unit roots (Perron 1989). Run Zivot-Andrews or Bai-Perron before concluding I(1).
- Granger causality is predictive, not causal. In VARs with I(1) variables use Toda-Yamamoto (augment with d_max extra lags).
- LP standard errors: use lag-augmented LPs with heteroskedasticity-robust SEs (Montiel Olea & Plagborg-Møller 2021) rather than default Newey-West.
- Pooled panel time-series with large T and N: ignoring cross-sectional dependence biases inference. Test with Pesaran CD (`xtcd2`) and use CCE or Driscoll-Kraay SEs.

## Reference Files

- `references/unit-roots-cointegration.md`: Box-Jenkins steps, unit-root test specifications and decision rules, Johansen and ARDL bounds procedures, panel tests (CIPS, Westerlund).
- `references/var-svar-lp.md`: VAR/VECM specification, identification schemes, IRF/FEVD/HD, LP, LP-IV, state-dependent and panel LP, inference.
- `references/panel-regimes-forecasting.md`: Panel VAR (Abrigo-Love), Markov-switching, forecast evaluation tests.

## Scripts

- `scripts/univariate_unitroot_coint.do`: ARIMA/SARIMA, ADF/PP/KPSS/ZA, Johansen, ARDL bounds.
- `scripts/var_svar_vecm.do`: VAR lag selection, diagnostics, Granger, Cholesky/SVAR IRFs, FEVD, VECM, historical decomposition.
- `scripts/local_projections.do`: LP, LP-IV, state-dependent LP, panel LP, Stata 18 `lpirf`.
- `scripts/panel_pvar_ms_forecast.do`: CIPS, Westerlund, Panel VAR, Markov-switching, Diebold-Mariano.
- `scripts/macro_ts_toolkit.R`: R mirror of the whole pipeline (urca, vars, svars, ARDL, lpirfs, plm, panelvar, MSwM, forecast).

## Dependencies

STATA 17+ (Stata 18 for `lpirf`/`ivlpirf`):

```stata
foreach p in kpss zandrews pescadf multipurt xtcd2 ardl pvar ivreg2 ranktest ///
             dmariano xtscc reghdfe ftools estout coefplot {
    ssc install `p', replace
}
```

`xtcips` (Burdisso & Sangiácomo 2016) and `xtwest` (Persyn & Westerlund 2008) are Stata Journal packages: install them via `search xtcips` / `search xtwest`. Native `xtcointtest westerlund` covers the Westerlund (2005) variance-ratio test. Native commands used: `arima`, `dfuller`, `pperron`, `varsoc`, `var`, `svar`, `vec`, `vecrank`, `irf`, `mswitch`, `xtcointtest`.
R: `forecast`, `urca`, `tseries`, `vars`, `svars`, `ARDL`, `lpirfs`, `plm`, `panelvar`, `MSwM`, `sandwich`, `lmtest`, `strucchange`.
