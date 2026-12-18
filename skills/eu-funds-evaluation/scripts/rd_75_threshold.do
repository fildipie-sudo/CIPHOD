*==============================================================================
* rd_75_threshold.do: RD at the 75% GDP-p.c. (PPS) Cohesion Policy threshold
* Input : one row per NUTS-2 region x programming period
*   nuts_id period gdppc_ref_pct (vintage, % of EU avg) treated (official status)
*   growth (avg annual GDP p.c. growth over period), fund_pc (EUR p.c. p.a.)
*   pre_growth pre_emp pop_dens (pre-period covariates), special (dummy), country
* Edit the globals, then run top to bottom.
*==============================================================================
version 17
clear all
set more off
global data  "data/clean/rd_regions.dta"
global out   "output"
global y     growth
global covs  "pre_growth pre_emp pop_dens"

use "$data", clear
gen double x    = gdppc_ref_pct - 75          // centred running variable
gen byte   elig = x < 0
label var x "GDP p.c. (PPS) % of EU avg minus 75"

*--- 0. Sample: drop special regimes (rerun with them as robustness) ---------
drop if special == 1
tab elig treated, missing                       // check compliance; off-diagonal => fuzzy

*--- 1. Visual evidence --------------------------------------------------------
rdplot $y x, c(0) p(1) binselect(esmv) kernel(triangular) ///
    graph_options(xtitle("GDP p.c. relative to 75% threshold (pp)") ///
    ytitle("Avg. annual GDP p.c. growth") legend(off))
graph export "$out/rdplot_growth.png", width(2400) replace

*--- 2. Manipulation test (Cattaneo-Jansson-Ma) -----------------------------
rddensity x, c(0) plot
graph export "$out/rddensity.png", width(2400) replace

*--- 3. Main estimates: sharp ITT and fuzzy LATE ------------------------------
* Sharp (ITT on eligibility). Note: rdrobust treats units with x >= c as
* "treated", so eligibility (x<0) yields a NEGATIVE-signed jump: flip sign.
gen double negx = -x
eststo clear
eststo itt:  rdrobust $y negx, c(0) p(1) kernel(triangular) bwselect(mserd) vce(cluster country)
eststo itt_c: rdrobust $y negx, c(0) p(1) covs($covs) bwselect(mserd) vce(cluster country)
* Fuzzy (LATE: effect of actual status)
eststo late: rdrobust $y negx, c(0) fuzzy(treated) p(1) bwselect(mserd) vce(cluster country)
* Fuzzy with continuous treatment: effect per EUR 100 p.c. p.a.
gen double fund100 = fund_pc/100
eststo late_eur: rdrobust $y negx, c(0) fuzzy(fund100) p(1) bwselect(mserd) vce(cluster country)
* Report robust bias-corrected CI ("Robust" row) and effective N each side.

*--- 4. Validity: covariate balance and placebo outcomes ---------------------
foreach v of global covs {
    rdrobust `v' negx, c(0) p(1) bwselect(mserd)
}

*--- 5. Robustness -------------------------------------------------------------
* 5a. Bandwidth grid (0.5x to 2x MSE-optimal)
quietly rdrobust $y negx, c(0) p(1) bwselect(mserd)
local h0 = e(h_l)
foreach m in 0.5 0.75 1 1.25 1.5 2 {
    local hh = `h0'*`m'
    quietly rdrobust $y negx, c(0) p(1) h(`hh')
    di as txt "h = " %5.2f `hh' "  tau = " %7.4f e(tau_cl) "  robust p = " %5.3f e(pv_rb)
}
* 5b. Donut: exclude regions within 1pp of the cutoff
rdrobust $y negx if abs(x) > 1, c(0) p(1) bwselect(mserd)
* 5c. Quadratic local polynomial and uniform kernel
rdrobust $y negx, c(0) p(2) bwselect(mserd)
rdrobust $y negx, c(0) p(1) kernel(uniform) bwselect(mserd)
* 5d. Placebo cutoffs (within each side only)
foreach pc in -10 -5 5 10 {
    if `pc' < 0 quietly rdrobust $y negx if negx < 0, c(`pc')
    else        quietly rdrobust $y negx if negx > 0, c(`pc')
    di as txt "placebo c = `pc'  tau = " %7.4f e(tau_cl) "  robust p = " %5.3f e(pv_rb)
}
* 5e. Local randomisation inference in a narrow window
rdrandinf $y negx, c(0) wl(-2) wr(2) reps(1000) seed(12345)

*--- 6. Pooling periods: multi-cutoff RD ---------------------------------------
* If running variable is not normalised per period, use rdmc with period cutoffs:
* rdmc $y gdppc_ref_pct, c(cutoff_var)  // cutoff_var = 75 in each period's metric
* Otherwise pool normalised x and add period FE via covs():
tab period, gen(per_)
rdrobust $y negx, c(0) p(1) covs(per_2-per_`r(r)') vce(cluster nuts_id)

*--- 7. Export ---------------------------------------------------------------
esttab itt itt_c late late_eur using "$out/rd_main.tex", replace booktabs ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    mtitles("ITT" "ITT+covs" "LATE status" "LATE per EUR100") ///
    stats(N h_l N_h_l N_h_r, fmt(%9.0fc 2 %9.0fc %9.0fc) ///
    labels("Obs." "Bandwidth" "Eff. N left" "Eff. N right"))
