# VAR, SVAR, VECM, and Local Projections

## Contents
- Reduced-form VAR specification
- Granger causality
- Identification schemes
- IRF, FEVD, historical decomposition
- VECM
- Local Projections (Jordà 2005)
- LP-IV and external instruments
- State-dependent and panel LP
- SVAR vs LP: choosing and reporting

## Reduced-form VAR specification

- Variables: keep it small (3–7) for identification transparency. Use a BVAR (Minnesota prior; R `BVAR`, Stata `bayes: var`) for larger systems.
- Levels vs differences: VARs in levels are consistent for IRFs even with unit roots or cointegration (Sims, Stock & Watson 1990), but long-horizon inference is less reliable. Use differences only when there is no cointegration and IRFs on levels are recovered by cumulating.
- Lags: `varsoc` gives LR, FPE, AIC, HQIC, SBIC. Common practice is 4 lags for quarterly and 12–13 for monthly data. Check that residuals are white noise (`varlmar`) and that the system is stable (`varstable`).
- Deterministics: constant, plus a trend if the data trend in levels. Add dummies for outliers (e.g. COVID quarters), or use Lenza-Primiceri scaling.

## Granger causality

- Wald test that all lags of x are zero in the y equation (`vargranger`; R `vars::causality(var, cause = "x")$Granger`).
- With I(1)/cointegrated variables, use **Toda-Yamamoto**: estimate a VAR(p + d_max) in levels and test only the first p lags.
- Instantaneous causality is a residual-correlation test (`causality()$Instant`). It is not directional.

## Identification schemes

| Scheme | Restrictions | Typical use | Stata | R |
|---|---|---|---|---|
| Recursive (Cholesky) | A lower-triangular; contemporaneous timing | Monetary policy (slow-moving macro block first, policy rate, then fast financial variables) | `irf create, order()`; `oirf` | `irf(var, ortho = TRUE)` |
| Non-recursive short-run (AB) | Zero restrictions in A and/or B from theory | Blanchard-Perotti fiscal (output elasticity of taxes imposed) | `svar ..., aeq(A) beq(B)` | `vars::SVAR(var, Amat, Bmat)` |
| Long-run (Blanchard-Quah) | Zero cumulative effect of a shock on a variable | Supply vs demand | `svar ..., lreq(C)` | `vars::BQ(var)` |
| Sign restrictions | Signs of IRFs for h = 0..H | Agnostic monetary/oil/demand shocks (Uhlig 2005) | none native (Bayesian, MATLAB/BEAR) | `bsvarSIGNs`, `VARsignR` (archived) |
| External instruments (proxy-SVAR) | Instrument correlated with the target shock only | High-frequency monetary surprises (Gertler-Karadi 2015), narrative fiscal shocks | LP-IV (`ivlpirf`), or manual 2-step | `lpirfs::lp_lin_iv`, or manual Stock-Watson 2-step |
| Statistical (heteroskedasticity, non-Gaussianity) | Changes in volatility or independence | When economic restrictions are scarce | — | `svars::id.cv`, `id.ngml`, `id.dc` |

Document the economic argument for every zero/sign restriction. For Cholesky, show robustness to alternative orderings of the variables whose relative timing is contestable.

## IRF, FEVD, historical decomposition

- IRF confidence bands: bootstrap (residual or wild, 1000+ reps). Report 68% and 90% bands. Stata `irf create name, step(20) bs reps(1000) set(file)`.
- FEVD: the share of h-step forecast-error variance of each variable due to each structural shock. Report at h = 1, 4, 8, 20.
- **Historical decomposition**: y_t − deterministic part = Σ_j Σ_{s=0}^{t−1} Θ_s ε_{j,t−s} + initial conditions. Stata has no native HD for `var`/`svar`, so compute it from the structural MA coefficients (`irf table sirf` export) and structural shocks (`predict, residuals` × A⁻¹B), or use R `svars::hd()` or `vars` with manual code (see `macro_ts_toolkit.R`).

## VECM

- Δy_t = α β' y_{t−1} + Σ Γ_i Δy_{t−i} + μ + ε_t. α gives the adjustment speeds and β the long-run relationships.
- Stata: `vec y1 y2 y3, lags(p) rank(r) trend(constant)`; then `vecstable`, `veclmar`, `vecnorm`, `irf create, step(40)`. IRFs from a VECM can be permanent for I(1) variables.
- Structural VECM with long-run restrictions on permanent and transitory shocks (King-Plosser-Stock-Watson; Gonzalo-Granger): R `svars` or `vars::SVEC`.

## Local Projections (Jordà 2005)

For each horizon h = 0..H: y_{t+h} − y_{t−1} = α_h + β_h shock_t + Σ_{l=1}^{L} γ_{h,l}' w_{t−l} + u_{t+h}. The IRF is β_h.
- Controls: lags of the outcome, the shock (if not iid), and the other VAR variables (L = 4 quarterly).
- **Inference**: the residuals are serially correlated. With **lag augmentation** (control for at least one lag of y and the shock), heteroskedasticity-robust (EHW) SEs are valid even at long horizons (Montiel Olea & Plagborg-Møller 2021). Otherwise use Newey-West with bandwidth h+1.
- Cumulative multipliers (Ramey-Zubairy 2018): regress Σ_{j=0}^{h} y_{t+j} on Σ_{j=0}^{h} g_{t+j}, instrumented with the shock. This gives the multiplier and its SE in one step.
- Small-sample bias at long horizons: consider bias-corrected LP (Herbst & Johannsen 2024) or smooth LP (Barnichon & Brownlees 2019).
- Stata 18: `lpirf y x, step(12) lags(1/4)` and `irf graph`. Earlier versions use a manual loop (see `local_projections.do`). R `lpirfs::lp_lin()`.

## LP-IV and external instruments

- Instrument the endogenous policy variable with an external shock series: y_{t+h} = β_h x_t + controls, with x_t instrumented by z_t (Stock & Watson 2018; Ramey 2016).
- Requires relevance (first-stage F; use the Montiel Olea-Pflueger effective F with HAC), contemporaneous exogeneity, and lead-lag exogeneity (z uncorrelated with past and future shocks, so control for lags).
- Stata: in a loop over h, `ivreg2 F<h>.y (x = z) L(1/4).(y x z), robust bw(auto)` (see `local_projections.do`), or Stata 18 `ivlpirf y, endogenous(x = z) step(12)`. R `lpirfs::lp_lin_iv()`.
- Report weak-IV robust (AR) confidence sets by horizon if the first-stage F is low.

## State-dependent and panel LP

- **State-dependent** (Auerbach-Gorodnichenko 2013; Ramey-Zubairy 2018): y_{t+h} = I_{t−1}[α_A,h + β_A,h shock_t + γ_A(L)w_{t−1}] + (1 − I_{t−1})[α_B,h + β_B,h shock_t + γ_B(L)w_{t−1}] + u. The state is lagged to avoid feedback: slack (unemployment above threshold), smooth transition F(z) = exp(−γz)/(1+exp(−γz)) on a standardized 7-quarter MA of growth, ZLB, or high/low debt. Test β_A,h = β_B,h at each horizon. R `lpirfs::lp_nl(switching = , use_logistic = TRUE, gamma = 3)`.
- **Panel LP**: y_{i,t+h} − y_{i,t−1} = μ_i + δ_t + β_h shock_{i,t} + controls. Use reghdfe with clustering by unit, or Driscoll-Kraay (`xtscc`) for cross-sectional dependence. Time FE absorb common shocks, so only cross-sectional variation in the shock identifies β_h. This is useful for regional EU fund shocks (e.g. fund absorption surprises across NUTS-2). R `lpirfs::lp_lin_panel()`.
- Staggered binary treatments in panel LP: use LP-DiD (Dube, Girardi, Jordà & Taylor 2023), which uses clean controls (not-yet-treated) at each horizon.

## SVAR vs LP: choosing and reporting

- Same estimand in population (Plagborg-Møller & Wolf 2021). Short-horizon IRFs should agree.
- VARs give low variance but can be biased at long horizons when misspecified. LPs give low bias but high variance (Li, Plagborg-Møller & Wolf 2024). Report both, or justify the choice by the horizon of interest.
- Present IRFs with the shock normalised to an interpretable size (e.g. 25 bp, or 1% of GDP spending). State units (percent, pp, log×100).
