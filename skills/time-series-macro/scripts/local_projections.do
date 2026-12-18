*==============================================================================
* local_projections.do: LP, LP-IV, state-dependent LP, panel LP (Jorda 2005)
* Time series: date y (log x100) shock (e.g. HF monetary surprise) x (policy var)
*              z (external instrument) state (0/1 lagged slack indicator) w controls
* Panel: id year y_it shock_it
*==============================================================================
version 17
clear all
set more off
use "data/clean/macro_q.dta", clear
tsset date, quarterly
local H = 16
local L = 4

*--- 1. Linear LP with lag augmentation (EHW SEs valid; MOPM 2021) -------------
forvalues h = 0/`H' {
    gen double dy`h' = F`h'.y - L.y              // cumulative response
}
tempname R
matrix `R' = J(`H'+1, 4, .)
forvalues h = 0/`H' {
    quietly regress dy`h' shock L(1/`L').shock L(1/`L').y L(1/`L').w, vce(robust)
    matrix `R'[`h'+1, 1] = `h', _b[shock], _b[shock] - 1.645*_se[shock], ///
                                         _b[shock] + 1.645*_se[shock]
}
preserve
clear
svmat `R'
rename (`R'1 `R'2 `R'3 `R'4) (h b lo hi)
twoway (rarea lo hi h, color(gs13)) (line b h, lcolor(navy) lwidth(medthick)), ///
    yline(0) legend(off) xtitle("Quarters") ytitle("Response of y (%)") ///
    title("LP: response to shock (90% CI)")
graph export "output/lp_linear.png", width(2400) replace
restore
* Stata 18 native: lpirf y shock, step(`H') lags(1/`L') ; irf graph

*--- 2. LP-IV: instrument policy x with external shock z --------------------
forvalues h = 0/`H' {
    quietly ivreg2 dy`h' (x = z) L(1/`L').(y x z w), robust bw(auto)
    di as txt "h=`h'  beta=" %7.3f _b[x] "  se=" %6.3f _se[x] "  KP F=" %7.2f e(widstat)
}
* Stata 18: ivlpirf y, endogenous(x = z) step(`H') lags(1/`L')
* Cumulative multiplier (Ramey-Zubairy 2018): sum y and sum x over 0..h, IV with z
gen double cy = 0
gen double cx = 0
forvalues h = 0/`H' {
    quietly replace cy = cy + F`h'.y
    quietly replace cx = cx + F`h'.x
    quietly ivreg2 cy (cx = z) L(1/`L').(y x z w), robust bw(auto)
    di as txt "h=`h'  cumulative multiplier=" %7.3f _b[cx] "  se=" %6.3f _se[cx]
}

*--- 3. State-dependent LP (state measured at t-1) -----------------------------
gen byte sA = L.state
gen byte sB = 1 - sA
forvalues h = 0/`H' {
    quietly regress dy`h' c.shock#i.sA i.sA ///
        i.sA#c.(L(1/`L').shock L(1/`L').y L(1/`L').w), vce(robust)
    quietly test 0.sA#c.shock = 1.sA#c.shock
    di as txt "h=`h'  slack=" %7.3f _b[1.sA#c.shock] "  normal=" %7.3f _b[0.sA#c.shock] ///
        "  p(equal)=" %5.3f r(p)
}
* Smooth transition: F = exp(-g*zs)/(1+exp(-g*zs)), zs standardised 7q MA of growth, g=3

*--- 4. Panel LP (regional shocks, two-way FE, Driscoll-Kraay or cluster) --------
use "data/clean/panel_regions.dta", clear
xtset id year
forvalues h = 0/5 {
    gen double dy`h' = F`h'.y_it - L.y_it
    quietly reghdfe dy`h' shock_it L(1/2).shock_it L(1/2).y_it, absorb(id year) vce(cluster id)
    di as txt "h=`h'  beta=" %7.3f _b[shock_it] "  se=" %6.3f _se[shock_it]
    * Driscoll-Kraay alternative: xtscc dy`h' shock_it L(1/2).shock_it L(1/2).y_it i.year, fe lag(`=`h'+1')
}
* Binary staggered treatment: LP-DiD (Dube et al. 2023), restrict controls to
* units not yet treated at t+h (clean controls) at each horizon.
