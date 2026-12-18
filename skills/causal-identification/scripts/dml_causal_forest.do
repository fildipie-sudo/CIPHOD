*==============================================================================
* dml_causal_forest.do: Double/Debiased ML (ddml + pystacked) and Stata 18 cate
* y outcome, d treatment (binary or continuous), $X high-dim controls, cl cluster
* Requires Python with scikit-learn for pystacked (python query to check)
*==============================================================================
version 17
clear all
set more off
use "data/clean/analysis.dta", clear
global X "x1-x50 i.nace2 i.nuts2"
set seed 20261218

*--- 0. Benchmarks: OLS and post-double-selection lasso ------------------------
reg y d $X, vce(cluster cl)
pdslasso y d ($X), cluster(cl)               // ssc install pdslasso
* Stata 16+ native alternative: dsregress y d, controls($X) vce(cluster cl)

*--- 1. Partially linear model (PLR) with stacking --------------------------
ddml init partial, kfolds(5) reps(5) fcluster(cl)   // folds by cluster
ddml E[Y|X]: pystacked y $X, type(reg) methods(ols lassocv rf gradboost)
ddml E[D|X]: pystacked d $X, type(reg) methods(ols lassocv rf gradboost)
ddml crossfit
ddml estimate, vce(cluster cl)
ddml extract, show(stweights)                     // stacking weights per learner
ddml extract, show(pystacked)                     // out-of-sample MSE by learner

*--- 2. Interactive model (binary d): ATE and ATT ----------------------------
ddml init interactive, kfolds(5) reps(5)
ddml E[Y|X,D]: pystacked y $X, type(reg) methods(ols lassocv rf gradboost)
ddml E[D|X]:   pystacked d $X, type(class) methods(logit lassocv rf gradboost)
ddml crossfit
ddml estimate, atet trim(0.01)
ddml estimate, ate trim(0.01)
ddml overlap                                      // propensity overlap plot

*--- 3. Partially linear IV --------------------------------------------------
ddml init iv, kfolds(5)
ddml E[Y|X]: pystacked y $X, type(reg)
ddml E[D|X]: pystacked d $X, type(reg)
ddml E[Z|X]: pystacked z $X, type(reg)
ddml crossfit
ddml estimate, robust

*--- 4. One-line version ------------------------------------------------------
qddml y d ($X), model(partial) kfolds(5) reps(3) robust

*--- 5. Heterogeneity: Stata 18 cate (GRF-based) ---------------------------
* cate po (y x1 x2 x3) (d), group(qgroup)       // requires Stata 18
* estat projection x1 x2                        // BLP of CATE on moderators
* estat heterogeneity                           // test for heterogeneity
* estat gatetest                                // GATES equality test
* Stata 17: estimate GRF in R (dml_causal_forest.R) via rcall, or interact d with
* pre-specified moderators in the PLR.
