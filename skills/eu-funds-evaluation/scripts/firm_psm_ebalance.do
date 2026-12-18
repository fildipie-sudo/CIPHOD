*==============================================================================
* firm_psm_ebalance.do: firm-level effects of EU grants (ERDF/ESF support)
* Design: match on PRE-treatment characteristics (t0-1, t0-2), then DiD on
*   matched sample (conditional parallel trends). Kohesio/national beneficiary
*   lists merged to Orbis/AIDA balance sheets.
* Input: firm_id year treat (ever beneficiary) t0 (grant year) nace2 nuts3
*        ln_emp ln_sales ln_tfa age export lev ln_va_pw y (outcome)
*==============================================================================
version 17
clear all
set more off
global data  "data/clean/firms_panel.dta"
global out   "output"
global X     "ln_emp ln_sales ln_tfa age lev ln_va_pw"
global y     ln_emp

use "$data", clear
xtset firm_id year
gen double g_emp_pre = ln_emp - L.ln_emp     // pre-trend in outcome, used at t0-1

*--- 0. Pre-treatment cross-section for matching ---------------------------
* Assign controls a pseudo-t0 equal to the modal grant year in their cell (or
* match within grant-year cohorts: preferred, avoids time-varying confounding).
replace t0 = pseudo_t0 if treat == 0   // pseudo_t0 built beforehand per cell
preserve
keep if year == t0 - 1                  // characteristics one year before grant

*--- 1. Propensity score matching --------------------------------------------
* exact on sector x region x cohort, NN within caliper on pscore
egen cell = group(nace2 nuts2 t0)
logit treat $X g_emp_pre i.cell
predict ps, pr
psmatch2 treat, pscore(ps) neighbor(1) caliper(0.05) common noreplacement
pstest $X g_emp_pre, both graph        // standardised bias < 5-10% post-match
graph export "$out/psm_balance.png", width(2400) replace
keep if _weight < .
keep firm_id _weight _id _n1
tempfile matched
save `matched'
restore

*--- 2. Entropy balancing (alternative / preferred for balance) ----------------
preserve
keep if year == t0 - 1
ebalance treat $X, targets(2) generate(eb_w)        // mean + variance balance
keep firm_id eb_w
tempfile ebw
save `ebw'
restore

*--- 3. DiD on matched / reweighted sample --------------------------------
merge m:1 firm_id using `matched', keep(master match) gen(_mpsm)
merge m:1 firm_id using `ebw', keep(master match) nogen
gen rel  = year - t0
gen post = rel >= 0
* PSM sample
reghdfe $y i.treat#i.post [aw=_weight] if _mpsm == 3, ///
    absorb(firm_id year#nace2) vce(cluster nuts3)
* Entropy-balanced
reghdfe $y i.treat#i.post [pw=eb_w], absorb(firm_id year#nace2) vce(cluster nuts3)
* Event study on entropy-balanced sample (ref = -1)
gen relb = max(min(rel, 5), -5) + 5          // shift for factor notation
reghdfe $y ib4.relb#1.treat [pw=eb_w], absorb(firm_id year#nace2) vce(cluster nuts3)
coefplot, keep(*#1.treat) vertical yline(0) title("Firm event study (EB weights)")
graph export "$out/firm_event.png", width(2400) replace

*--- 4. Checks ---------------------------------------------------------------
* - Rosenbaum bounds on PSM sample: rbounds (continuous) / mhbounds (binary)
* - Placebo: fake t0 = t0-2 on pre-period only
* - Multiple grants: restrict to first grant; or staggered csdid at firm level:
*   csdid $y, ivar(firm_id) time(year) gvar(t0_first) notyet method(dripw)
* - Deadweight: test investment (ln_tfa) response vs grant size (leverage)
* - Survivorship: Orbis drops exiting firms; model exit as an outcome
