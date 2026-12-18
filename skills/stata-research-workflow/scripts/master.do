*==============================================================================
* master.do: __PROJECT__
* Runs the full pipeline: raw data -> analysis data -> tables & figures.
* Usage: set the root for your user below, then `do master.do` in a fresh session.
*==============================================================================
version 17
clear all
set more off
set varabbrev off
set linesize 120
set maxvar 10000
set seed 20261218
set sortseed 20261218
capture log close _all
macro drop _all

*--- 1. Root path (auto-detect by user / machine) ------------------------------
if "`c(username)'" == "author1" {
    global root "C:/Users/author1/Dropbox/__PROJECT__"
}
else if "`c(username)'" == "author2" {
    global root "/Users/author2/projects/__PROJECT__"
}
else {
    global root "`c(pwd)'"        // fallback: run from project root
}
capture confirm file "$root/master.do"
if _rc {
    di as err "Root not found: $root. Edit section 1 of master.do."
    exit 601
}

*--- 2. Paths ------------------------------------------------------------------
global code         "$root/code"
global raw          "$root/data/raw"
global intermediate "$root/data/intermediate"
global analysis     "$root/data/analysis"
global tables       "$root/output/tables"
global figures      "$root/output/figures"
global est          "$root/output/estimates"
global logs         "$root/output/logs"

*--- 3. Run switches -----------------------------------------------------------
global install_ado   0     // 1 = (re)install pinned packages into $root/ado
global run_clean     1
global run_desc      1
global run_estim     1
global run_robust    1

*--- 4. Master log + environment record ------------------------------------
local stamp = subinstr("`c(current_date)'", " ", "", .)
log using "$logs/master_`stamp'.smcl", replace name(master)
di "Project: __PROJECT__ | User: `c(username)' | Stata `c(stata_version)' `c(edition_real)'"
di "OS: `c(os)' `c(osdtl)' | Date: `c(current_date)' `c(current_time)'"
timer clear
timer on 1

*--- 5. Setup (project-local ado, graph style) ------------------------------
do "$code/00_setup.do"

*--- 6. Pipeline ---------------------------------------------------------------
* Helper: run every do-file in a stage folder, in alphabetical order (01_, 02_, ...)
capture program drop run_stage
program define run_stage
    args stage
    local files : dir "$code/`stage'" files "*.do"
    local files : list sort files
    foreach f of local files {
        di as txt _n "{hline 70}" _n "Running `stage'/`f'" _n "{hline 70}"
        do "$code/`stage'/`f'"
    }
end

if $run_clean  run_stage 01_clean
if $run_desc   run_stage 02_descriptives
if $run_estim  run_stage 03_estimation
if $run_robust run_stage 04_robustness

*--- 7. Wrap-up ----------------------------------------------------------------
timer off 1
quietly timer list 1
di as res "Total runtime: " %9.1f r(t1)/60 " minutes"
graph close _all
log close master
