*==============================================================================
* 01_clean_source1.do
* Purpose : import and clean <SOURCE>; produce $intermediate/source1.dta
* Inputs  : $raw/source1.csv  (record checksum in README)
* Outputs : $intermediate/source1.dta, $analysis/analysis.dta (if final merge)
* Author  : <name>      Date: <YYYY-MM-DD>
*==============================================================================
capture log close clean1
log using "$logs/01_clean_source1.smcl", replace name(clean1)

*--- 1. Import (raw data are never modified) -----------------------------------
import delimited "$raw/source1.csv", clear varnames(1) encoding("utf-8")
datasignature                                   // record raw-data signature in log
di "Raw rows: " _N

*--- 2. Clean ---------------------------------------------------------------
rename *, lower
destring year, replace
replace nuts_id = strtrim(upper(nuts_id))
* Document every drop with counts
count if missing(nuts_id)
drop if missing(nuts_id)

*--- 3. Invariants ----------------------------------------------------------
isid nuts_id year                                // unique key
assert inrange(year, 1990, 2026)
assert gdp >= 0 if !missing(gdp)
misstable summarize, all

*--- 4. Labels, compress, save ----------------------------------------------
label var gdp "GDP, million EUR (current prices)"
label data "Source1 cleaned, NUTS-2 x year"
compress
save "$intermediate/source1.dta", replace

*--- 5. Merge pattern (in the final cleaning file) ---------------------------
* use "$intermediate/source1.dta", clear
* merge 1:1 nuts_id year using "$intermediate/source2.dta"
* tab _merge                                    // log merge outcome
* assert _merge != 2                            // or explain unmatched using-obs
* keep if _merge == 3
* drop _merge
* isid nuts_id year
* save "$analysis/analysis.dta", replace

log close clean1
