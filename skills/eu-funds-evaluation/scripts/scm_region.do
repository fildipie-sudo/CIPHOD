*==============================================================================
* scm_region.do: Synthetic Control for a single treated region or country
* Typical cases: a region losing/gaining status (Barone et al. 2016), a single
*   large OP, accession of one member state. Small donor pools are the norm.
* Input panel: unit_id year y + predictors; treated unit id in $tr, event $T0
*==============================================================================
version 17
clear all
set more off
global data "data/clean/panel_regions.dta"
global out  "output"
global tr   17            // treated unit id
global T0   2000          // first treated year
global y    ln_gdppc

use "$data", clear
tsset unit_id year

*--- 0. Donor pool -----------------------------------------------------------
* Keep units: (i) not treated by the same policy in the window, (ii) no major
* shocks (NUTS breaks, other place-based programmes), (iii) similar structure.
* Excluding direct neighbours of the treated unit limits spillover contamination.
drop if neighbour_of_tr == 1 & unit_id != $tr
drop if other_treated == 1 & unit_id != $tr

*--- 1. Baseline SCM -------------------------------------------------------
local pre_end = $T0 - 1
synth $y $y(1995) $y(1997) $y(`pre_end') inv_rate(1995(1)`pre_end') ///
    emp_agr(1995(1)`pre_end') edu_tert(1995(1)`pre_end'), ///
    trunit($tr) trperiod($T0) nested allopt keep("$out/scm_main") replace fig
graph export "$out/scm_main.png", width(2400) replace
matrix W = e(W_weights)
matrix list W                           // report donor weights (sparse is normal)

*--- 2. Inference: in-space placebos + post/pre RMSPE ratio ---------------
synth_runner $y $y(1995) $y(1997) $y(`pre_end') inv_rate emp_agr edu_tert, ///
    trunit($tr) trperiod($T0) gen_vars
effect_graphs, trlinediff(-1)
pval_graphs
di "Rank-based p-value (post/pre RMSPE): " e(pval_joint_post_std)
* Discard placebos with pre-RMSPE > 5x treated pre-RMSPE (Abadie et al. 2010)

*--- 3. In-time placebo (fake treatment date in the pre-period) -------------
local fake = $T0 - 5
local fake_end = `fake' - 1
synth $y $y(1990) $y(`fake_end') inv_rate emp_agr, trunit($tr) trperiod(`fake') fig

*--- 4. Leave-one-out donors (robustness to influential donors) --------------
use "$out/scm_main", clear
* list donors with positive weight; rerun synth dropping each in turn
* foreach d of local donors { preserve; drop if unit_id==`d'; synth ...; restore }

*--- 5. Notes -------------------------------------------------------------
* - With poor pre-fit or donor pools < ~10, use augmented SCM (R: augsynth,
*   Ben-Michael et al. 2021) or SDID (Stata: sdid, Arkhangelsky et al. 2021).
*   sdid $y unit_id year D, vce(placebo) reps(500) seed(1) graph
* - Multiple treated units at different dates: staggered SCM (augsynth multisynth)
*   or use staggered_did_periods.do.
