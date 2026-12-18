*==============================================================================
* var_svar_vecm.do: VAR / SVAR pipeline with IRF, FEVD, historical decomposition
* Monetary example (quarterly): gdp (log x100), infl, rate, spread
* Cholesky ordering: slow (gdp infl) -> policy (rate) -> fast (spread)
*==============================================================================
version 17
clear all
set more off
use "data/clean/macro_q.dta", clear
tsset date, quarterly
global Y "gdp infl rate spread"
gen byte covid = inrange(date, tq(2020q1), tq(2021q2))

*--- 1. Lag selection, estimation, diagnostics ---------------------------------
varsoc $Y, maxlag(8) exog(covid)
var $Y, lags(1/4) exog(covid)
varstable, graph                                 // roots inside unit circle
varlmar, mlag(8)                                 // residual autocorrelation
varnorm, jbera
vargranger                                       // Granger causality Wald tests
* Toda-Yamamoto (I(1) vars, d_max = 1): VAR(p+1), test only first p lags
var $Y, lags(1/5) exog(covid)
test [gdp]L.rate [gdp]L2.rate [gdp]L3.rate [gdp]L4.rate

*--- 2. Recursive identification (Cholesky) -------------------------------------
var $Y, lags(1/4) exog(covid)
irf create chol, step(20) bs reps(1000) set("output/irfs", replace) order($Y)
irf graph oirf, impulse(rate) response($Y) level(68) byopts(yrescale)
graph export "output/irf_chol_rate.png", width(2400) replace
irf table fevd, impulse($Y) response(gdp) step(20) noci
* Ordering robustness: rate last
irf create chol_alt, step(20) order(gdp infl spread rate)
irf ograph (chol rate gdp oirf) (chol_alt rate gdp oirf)

*--- 3. Short-run AB SVAR (non-recursive) --------------------------------------
* A*u = B*e ; missing (.) = free. Example: spread reacts to all; rate excludes spread
matrix A = (1,0,0,0 \ .,1,0,0 \ .,.,1,0 \ .,.,.,1)
matrix B = (.,0,0,0 \ 0,.,0,0 \ 0,0,.,0 \ 0,0,0,.)
svar $Y, lags(1/4) aeq(A) beq(B) exog(covid)
irf create svar_ab, step(20) set("output/irfs") replace
irf graph sirf, impulse(rate) response(gdp infl)

*--- 4. Long-run (Blanchard-Quah) on [D.gdp unemp] ---------------------------
matrix C = (.,0 \ .,.)                           // demand shock: no LR effect on output
svar D.gdp unemp, lags(1/4) lreq(C)
irf create bq, step(40) set("output/irfs") replace
irf graph sirf, impulse(D.gdp unemp) response(D.gdp) // cumulate for level effect: irf graph csirf

*--- 5. Historical decomposition (manual, from Cholesky SVAR) ---------------
* Structural shocks e_t = B^-1 u_t (here A=I, B=chol(Sigma)); contributions via MA weights
quietly var $Y, lags(1/4) exog(covid)
matrix Sig = e(Sigma)
matrix P = cholesky(Sig)
local k : word count $Y
local i = 0
foreach v of global Y {
    local ++i
    predict double u`i' if e(sample), equation(`v') residuals
}
mkmat u1-u`k' if e(sample), matrix(U)
matrix E = U * inv(P)'                            // structural shocks T x k
svmat double E, names(eps)
* Structural MA coefficients Theta_s from irf table sirf (export with irf table, then
* convolution): contribution_j(t) = sum_{s=0}^{t-1} Theta_s[.,j] * eps_j(t-s).
* For a ready implementation use R svars::hd() (see macro_ts_toolkit.R section 6).

*--- 6. VECM IRFs (if cointegrated, see univariate_unitroot_coint.do) --------
vec gdp infl rate, lags(2) rank(1) trend(constant)
irf create vecm, step(40) set("output/irfs") replace
irf graph oirf, impulse(rate) response(gdp)      // permanent effects possible
