# Volatility and Correlation Models

## Contents
- Univariate GARCH family
- rugarch specification and diagnostics
- Multivariate: DCC, aDCC, copula-GARCH
- HAR-RV with realized measures
- Volatility forecast evaluation

## Univariate GARCH family

| Model | Variance equation | Feature | rugarch `model` |
|---|---|---|---|
| GARCH(1,1) (Bollerslev 1986) | σ²_t = ω + α ε²_{t−1} + β σ²_{t−1} | persistence α+β < 1 | `"sGARCH"` |
| EGARCH (Nelson 1991) | ln σ²_t = ω + α(abs(z_{t−1}) − E abs(z)) + γ z_{t−1} + β ln σ²_{t−1} | asymmetry (γ < 0 is leverage), no positivity constraints | `"eGARCH"` |
| GJR-GARCH (Glosten, Jagannathan & Runkle 1993) | σ²_t = ω + (α + γ I[ε_{t−1}<0]) ε²_{t−1} + β σ²_{t−1} | threshold asymmetry; persistence α + γ/2 + β | `"gjrGARCH"` |
| Component / fGARCH family | long- and short-run components; nests TGARCH, APARCH | flexible | `"csGARCH"`, `"fGARCH"` with `submodel` |
| IGARCH / RiskMetrics | α + β = 1, ω = 0 (λ = 0.94 daily) | EWMA benchmark | `"iGARCH"` |

Caution: in rugarch's eGARCH, `alpha1` is the sign (leverage) term and `gamma1` is the size term, which is the reverse of the Nelson notation above.

Innovation distributions: `"norm"`, `"std"` (Student-t), `"sstd"` (skew-t, Fernández-Steel), `"ged"`, `"jsu"`. The skew-t is usually best for equity VaR. Half-life of shocks = ln(0.5)/ln(α+β).

## rugarch specification and diagnostics

```r
spec <- ugarchspec(
  variance.model = list(model = "gjrGARCH", garchOrder = c(1, 1)),
  mean.model     = list(armaOrder = c(1, 0), include.mean = TRUE),
  distribution.model = "sstd")
fit <- ugarchfit(spec, data = r, solver = "hybrid")
infocriteria(fit); signbias(fit); nyblom(fit); gof(fit, c(20, 30, 40, 50))
# Ljung-Box on standardized and squared standardized residuals is in show(fit)
fc  <- ugarchforecast(fit, n.ahead = 10)
roll <- ugarchroll(spec, data = r, n.start = 1000, refit.every = 25,
                   refit.window = "moving", calculate.VaR = TRUE,
                   VaR.alpha = c(0.01, 0.025, 0.05), solver = "hybrid")
```

- Use `solver = "hybrid"` for robustness to convergence failures. Check `convergence(fit) == 0`, and in rolling fits use `resume(roll)` for failed windows.
- `ugarchroll` output: `as.data.frame(roll, which = "VaR")` gives the VaR columns and the realized return; `report(roll, type = "VaR")` runs Kupiec/Christoffersen.
- Exogenous regressors: `external.regressors` in the mean or variance (e.g. VIX, policy dummies).

## Multivariate: DCC, aDCC, copula-GARCH

DCC (Engle 2002): H_t = D_t R_t D_t with Q_t = (1 − a − b) Q̄ + a z_{t−1}z'_{t−1} + b Q_{t−1}, R_t = diag(Q_t)^{−1/2} Q_t diag(Q_t)^{−1/2}. aDCC (Cappiello, Engle & Sheppard 2006) adds an asymmetric term for joint negative shocks.

```r
uspec <- multispec(replicate(ncol(R), spec))
dspec <- dccspec(uspec, dccOrder = c(1, 1), model = "aDCC", distribution = "mvt")
dfit  <- dccfit(dspec, data = R, fit.control = list(eval.se = TRUE))
Ht    <- rcov(dfit); Rt <- rcor(dfit)          # arrays n x n x T
dfc   <- dccforecast(dfit, n.ahead = 10)
droll <- dccroll(dspec, data = R, n.start = 1000, refit.every = 25, refit.window = "moving")
# Copula-GARCH with time-varying t copula
cspec <- cgarchspec(uspec, dccOrder = c(1, 1),
                    distribution.model = list(copula = "mvt", method = "ML",
                                              time.varying = TRUE, transformation = "spd"))
cfit  <- cgarchfit(cspec, data = R)
```

For large N (> 50 assets), use DCC with composite likelihood or factor GARCH (`gogarchspec` in rmgarch), or shrink Q̄ (Ledoit-Wolf).

## HAR-RV with realized measures

Corsi (2009): RV_{t+1} = β0 + β_d RV_t + β_w RV_t^{(w)} + β_m RV_t^{(m)} + ε, where RV^{(w)} is the 5-day and RV^{(m)} the 22-day average of daily RV.
- Estimate on log RV or √RV for better residual behaviour. Use Newey-West SEs (overlapping averages).
- Extensions: HAR-J (jumps, bipower variation), HARQ (Bollerslev, Patton & Quaedvlieg 2016: attenuation via realized quarticity), and leverage HAR (negative semivariance).
- Realized measures from 5-minute returns: `highfrequency::rRVar`, `rBPCov`, `rSemiCov`. Realized GARCH (Hansen, Huang & Shek 2012) is in rugarch as `model = "realGARCH"`, with `realizedVol` passed to `ugarchfit`.
- Map to VaR: VaR_{t+1} = −σ̂_{t+1} q_α(z), with z the empirical standardized returns r_t/√RV_t (≈ N(0,1) under the mixture-of-normals hypothesis).

## Volatility forecast evaluation

- The proxy is noisy (squared returns), so use **robust loss functions** (Patton 2011): MSE on variance, or QLIKE = σ²_proxy/h − ln(σ²_proxy/h) − 1. QLIKE is preferred.
- Compare models with Diebold-Mariano (pairwise) and the Model Confidence Set (Hansen, Lunde & Nason 2011; `MCS::MCSprocedure`).
- Mincer-Zarnowitz regression: σ²_proxy = a + b h_t + e. Test a = 0, b = 1 with HAC SEs.
