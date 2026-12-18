*==============================================================================
* 02_main_figures.do
* Purpose : publication figures (event study, coefficient plot, binscatter)
* Inputs  : $analysis/analysis.dta, $est/*.ster
* Outputs : $figures/fig*.eps + .png
* Style   : grstyle set in 00_setup.do (do not restyle per graph)
*==============================================================================
capture log close figs
log using "$logs/03_main_figures.smcl", replace name(figs)

* Helper: export every figure in both formats
capture program drop export2
program define export2
    args name
    graph export "$figures/`name'.eps", replace fontface("Times")
    graph export "$figures/`name'.png", replace width(2400)
end

use "$analysis/analysis.dta", clear

*--- 1. Event study (relative-time dummies, ref = -1) ----------------------
gen relb = max(min(rel, 5), -5) + 5 if !missing(rel)    // shift to non-negative
replace relb = 4 if missing(relb)                       // never-treated -> reference
reghdfe y ib4.relb, absorb(nuts_id year) vce(cluster nuts2)
coefplot, keep(*.relb) vertical omitted baselevels ///
    rename(0.relb = "≤-5" 1.relb = "-4" 2.relb = "-3" 3.relb = "-2" 4.relb = "-1" ///
           5.relb = "0" 6.relb = "1" 7.relb = "2" 8.relb = "3" 9.relb = "4" 10.relb = "≥5") ///
    yline(0, lcolor(gs8)) xline(5.5, lpattern(dash) lcolor(gs8)) ///
    ciopts(recast(rcap)) msymbol(O) ///
    xtitle("Years relative to treatment") ytitle("Effect on y (log points)") ///
    xsize(6.5) ysize(4) name(fig1, replace)
export2 fig1_event

*--- 2. Coefficient plot across stored specifications ----------------------
estimates use "$est/m1"
eststo m1
estimates use "$est/m2"
eststo m2
coefplot (m1, label("Baseline")) (m2, label("With controls")), ///
    keep(treat) xline(0) ciopts(recast(rcap)) ///
    xtitle("Coefficient on treatment (95% CI)") xsize(6.5) ysize(3) name(fig2, replace)
export2 fig2_coefs

*--- 3. Binned scatter with controls/FE ----------------------------------------
binscatter y x, controls($controls) absorb(year) nquantiles(20) ///
    xtitle("x") ytitle("y (residualised)") xsize(6.5) ysize(4) name(fig3, replace)
export2 fig3_binscatter

graph close _all
log close figs
