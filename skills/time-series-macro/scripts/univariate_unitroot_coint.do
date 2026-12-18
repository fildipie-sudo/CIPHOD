*==============================================================================
* univariate_unitroot_coint.do: ARIMA/SARIMA, unit roots, breaks, Johansen, ARDL
* Quarterly data: date (Stata %tq), y x1 x2 (logs), m (monthly series for SARIMA)
*==============================================================================
version 17
clear all
set more off
use "data/clean/macro_q.dta", clear
tsset date, quarterly

*--- 1. Unit-root battery (levels and first differences) -----------------------
foreach v in y x1 x2 {
    di _n as res "===== `v' ====="
    dfuller `v', trend lags(4) regress          // ADF with trend
    dfgls   `v', maxlag(8)                      // ERS DF-GLS (MAIC lag choice shown)
    pperron `v', trend lags(4)
    kpss    `v', maxlag(8)                      // H0: trend-stationary
    kpss    `v', maxlag(8) notrend              // H0: level-stationary
    zandrews `v', break(both) lagmethod(AIC)    // one endogenous break
    dfuller D.`v', lags(3)                      // confirm I(1) not I(2)
    kpss    D.`v', maxlag(8) notrend
}
* Known-break Chow test (e.g. 2008q4) after a regression:
regress D.y L.D.y
estat sbknown, break(tq(2008q4))
estat sbsingle                                   // unknown single break

*--- 2. Box-Jenkins ARIMA ----------------------------------------------------
ac  D.y, lags(20)
pac D.y, lags(20)
arima y, arima(1,1,1)
estat ic
estat aroots                                     // invertibility / stationarity
predict e1, residuals
wntestq e1, lags(12)                             // Ljung-Box
* SARIMA (monthly series in a separate file):
* tsset mdate, monthly
* arima ln_m, arima(0,1,1) sarima(0,1,1,12)      // airline model
* Forecast:
tsappend, add(8)
predict yhat, y dynamic(tq(2026q4))

*--- 3. Johansen cointegration and VECM --------------------------------------
varsoc y x1 x2, maxlag(8)
vecrank y x1 x2, lags(2) trend(constant) max ic levela   // trace + max-eigen
vec y x1 x2, lags(2) rank(1) trend(constant)
vecstable, graph
veclmar, mlag(4)
vecnormal
* Restrictions: long-run homogeneity beta_y = -beta_x1 ; weak exogeneity of x2
constraint define 1 [_ce1]y = 1
constraint define 2 [_ce1]x1 = -1
constraint define 3 [D_x2]L._ce1 = 0
vec y x1 x2, lags(2) rank(1) bconstraints(1/2) aconstraints(3)   // LR test reported

*--- 4. ARDL bounds test (Pesaran-Shin-Smith 2001; Kripfganz-Schneider) ------
ardl y x1 x2, maxlags(4) aic ec                  // conditional ECM, Case III default
estat ectest                                     // F and t bounds, finite-sample CVs, p-values
estat ic
* Long-run coefficients are in the LR equation; adjustment speed = ADJ L1.y
* Diagnostics on underlying ARDL in levels
ardl y x1 x2, maxlags(4) aic
estat bgodfrey, lags(1/4)
estat hettest
estat sbcusum                                    // parameter stability
