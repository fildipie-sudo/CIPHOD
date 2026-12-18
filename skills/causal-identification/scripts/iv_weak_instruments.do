*==============================================================================
* iv_weak_instruments.do: 2SLS with full weak-instrument battery
* y outcome, x endogenous, z1 z2 instruments, $W controls, cl cluster, fe FE
*==============================================================================
version 17
clear all
set more off
use "data/clean/analysis.dta", clear
global W "w1 w2 w3"

*--- 1. OLS, first stage, reduced form ----------------------------------------
eststo clear
eststo ols: reghdfe y x $W, absorb(fe) vce(cluster cl)
eststo fs:  reghdfe x z1 $W, absorb(fe) vce(cluster cl)
test z1
estadd scalar F_fs = r(F)
eststo rf:  reghdfe y z1 $W, absorb(fe) vce(cluster cl)

*--- 2. 2SLS (just identified) with diagnostics --------------------------------
* ivreg2 prints: KP rk LM (underid), Cragg-Donald & KP Wald F, Stock-Yogo CVs,
* AR test, endogeneity test (endog()).
ivreg2 y (x = z1) $W i.fe, cluster(cl) first ffirst endog(x) small
* With high-dimensional FE:
eststo iv: ivreghdfe y (x = z1) $W, absorb(fe) cluster(cl) first
estadd scalar KP_F = e(widstat)

*--- 3. Montiel Olea-Pflueger effective F (after ivreg2, robust/cluster) ------
ivreg2 y (x = z1) $W i.fe, cluster(cl)
weakivtest, level(0.05)                  // compare F_eff with tau=10% CV

*--- 4. Weak-IV robust inference --------------------------------------------
* Anderson-Rubin / CLR / K tests and confidence sets
ivreg2 y (x = z1) $W i.fe, cluster(cl)
weakiv, level(95) gridpoints(200)
* Wild cluster bootstrap AR (few clusters)
boottest, ar reps(9999) weight(webb) seed(42)
* tF adjustment (Lee et al. 2022): if first-stage F < 104.7, inflate critical
* value. Look up c(F) from the paper's table or use R ivDiag::ivDiag(). Example:
* scalar F = e(widstat); if F < 104.7 di "Use tF critical value for F = " F

*--- 5. Over-identified: LIML, JIVE/UJIVE, Hansen J ----------------------------
eststo iv2:  ivreg2 y (x = z1 z2) $W i.fe, cluster(cl)         // reports Hansen J
eststo liml: ivreg2 y (x = z1 z2) $W i.fe, cluster(cl) liml
eststo ujive: jive y (x = z1 z2) $W, ujive1 robust
* Many instruments (e.g. judge dummies): leave-one-out instrument
* bysort judge: egen double sum_x = total(x)
* bysort judge: gen double z_loo = (sum_x - x)/(_N - 1)

*--- 6. Plausibly exogenous bounds (Conley-Hansen-Rossi 2012) -----------------
* ssc install plausexog
plausexog uci y $W (x = z1), gmin(-0.05) gmax(0.05) level(.95) vce(robust)

*--- 7. Table --------------------------------------------------------------------
esttab ols fs rf iv iv2 liml using "output/iv_main.tex", replace booktabs ///
    keep(x z1) b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    mtitles("OLS" "First stage" "Reduced form" "2SLS" "2SLS overid" "LIML") ///
    stats(N F_fs KP_F jp, fmt(%9.0fc 2 2 3) ///
    labels("Observations" "First-stage F" "Kleibergen-Paap F" "Hansen J p-value"))
