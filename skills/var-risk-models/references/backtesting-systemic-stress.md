# Backtesting, Systemic Risk, and Stress Testing

## Contents
- VaR backtests
- Basel traffic light
- ES backtests
- Comparative backtesting (loss functions)
- CoVaR and Delta-CoVaR
- MES and SRISK
- Stress testing frameworks (EBA, CCAR/DFAST)
- Reporting template

## VaR backtests

Hit sequence I_t = 1[r_t < −VaR_t], with T observations and x = Σ I_t exceptions, at nominal rate α.

- **Kupiec (1995) POF (unconditional coverage)**: LR_uc = −2 ln[(1−α)^{T−x} α^x] + 2 ln[(1−π̂)^{T−x} π̂^x], with π̂ = x/T. Under H0, LR_uc ~ χ²(1).
- **Christoffersen (1998) independence**: first-order Markov chain with transition counts n_ij and π_01 = n_01/(n_00+n_01), π_11 = n_11/(n_10+n_11). LR_ind = −2 ln[(1−π)^{n00+n10} π^{n01+n11}] + 2 ln[(1−π_01)^{n00} π_01^{n01} (1−π_11)^{n10} π_11^{n11}] ~ χ²(1).
- **Conditional coverage**: LR_cc = LR_uc + LR_ind ~ χ²(2).
- **Duration-based test** (Christoffersen & Pelletier 2004): Weibull hazard of time between hits. `rugarch::VaRDurTest`.
- **Dynamic Quantile test (Engle & Manganelli 2004)**: Hit_t = I_t − α. Regress Hit_t on X_t = [1, Hit_{t−1..t−K}, VaR_t] (K = 4 typical). DQ = β̂'X'Xβ̂ / (α(1−α)) ~ χ²(K+2). This test has the most power against clustering and misspecified dynamics. `GAS::BacktestVaR` reports it, or use the manual version in `scripts/backtests.R`.
- Small samples: with T = 250 and α = 1%, all tests have low power. Use T ≥ 500, and report exact binomial p-values in addition to asymptotic ones.

## Basel traffic light

250 trading days with 99% one-day VaR (Basel Committee 1996; carried into the FRTB backtesting framework at both the 97.5% and 99% levels):

| Exceptions | Zone | Plus factor to multiplier (base 3) |
|---|---|---|
| 0–4 | Green | 0.00 |
| 5 | Yellow | 0.40 |
| 6 | Yellow | 0.50 |
| 7 | Yellow | 0.65 |
| 8 | Yellow | 0.75 |
| 9 | Yellow | 0.85 |
| ≥ 10 | Red | 1.00 |

Zone bounds come from binomial cumulative probabilities (green < 95%, red ≥ 99.99%).

## ES backtests

- **Acerbi & Székely (2014)**: Z2 = Σ_t r_t I_t / (T α ES_t) + 1. Expected value under H0 is 0. Negative values mean underestimated ES. Critical values come from simulation under the model, roughly −0.70 (5%) and −1.8 (0.01%) as benchmarks.
- **McNeil & Frey (2000) exceedance residuals**: e_t = (−r_t − ES_t)/σ_t on exceedance days. Test mean = 0 with a bootstrap. `rugarch::ESTest`.
- **Regression-based ES backtest** (Bayer & Dimitriadis 2022): `esback::esr_backtest`.
- **Joint VaR-ES elicitability (Fissler & Ziegel 2016)**: compare models using the FZ0 loss (Patton, Ziegel & Chen 2019).

## Comparative backtesting (loss functions)

- Quantile (tick) loss: QL_t = (α − I_t)(r_t + VaR_t). Lower is better. Use it in Diebold-Mariano and MCS.
- Prefer comparative backtests (is model A better than B?) over pure coverage tests, as recommended for FRTB-style model validation (Nolde & Ziegel 2017).

## CoVaR and Delta-CoVaR

Adrian & Brunnermeier (2016, *AER*):
1. Quantile regressions at q (e.g. 1% or 5%) and at the median:
   - X_t^i = α_i + γ_i M_{t−1} + ε (gives VaR_q^i)
   - X_t^{sys} = α + β X_t^i + γ M_{t−1} + ε (system return conditional on institution i)
2. CoVaR_q^i = α̂_q + β̂_q VaR_q^i + γ̂_q M_{t−1}.
3. ΔCoVaR_q^i = β̂_q (VaR_q^i − VaR_50^i).

X is weekly growth in market-valued total assets (or equity returns in simpler variants). The state variables M are VIX (or VSTOXX), liquidity spread (3M repo − T-bill), change in the 3M T-bill rate, term spread change, credit spread change, market return, and real-estate excess return. Use `quantreg::rq`, with bootstrap SEs. Forward-ΔCoVaR projects ΔCoVaR on lagged characteristics (size, leverage, maturity mismatch).

## MES and SRISK

- **MES** (Acharya, Pedersen, Philippon & Richardson 2017): MES_i = −E[r_i | r_m < q_5%(r_m)], the average firm return on the market's worst 5% days.
- **LRMES** (long-run MES, 6-month market decline of 40% in V-Lab): approximation LRMES ≈ 1 − exp(−18 × MES_daily) (Acharya, Engle & Richardson 2012), or simulate with GJR-DCC (Brownlees & Engle 2017).
- **SRISK** (Brownlees & Engle 2017): SRISK_i = k · Debt_i − (1−k) · Equity_i · (1 − LRMES_i), truncated at 0 for aggregation. k is the prudential capital ratio (8% for US/IFRS-adjusted, about 5.5% in V-Lab's Europe setting to account for IFRS gross derivative accounting). Debt is the book value of liabilities and Equity the market capitalisation. Aggregate SRISK = Σ max(SRISK_i, 0). SRISK% gives each firm's share.

## Stress testing frameworks (EBA, CCAR/DFAST)

| Feature | EBA EU-wide stress test | Fed CCAR / DFAST |
|---|---|---|
| Frequency | Biennial | Annual |
| Horizon | 3 years | 9 quarters |
| Scenarios | Baseline + adverse (adverse designed by ESRB) | Baseline + severely adverse (Fed) |
| Balance sheet | Static (no management actions, constant composition) | Dynamic (planned capital actions in CCAR) |
| Outputs | CET1 ratio path and depletion under adverse; feeds SREP Pillar 2 Guidance | Stress capital buffer (SCB) determination |
| Risks covered | Credit (IRB/STA PD/LGD paths), market (full revaluation shock + CCR), NII, conduct/operational, NFCI | Credit, market (global market shock), operational, PPNR |

Implementation steps:
1. Scenario paths: GDP, unemployment, house prices, rates, spreads, equity, FX, by country.
2. Satellite models: map macro variables to PD/LGD (e.g. logit/Vasicek-type PD with macro factors, or panel ARDL), NII, and fees.
3. Market risk: instantaneous shock to the trading book with full revaluation. Shocks are calibrated from historical worst moves (for the EBA, the ESRB market risk scenario).
4. Aggregate to P&L, RWA, and CET1 paths. Report the maximum depletion (bps) and the trough CET1 ratio.
5. Reverse stress test: find the scenario that breaches the threshold (e.g. CET1 = 5.5%).

## Reporting template

1. Data: assets, period, frequency, out-of-sample window.
2. Model table: mean/variance/distribution, parameters, persistence, ν.
3. Backtest table per model and α: x, expected x, Kupiec p, Christoffersen CC p, DQ p, zone, ES Z2, average tick loss.
4. Figure: returns with −VaR overlay and exceedances marked.
5. Systemic: ΔCoVaR / SRISK rankings with CIs. Stress: CET1 path under scenarios.
