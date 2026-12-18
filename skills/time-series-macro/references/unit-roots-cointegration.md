# Univariate Models, Unit Roots, and Cointegration

## Contents
- Box-Jenkins ARIMA/SARIMA
- Unit-root and stationarity tests
- Structural breaks
- Panel unit-root tests
- Johansen cointegration
- ARDL bounds testing
- Panel cointegration

## Box-Jenkins ARIMA/SARIMA

1. **Identification**: transform (log, Box-Cox), difference d times (from unit-root tests) and seasonally D times (OCSB/Canova-Hansen; `forecast::nsdiffs`). Read ACF/PACF: AR(p) has a PACF cutoff at p, MA(q) has an ACF cutoff at q, ARMA has both tailing off.
2. **Estimation**: exact ML. Stata `arima y, arima(p,d,q) sarima(P,D,Q,s)`. R `forecast::Arima` or `auto.arima` (stepwise=FALSE, approximation=FALSE for final models).
3. **Diagnostics**: Ljung-Box on residuals (lags ≈ min(10, T/5), dof adjusted p+q), no remaining ACF spikes, inverted roots inside the unit circle (`estat aroots`), normality for interval forecasts.
4. **Selection and forecasting**: compare AICc/BIC in sample. Out of sample, use rolling-origin RMSE/MAE (`tsCV`). SARIMA(0,1,1)(0,1,1)_12 (the airline model) is a strong seasonal benchmark.

## Unit-root and stationarity tests

| Test | H0 | Spec choices | Stata | R |
|---|---|---|---|---|
| ADF | unit root | deterministic terms (none/const/trend); lags via AIC/BIC or Ng-Perron MAIC; general-to-specific t-sig | `dfuller y, trend lags(k)`; `dfgls y, maxlag(k)` (more powerful) | `urca::ur.df(type="trend", selectlags="AIC")`, `ur.ers` |
| Phillips-Perron | unit root | Newey-West bandwidth; robust to serial correlation/heteroskedasticity | `pperron y, trend lags(k)` | `ur.pp(type="Z-tau", model="trend")` |
| KPSS | stationarity | level vs trend; bandwidth | `kpss y, maxlag(k)` (`notrend` for level) | `ur.kpss(type="tau")` |
| Zivot-Andrews | unit root, no break | one endogenous break in intercept (A), trend (B), or both (C) | `zandrews y, break(both) lagmethod(AIC)` | `ur.za(model="both")` |

Confirmatory strategy: if ADF fails to reject and KPSS rejects, conclude I(1). If ADF rejects and KPSS does not, conclude I(0). If both reject or neither does, the evidence is inconclusive: check breaks, fractional integration, and economic priors. Trend specification: include a trend only if the series trends visibly in levels (Elder & Kennedy 2001 strategy). Then test the first difference to confirm I(1) rather than I(2).

## Structural breaks

- **Zivot-Andrews (1992)**: one break under the alternative. **Lumsdaine-Papell** allows two breaks. **Lee-Strazicich LM** allows breaks under both the null and the alternative (avoids spurious rejection).
- **Bai-Perron (1998, 2003)**: multiple breaks in regression coefficients. Stata `estat sbsingle`/`estat sbknown` after `regress`, or `xtbreak` (Ditzen, Karavias & Westerlund). R `strucchange::breakpoints(y ~ 1, h = 0.15)`.
- Breaks coinciding with EMU entry (1999), the GFC (2008Q4), the sovereign crisis (2010–12), and COVID (2020Q2) are typical for EU series. Test them as known breaks (Chow) rather than searching blindly.

## Panel unit-root tests

- First generation (assume cross-sectional independence): IPS (`xtunitroot ips`), LLC (homogeneous ρ), Fisher-ADF/PP (`xtunitroot fisher`), Hadri LM (H0 stationarity).
- **Test for cross-sectional dependence first**: Pesaran CD (`xtcd2`). If it rejects, use second-generation tests.
- **CIPS (Pesaran 2007)**: cross-sectionally augmented IPS. Stata `pescadf y, lags(1) trend` or `xtcips y, maxlags(2) bglags(1)`. R `plm::cipstest(x, lags = 2, type = "trend")`. Critical values depend on N, T, and the deterministic terms. Use CIPS* (truncated) when T is small.
- `multipurt` runs the full battery (Maddala-Wu and CIPS) for several variables and lag orders.

## Johansen cointegration

1. Specify a VAR in levels with lag p from `varsoc` (the VECM has p−1 lagged differences).
2. Deterministic case (Stata `trend()`): `rconstant` (restricted constant, no trend in data), `constant` (unrestricted constant: linear trends in levels, the usual macro default), `rtrend` (restricted trend), `trend`.
3. Rank: the **trace test** sequentially from r = 0 is preferred (Lütkepohl, Saikkonen & Trenkler 2001). The max-eigenvalue test is a complement. Apply a small-sample correction (Reinsel-Ahn) when T is short: R `ca.jo` reports raw statistics, so adjust by (T − pk)/T.
4. Normalise the cointegrating vector on the variable of interest. Test restrictions on β (long-run homogeneity) and α (weak exogeneity) with LR tests: Stata `vec ..., bconstraints() aconstraints()`; R `blrtest`, `alrtest`.
5. Check VECM stability (`vecstable`): k − r unit moduli are expected.

## ARDL bounds testing

Pesaran, Shin & Smith (2001): works with regressors that are I(0), I(1), or mixed, but **not I(2)** (check this).
- Conditional ECM: Δy_t = c + π_y y_{t−1} + π_x x_{t−1} + Σ lagged Δ terms + u_t.
- F-test of H0: π_y = π_x = 0 against the bounds. Below I(0) bound: no level relationship. Above I(1) bound: level relationship. In between: inconclusive. Then t-test on π_y (the t-bound).
- Five deterministic cases. Case III (unrestricted intercept, no trend) is the default.
- Stata (Kripfganz & Schneider): `ardl y x1 x2, maxlags(4) aic ec` then `estat ectest` (Kripfganz-Schneider 2020 finite-sample critical values and p-values). R: `ARDL::auto_ardl()` then `bounds_f_test(model, case = 3)`, `bounds_t_test`, and `multipliers()` for long-run coefficients.
- Long-run coefficients θ = −π_x/π_y. Speed of adjustment π_y must lie in (−2, 0), usually (−1, 0).

## Panel cointegration

- **Westerlund (2007)** ECM-based tests: Gt, Ga (group-mean) and Pt, Pa (panel). Bootstrap p-values are robust to cross-sectional dependence. Stata `xtwest y x, constant lags(1 3) leads(0 2) lrwindow(3) bootstrap(400)`.
- Native Stata 15+: `xtcointtest kao|pedroni|westerlund y x`. Westerlund here is the 2005 variance-ratio test (`allpanels`/`somepanels`).
- Estimation after cointegration: PMG/MG/DFE (`xtpmg`, Blackburne & Frank 2007), CS-ARDL/CCE (`xtdcce2`, Ditzen) for cross-sectional dependence.
