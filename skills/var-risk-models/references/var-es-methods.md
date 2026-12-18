# VaR and ES Methods

## Contents
- Notation and conventions
- Historical simulation: plain, filtered, Hull-White
- Parametric: delta-normal, Student-t, Cornish-Fisher
- Monte Carlo and copulas
- Expected Shortfall estimators
- Liquidity-adjusted VaR
- Method choice summary

## Notation and conventions

Loss L = −r (or −ΔP). VaR_α is the α-quantile of the return distribution, reported as a positive loss: VaR_α = −q_α(r). ES_α = −E[r | r ≤ q_α]. Use α = 1% (Basel 99% VaR) and α = 2.5% (FRTB 97.5% ES). Always state horizon h, confidence level, and the sign convention.

## Historical simulation: plain, filtered, Hull-White

- **Plain HS**: the empirical α-quantile of the last T returns (T = 250–1000). Age-weighted HS (Boudoukh, Richardson & Whitelaw 1998) gives weight λ^(i−1)(1−λ)/(1−λ^T) to observation i days ago.
- **Hull-White (1998) volatility-weighted HS**: rescale each historical return by current over historical volatility, r̃_t = r_t · σ̂_{T+1}/σ̂_t, where σ̂ is EWMA (λ = 0.94) or GARCH. Then take the quantile of r̃.
- **Filtered HS (Barone-Adesi, Giannopoulos & Vosper 1999)**: fit AR-GARCH and standardize z_t = (r_t − μ̂_t)/σ̂_t. VaR = −(μ̂_{T+1} + σ̂_{T+1} · q_α(z)). For multi-day horizons, bootstrap z paths through the GARCH recursion. FHS keeps the empirical shape of the tails while making the forecast responsive to current volatility.

## Parametric: delta-normal, Student-t, Cornish-Fisher

- **Delta-normal**: portfolio VaR = z_α √(w'Σw) · √h (with mean ≈ 0). Component VaR_i = w_i (Σw)_i / √(w'Σw) · z_α, and the components sum to total VaR (Euler allocation). Marginal VaR = ∂VaR/∂w_i.
- **Student-t**: VaR = −(μ + σ · t_ν^{-1}(α) · √((ν−2)/ν)), using a standardized t so that σ is the standard deviation.
- **Cornish-Fisher (modified VaR)**: z_cf = z + (z²−1)S/6 + (z³−3z)K/24 − (2z³−5z)S²/36, with S the skewness and K the excess kurtosis. `PerformanceAnalytics::VaR(method = "modified")`. Unreliable for very large kurtosis because the expansion is not monotone.
- **Delta-gamma** for options: ΔP ≈ δ'Δx + ½Δx'ΓΔx. Use Cornish-Fisher moments of the quadratic form, or MC.

## Monte Carlo and copulas

Algorithm (copula-GARCH, Patton 2006):
1. Fit univariate AR-GARCH-t (or skewed-t) marginals and get standardized residuals z_i.
2. Probability integral transform: u_i = F̂_i(z_i), using the parametric CDF or empirical `pobs()` (pseudo-observations).
3. Fit the copula on u. Gaussian has no tail dependence. Student-t has symmetric tail dependence and is governed by ν. Clayton has lower-tail dependence, λ_L = 2^(−1/θ), which matters for joint crashes. Gumbel has upper-tail dependence. Use rotated/survival copulas when needed. Select with AIC/BIC and a GoF test (`gofCopula`, parametric bootstrap).
4. Simulate N ≥ 100,000 draws of u from the copula, map back through the marginal inverse CDFs to z, scale by σ̂_{T+1} and add μ̂_{T+1}, then aggregate to portfolio P&L with weights (or full revaluation).
5. VaR/ES are the empirical quantile and tail mean of simulated P&L. Report MC standard error (bootstrap the simulated sample).

For d > 3, Clayton/Gumbel (exchangeable Archimedean) are too restrictive. Use vine copulas (`VineCopula`, `rvinecopulib`) or the t copula. In `rmgarch`, `cgarchspec(..., distribution.model = list(copula = "mvt", method = "ML", time.varying = TRUE))` gives a DCC-driven copula.

## Expected Shortfall estimators

- HS: the mean of returns below the empirical α-quantile (use at least 25 tail observations, so T ≥ 1000 at 2.5%).
- Normal: ES = σ φ(z_α)/α − μ.
- Standardized t: ES = σ · [f_ν(t_ν^{-1}(α))/α] · [(ν + (t_ν^{-1}(α))²)/(ν−1)] · √((ν−2)/ν) − μ.
- GARCH-based: σ̂_{T+1} times the ES of the standardized innovation distribution (`rugarch` `qdist`/integration, or simulation).
- EVT/POT (McNeil & Frey 2000): fit a GPD to the standardized residuals above a threshold (e.g. the 90th percentile of losses). Then VaR = u + (β/ξ)[((n/N_u)α)^(−ξ) − 1] and ES = (VaR + β − ξu)/(1−ξ).

## Liquidity-adjusted VaR

- **Exogenous spread (Bangia, Diebold, Schuermann & Stroughair 1999)**: LVaR = VaR + ½ · P · (μ_s + k σ_s), where s is the relative bid-ask spread and k is set empirically (≈ 2–4.5 to capture spread tails).
- **Endogenous / price impact**: add a market-impact cost such as the square-root law, cost ≈ c σ √(Q/ADV) (Almgren-Chriss style), for positions that are large relative to volume.
- **Liquidation horizon scaling (FRTB)**: ES is computed at a 10-day base horizon and scaled by liquidity horizons LH_j ∈ {10, 20, 40, 60, 120} days by risk factor class: ES = √(Σ_j (ES_j √((LH_j − LH_{j−1})/10))²).

## Method choice summary

| Situation | Preferred |
|---|---|
| Regulatory backtesting, linear book | FHS or GARCH-t, with HS as benchmark |
| Fat tails, extreme quantiles (≤ 0.5%) | GARCH + EVT/POT |
| Multi-asset with crash co-movement | DCC + t or Clayton copula MC, or vine copula |
| Options / nonlinear | Full revaluation MC (delta-gamma only for quick checks) |
| Illiquid assets | LVaR with spread + horizon scaling |
