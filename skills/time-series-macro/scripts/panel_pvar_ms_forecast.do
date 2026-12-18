*==============================================================================
* panel_pvar_ms_forecast.do: panel unit roots/cointegration, Panel VAR,
*                            Markov-switching, Diebold-Mariano
*==============================================================================
version 17
clear all
set more off

*--- 1. Panel: cross-sectional dependence, CIPS, cointegration ------------------
use "data/clean/panel_regions.dta", clear
xtset id year
xtcd2 y                                          // Pesaran CD test
pescadf y, lags(1) trend                         // CIPS (Pesaran 2007)
* xtcips y, maxlags(2) bglags(1)                 // alternative (Stata Journal)
multipurt y x, lags(2)                           // Maddala-Wu + CIPS battery
xtunitroot ips y, lags(aic 3) trend demean       // 1st generation (demeaned)
xtcointtest pedroni y x, trend
xtcointtest westerlund y x, allpanels            // Westerlund (2005) VR test
* xtwest y x, constant lags(1 3) leads(0 2) lrwindow(3) bootstrap(400)  // Westerlund (2007)

*--- 2. Panel VAR (Abrigo-Love 2016) ------------------------------------------
* Remove common time effects via cross-sectional demeaning
foreach v in y1 y2 y3 {
    bysort year: egen double m_`v' = mean(`v')
    gen double d_`v' = `v' - m_`v'
}
pvarsoc d_y1 d_y2 d_y3, maxlag(4) pvaropts(instlags(1/4))
pvar d_y1 d_y2 d_y3, lags(2) instlags(1/4) fod gmmstyle
pvarstable, graph
pvargranger
pvarirf, oirf mc(500) step(10) porder(d_y1 d_y2 d_y3) byoption(yrescale)
graph export "output/pvar_irf.png", width(2400) replace
pvarfevd, mc(500) step(10)

*--- 3. Markov-switching ----------------------------------------------------
use "data/clean/macro_q.dta", clear
tsset date, quarterly
gen double g = 400*D.gdp_log                     // annualised growth
mswitch ar g, ar(1/2) states(2) varswitch        // Hamilton MS-AR with switching variance
estat transition
estat duration
predict double p_rec, pr                         // filtered prob. of state 1
label var p_rec "Pr(state 1)"
tsline p_rec, title("Filtered regime probability")
graph export "output/ms_prob.png", width(2400) replace
mswitch dr g, states(2) switchvar(L.infl) varswitch   // dynamic regression alternative

*--- 4. Forecast comparison: rolling AR vs random walk, Diebold-Mariano --------
local R0 = tq(2005q1)
gen double f_ar = .
gen double f_rw = L.g
quietly summarize date
local Tend = r(max)
forvalues t = `R0'/`Tend' {
    quietly arima g if inrange(date, `t'-80, `t'-1), ar(1/2)
    quietly predict double tmp if date == `t', y
    quietly replace f_ar = tmp if date == `t'
    drop tmp
}
dmariano g f_ar f_rw if date >= `R0', crit(MSE) kernel(bartlett) maxlag(0)
* Clark-West (nested): adjusted loss differential
gen double cw = (g - f_rw)^2 - ((g - f_ar)^2 - (f_rw - f_ar)^2) if date >= `R0'
newey cw, lag(1)                                 // one-sided t-test: H1 mean > 0
