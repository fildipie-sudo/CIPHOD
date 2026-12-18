---
name: var-risk-models
description: Builds, backtests, and reports market-risk and systemic-risk models in R. Covers Value-at-Risk via historical simulation (plain, filtered, Hull-White volatility-weighted), parametric delta-normal, and Monte Carlo with Gaussian, Student-t, and Clayton copulas; GARCH-family volatility (sGARCH, EGARCH, GJR-GARCH, DCC-GARCH, HAR-RV); Expected Shortfall/CVaR; VaR and ES backtesting (Kupiec POF, Christoffersen independence and conditional coverage, Engle-Manganelli Dynamic Quantile, Basel traffic light, Acerbi-Szekely); systemic risk (CoVaR/Delta-CoVaR, MES, SRISK); EBA/CCAR-style stress testing; and liquidity-adjusted VaR. Uses rugarch, rmgarch, copula, quantreg, PerformanceAnalytics. Use when estimating or comparing VaR/ES, fitting volatility or correlation models, backtesting risk forecasts, measuring bank or sovereign systemic risk, designing stress scenarios, or writing risk-model sections of papers or validation reports.
---

# VaR and Financial Risk Modelling

End-to-end pipeline: returns → volatility model → VaR/ES forecasts → backtests → systemic and stress extensions. Code lives in `scripts/`. Method details, formulas, and regulatory parameters live in `references/`.

## Overview

| Task | Method | Reference | Script |
|---|---|---|---|
| Univariate VaR/ES, rolling out-of-sample | HS, FHS, Hull-White, delta-normal, GARCH-t | `references/var-es-methods.md` | `scripts/var_es_engine.R` |
| Conditional volatility | sGARCH, EGARCH, GJR, HAR-RV | `references/volatility-models.md` | `scripts/var_es_engine.R` |
| Portfolio VaR with non-normal dependence | DCC-GARCH + Gaussian/t/Clayton copula Monte Carlo | `references/var-es-methods.md`, `references/volatility-models.md` | `scripts/copula_mc_var.R` |
| Validate forecasts | Kupiec, Christoffersen, DQ, traffic light, ES tests, Diebold-Mariano on quantile loss | `references/backtesting-systemic-stress.md` | `scripts/backtests.R` |
| Systemic risk | ΔCoVaR (quantile regression), MES, SRISK | `references/backtesting-systemic-stress.md` | `scripts/covar_srisk.R` |
| Stress testing, liquidity | EBA/CCAR scenario mapping, LVaR | `references/backtesting-systemic-stress.md`, `references/var-es-methods.md` | — |

## Workflow

1. **Data hygiene**: use log returns (or simple returns for portfolio aggregation). Adjust for corporate actions, align calendars across markets (asynchronous closes bias correlations), and winsorize only for estimation, never for backtesting.
2. **Stylised facts**: run Ljung-Box on r and r², ARCH-LM, Jarque-Bera, and a QQ plot against t. These choose the mean model, GARCH order, and innovation distribution.
3. **Fit a candidate set** of volatility models. Select on BIC, sign-bias test, Nyblom stability, and out-of-sample QLIKE (not in-sample fit alone).
4. **Rolling forecasts**: estimation window 1000–2000 days, refit every 20–25 days, and compute VaR at α ∈ {1%, 2.5%, 5%} plus ES at 97.5% (FRTB).
5. **Backtest all models on the same out-of-sample window**. Report the exceedance count, Kupiec, Christoffersen CC, DQ, the traffic-light zone, and the ES test. Rank models with the quantile (tick) loss and Diebold-Mariano / Model Confidence Set.
6. **Extend** to the portfolio (copula MC), systemic (CoVaR/SRISK), or stress (scenario) level as required.
7. **Report**: model spec table, backtest table, VaR/exceedance plot, and the limitations (e.g. procyclicality, window length).

## Defaults and pitfalls

- The 1-day to 10-day √h scaling is valid only under iid returns. Prefer simulation (`ugarchsim`/bootstrap of standardized residuals) or report the scaling assumption.
- Delta-normal underestimates tail risk for fat-tailed or option-heavy books. Use full revaluation or delta-gamma (Cornish-Fisher) for nonlinear positions.
- Plain HS reacts slowly to volatility regime changes ("ghost effects"), so use FHS or Hull-White as the default HS variant.
- The DCC correlation targeting assumption breaks down in crises. Compare with the asymmetric aDCC and a rolling-window correlation.
- VaR is not subadditive in general. ES is coherent and is the Basel FRTB metric (97.5%). ES is not elicitable alone but is jointly elicitable with VaR (Fissler-Ziegel), so backtest them jointly.

## Reference Files

- `references/var-es-methods.md`: formulas and algorithms for HS/FHS/Hull-White, delta-normal and Cornish-Fisher, Monte Carlo and copulas, ES estimators, LVaR.
- `references/volatility-models.md`: GARCH, EGARCH, GJR, DCC/aDCC, HAR-RV specifications, rugarch/rmgarch syntax, diagnostics, and forecast evaluation (QLIKE).
- `references/backtesting-systemic-stress.md`: backtest statistics and decision rules, Basel traffic light, ES backtests, CoVaR, MES, SRISK, EBA/CCAR stress-testing frameworks.

## Dependencies

R ≥ 4.2: `rugarch`, `rmgarch`, `copula`, `quantreg`, `PerformanceAnalytics`, `xts`, `zoo`, `GAS` (`BacktestVaR` with DQ test), `esback`, `MCS`, `forecast`, `data.table`, `ggplot2`. Optional: `highfrequency` (realized measures for HAR-RV), `quantmod`/`tidyquant` (data download).
