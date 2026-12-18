*==============================================================================
* did_staggered.do: heterogeneity-robust staggered DiD battery
* Panel: id year y gvar (first treated year, 0 = never) x1 x2 (pre-period) cl
*==============================================================================
version 17
clear all
set more off
use "data/clean/panel.dta", clear
xtset id year
global y  y
global X  "x1 x2"
local  W  = 5            // leads/lags shown

gen byte D   = gvar > 0 & year >= gvar
gen      rel = year - gvar if gvar > 0
gen      first_treat = gvar if gvar > 0      // missing for never-treated
gen byte never = gvar == 0

*--- 0. Diagnose TWFE -------------------------------------------------------
reghdfe $y D, absorb(id year) vce(cluster cl)
twowayfeweights $y id year D, type(feTR)       // share of negative weights
* bacondecomp $y D, ddetail                    // balanced panel only

*--- 1. Callaway-Sant'Anna --------------------------------------------------
csdid $y $X, ivar(id) time(year) gvar(gvar) notyet method(dripw) cluster(cl) long2
estat simple
estat group
estat event, window(-`W' `W') estore(cs)
csdid_plot
graph export "output/es_cs.png", width(2400) replace

*--- 2. Sun-Abraham ---------------------------------------------------------
forvalues k = `W'(-1)2 {
    gen byte F`k' = rel == -`k'
}
replace F`W' = 1 if rel < -`W' & !missing(rel)
forvalues k = 0/`W' {
    gen byte L`k' = rel == `k'
}
replace L`W' = 1 if rel > `W' & !missing(rel)
eventstudyinteract $y F`W'-F2 L0-L`W', cohort(first_treat) control_cohort(never) ///
    absorb(i.id i.year) vce(cluster cl)
matrix b_sa = e(b_iw)
matrix V_sa = e(V_iw)

*--- 3. Borusyak-Jaravel-Spiess imputation ---------------------------------
did_imputation $y id year first_treat, horizons(0/`W') pretrends(`W') ///
    autosample minn(0) cluster(cl)
estimates store bjs
event_plot bjs, default_look graph_opt(title("BJS imputation"))

*--- 4. Gardner two-stage ---------------------------------------------------
did2s $y, first_stage(i.id i.year) second_stage(F`W'-F2 L0-L`W') ///
    treatment(D) cluster(cl)
estimates store g2s

*--- 5. de Chaisemartin-D'Haultfoeuille (also non-absorbing / continuous) ----
did_multiplegt_dyn $y id year D, effects(`W') placebo(`=`W'-1') cluster(cl)

*--- 6. Combined event-study figure ----------------------------------------
event_plot bjs b_sa#V_sa g2s, stub_lag(tau# L# L#) stub_lead(pre# F# F#) ///
    plottype(scatter) ciplottype(rcap) together perturb(-0.2(0.2)0.2) ///
    graph_opt(xtitle("Periods since treatment") ytitle("ATT") ///
    legend(order(1 "BJS" 3 "Sun-Abraham" 5 "Gardner") rows(1)))
graph export "output/es_compare.png", width(2400) replace

*--- 7. HonestDiD on CS event study ----------------------------------------
estimates restore cs
matrix list e(b)              // check positions: Pre_avg Post_avg Tm.. Tp..
* with window(-5 5) & long2: pre = 3/6 (Tm5..Tm2), post = 7/12 (Tp0..Tp5)
honestdid, pre(3/6) post(7/12) mvec(0.5(0.5)2) coefplot      // relative magnitudes
honestdid, pre(3/6) post(7/12) delta(sd) mvec(0(0.005)0.02)  // smoothness
* pre-test power: ssc install pretrends; pretrends power 0.5, pre(..) post(..)

*--- 8. Few clusters: wild bootstrap on stacked/TWFE event-study analogue ----
reghdfe $y F`W'-F2 L0-L`W', absorb(id year) cluster(cl)
boottest L0, reps(9999) weight(webb) seed(42) nograph
