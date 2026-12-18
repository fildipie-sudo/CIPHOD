*==============================================================================
* staggered_did_periods.do: staggered DiD across programming periods
* Use case: regions (or municipalities) enter treatment at different dates
*   (e.g. accession cohorts 2004/2007/2013 entering less-developed status,
*   or first year of payments above a threshold). Absorbing treatment assumed.
* Input panel: nuts_id year y treat_year (first treated year; 0/. = never)
*              x1 x2 (time-invariant or pre-period covariates), nuts2 (cluster)
*==============================================================================
version 17
clear all
set more off
global data "data/clean/panel_regions.dta"
global out  "output"
global y    ln_gdppc

use "$data", clear
xtset nuts_id year

*--- 0. Cohorts --------------------------------------------------------------
* csdid convention: gvar = first treated year, 0 for never-treated
gen gvar = cond(missing(treat_year), 0, treat_year)
* Anticipation: status is known ~1-2 years before period start. Option A:
* shift gvar back by the anticipation window; Option B: csdid ... , ... with
* reference period well before; here Option A with 1 year:
* replace gvar = gvar - 1 if gvar > 0
tab gvar
gen rel = year - gvar if gvar > 0

*--- 1. Naive TWFE (benchmark only, biased with heterogeneous effects) -------
gen byte D = gvar > 0 & year >= gvar
reghdfe $y D, absorb(nuts_id year) vce(cluster nuts2)
* Goodman-Bacon decomposition (balanced panel, binary D): bacondecomp $y D, ddetail

*--- 2. Callaway & Sant'Anna (2021) --------------------------------------------
* Doubly robust, not-yet-treated as controls (more power when few never-treated)
csdid $y x1 x2, ivar(nuts_id) time(year) gvar(gvar) method(dripw) notyet ///
    cluster(nuts2) long2
estat simple                          // overall ATT
estat group                           // by cohort (e.g. accession wave)
estat calendar                        // by year (crisis heterogeneity)
estat event, window(-6 8) estore(cs_event)
csdid_plot, title("Callaway-Sant'Anna event study")
graph export "$out/cs_event.png", width(2400) replace

*--- 3. Sun & Abraham (2021) interaction-weighted -------------------------------
* Relative-time dummies, omit rel = -1; bin the tails
forvalues k = 6(-1)2 {
    gen byte F`k' = rel == -`k'
}
replace F6 = 1 if rel < -6 & !missing(rel)
forvalues k = 0/8 {
    gen byte L`k' = rel == `k'
}
replace L8 = 1 if rel > 8 & !missing(rel)
gen byte never = gvar == 0
* treat_year must be missing for never-treated in cohort()
gen cohort = treat_year
eventstudyinteract $y F6 F5 F4 F3 F2 L0-L8, cohort(cohort) control_cohort(never) ///
    absorb(i.nuts_id i.year) vce(cluster nuts2)
matrix b_sa = e(b_iw)
matrix V_sa = e(V_iw)
coefplot matrix(b_sa), v(V_sa) vertical yline(0) xline(5.5) ///
    title("Sun-Abraham IW estimates")
graph export "$out/sa_event.png", width(2400) replace

*--- 4. Pre-trend sensitivity: Rambachan & Roth (2023) HonestDiD -------------
* Use the CS event study. Check coefficient positions first:
estimates restore cs_event
matrix list e(b)
* Example: if e(b) = [Pre_avg Post_avg Tm6 ... Tm2 Tp0 ... Tp8] then pre = 3/7,
* post = 8/16. Adjust indices to your window.
honestdid, pre(3/7) post(8/16) mvec(0.5(0.5)2) coefplot
graph export "$out/honestdid_rm.png", width(2400) replace
* Smoothness restriction (Delta^SD) alternative:
honestdid, pre(3/7) post(8/16) delta(sd) mvec(0(0.01)0.05)

*--- 5. Robustness ----------------------------------------------------------
* never-treated only as controls
csdid $y x1 x2, ivar(nuts_id) time(year) gvar(gvar) method(dripw) cluster(nuts2)
estat simple
* Unconditional parallel trends
csdid $y, ivar(nuts_id) time(year) gvar(gvar) notyet cluster(nuts2)
estat simple
* Few clusters: wild cluster bootstrap on a TWFE event-study analogue
* reghdfe $y F6-F2 L0-L8, absorb(nuts_id year) cluster(nuts2)
* boottest L0, reps(9999) weight(webb)
