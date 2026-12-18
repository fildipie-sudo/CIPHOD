*==============================================================================
* rd_toolkit.do: sharp / fuzzy / geographic RD with full validity battery
* y outcome, x running variable, c cutoff (scalar), d actual treatment (fuzzy)
* z1-z3 predetermined covariates, cl cluster; geo: dist (signed km), seg, lat lon
*==============================================================================
version 17
clear all
set more off
use "data/clean/rd.dta", clear
local c = 0
global Z "z1 z2 z3"

*--- 1. Plot + density --------------------------------------------------------
rdplot y x, c(`c') binselect(qsmv) p(1) kernel(triangular)
graph export "output/rdplot.png", width(2400) replace
rddensity x, c(`c') plot
graph export "output/rddensity.png", width(2400) replace

*--- 2. Sharp RD ------------------------------------------------------------
eststo clear
eststo s1: rdrobust y x, c(`c') p(1) kernel(triangular) bwselect(mserd) vce(cluster cl)
eststo s2: rdrobust y x, c(`c') p(1) bwselect(cerrd) vce(cluster cl)       // coverage-optimal
eststo s3: rdrobust y x, c(`c') p(1) bwselect(msetwo) vce(cluster cl)      // side-specific h
eststo s4: rdrobust y x, c(`c') p(1) covs($Z) bwselect(mserd) vce(cluster cl)
* Discrete running variable: add masspoints(adjust) (default check)

*--- 3. Fuzzy RD ------------------------------------------------------------
rdrobust d x, c(`c') p(1) bwselect(mserd)              // first-stage jump
eststo f1: rdrobust y x, c(`c') fuzzy(d) p(1) bwselect(mserd) vce(cluster cl)

*--- 4. Covariate balance ---------------------------------------------------
foreach v of global Z {
    quietly rdrobust `v' x, c(`c') p(1) bwselect(mserd)
    di as txt %-10s "`v'" " tau = " %8.4f e(tau_cl) "  robust p = " %5.3f e(pv_rb)
}

*--- 5. Bandwidth sensitivity, donut, placebo cutoffs -----------------------
quietly rdrobust y x, c(`c') p(1) bwselect(mserd)
local h = e(h_l)
matrix R = J(7, 4, .)
local i = 0
foreach m in 0.5 0.75 1 1.25 1.5 1.75 2 {
    local ++i
    quietly rdrobust y x, c(`c') p(1) h(`=`h'*`m'')
    matrix R[`i',1] = `h'*`m', e(tau_cl), e(ci_l_rb), e(ci_r_rb)
}
matrix colnames R = h tau ci_l ci_r
svmat R, names(col)
twoway (rcap ci_l ci_r h) (scatter tau h), yline(0) legend(off) ///
    xtitle("Bandwidth") ytitle("RD estimate (robust 95% CI)")
graph export "output/rd_bw_sensitivity.png", width(2400) replace
drop h tau ci_l ci_r
rdrobust y x if abs(x - `c') > 0.05*`h', c(`c') p(1) bwselect(mserd)   // donut
quietly summarize x if x < `c', detail
rdrobust y x if x < `c', c(`r(p50)')                                   // placebo left
quietly summarize x if x >= `c', detail
rdrobust y x if x >= `c', c(`r(p50)')                                  // placebo right

*--- 6. Local randomization ---------------------------------------------------
rdwinselect x $Z, c(`c') wmin(0.05) wstep(0.05) nwindows(20) seed(1)
* plug selected window:
rdrandinf y x, c(`c') wl(-0.2) wr(0.2) reps(2000) seed(1)

*--- 7. Geographic RD (signed distance to border, segment FE) -----------------
* treated side: dist >= 0. Local linear in distance within bandwidth, segment FE.
tab seg, gen(segd_)
local K = r(r)
rdrobust y dist, c(0) p(1) covs(segd_2-segd_`K') bwselect(mserd) vce(cluster seg)
* Parametric analogue (Dell 2010) with lat/lon polynomial:
reghdfe y i.treated c.lat##c.lon c.lat#c.lat c.lon#c.lon if abs(dist) < 50, ///
    absorb(seg) vce(cluster seg)

*--- 8. Power, multi-cutoff, kink -------------------------------------------
rdpower y x, c(`c') tau(0.1)
* rdmc y x, c(cutoffvar)                          // multiple cutoffs
* rdrobust y x, c(`c') deriv(1)                   // regression kink

esttab s1 s2 s3 s4 f1 using "output/rd_main.tex", replace booktabs b(3) se(3) ///
    star(* 0.10 ** 0.05 *** 0.01) mtitles("MSE" "CER" "MSE-two" "Covs" "Fuzzy") ///
    stats(N h_l h_r N_h_l N_h_r, fmt(%9.0fc 3 3 %9.0fc %9.0fc) ///
    labels("Obs." "h left" "h right" "Eff. N left" "Eff. N right"))
