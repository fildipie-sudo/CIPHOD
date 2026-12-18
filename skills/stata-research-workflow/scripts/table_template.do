*==============================================================================
* 01_main_tables.do
* Purpose : main regression table (LaTeX booktabs fragment) + in-text numbers
* Inputs  : $analysis/analysis.dta
* Outputs : $tables/main.tex, $tables/main_or2.tex, $tables/numbers.tex, $est/*.ster
*==============================================================================
capture log close tables
log using "$logs/03_main_tables.smcl", replace name(tables)
use "$analysis/analysis.dta", clear

*--- 1. Estimate, store, enrich ---------------------------------------------
eststo clear
local i = 0
foreach spec in "" "$controls" {
    local ++i
    eststo m`i': reghdfe y treat `spec', absorb(nuts_id year) vce(cluster nuts2)
    quietly summarize y if e(sample)
    estadd scalar ymean = r(mean)    : m`i'
    estadd local  clust "NUTS-2"     : m`i'
    estadd local  fe_u  "Yes"        : m`i'
    estadd local  fe_t  "Yes"        : m`i'
    estadd local  ctrl  = cond("`spec'" == "", "No", "Yes") : m`i'
    estimates save "$est/m`i'", replace
}
* IV column with first-stage F
eststo m3: ivreghdfe y (treat = z) $controls, absorb(nuts_id year) cluster(nuts2)
quietly summarize y if e(sample)
estadd scalar ymean = r(mean)     : m3
estadd scalar F     = e(widstat)  : m3          // report KP F in the F row for IV
estadd local  clust "NUTS-2"      : m3
estadd local  fe_u  "Yes"         : m3
estadd local  fe_t  "Yes"         : m3
estadd local  ctrl  "Yes"         : m3
estimates save "$est/m3", replace

*--- 2. esttab booktabs fragment -------------------------------------------
esttab m1 m2 m3 using "$tables/main.tex", replace $tabopts ///
    keep(treat) coeflabels(treat "Treatment") ///
    mgroups("OLS" "2SLS", pattern(1 0 1) ///
        prefix(\multicolumn{@span}{c}{) suffix(}) span erepeat(\cmidrule(lr){@span})) ///
    nomtitles ///
    stats(N r2 F N_clust clust fe_u fe_t ctrl ymean, ///
        fmt(%9.0fc 3 2 %9.0fc 0 0 0 0 3) ///
        labels("Observations" "R$^2$" "F-statistic" "Clusters" "Cluster level" ///
               "Region FE" "Year FE" "Controls" "Mean dep. var."))
* Console preview
esttab m1 m2 m3, keep(treat) $stars b(3) se(3) stats(N r2 F N_clust ymean)

*--- 3. outreg2 alternative (quick) ----------------------------------------
estimates restore m2
outreg2 using "$tables/main_or2.tex", replace tex(frag pretty) label dec(3) ///
    keep(treat) nocons addstat("F-statistic", e(F), "Clusters", e(N_clust)) ///
    addtext(Region FE, Yes, Year FE, Yes, Cluster level, NUTS-2)

*--- 4. In-text numbers as LaTeX macros (no hard-coded numbers in paper) ------
estimates restore m2
local b  : di %5.3f _b[treat]
local se : di %5.3f _se[treat]
file open fh using "$tables/numbers.tex", write replace
file write fh "\newcommand{\mainEffect}{`=strtrim("`b'")'}" _n
file write fh "\newcommand{\mainSE}{`=strtrim("`se'")'}" _n
file write fh "\newcommand{\mainN}{`: di %9.0fc e(N)'}" _n
file close fh

log close tables
