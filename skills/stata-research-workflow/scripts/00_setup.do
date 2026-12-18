*==============================================================================
* 00_setup.do: project-local packages, graph style, shared globals
* Called by master.do. Requires $root.
*==============================================================================

*--- 1. Project-local ado library (isolates from personal ado folders) ----------
capture mkdir "$root/ado"
capture mkdir "$root/ado/plus"
sysdir set PLUS     "$root/ado/plus"
sysdir set PERSONAL "$root/code/programs"
* Remove user-specific paths so only BASE, SITE, project PLUS/PERSONAL are used
capture adopath - OLDPLACE
net set ado PLUS

local ssc_pkgs "estout outreg2 reghdfe ftools grstyle palettes colrspace coefplot binscatter gtools"
if $install_ado {
    foreach p of local ssc_pkgs {
        ssc install `p', replace
    }
    * net installs (pin by URL / commit where possible):
    * net install honestdid, from("https://raw.githubusercontent.com/mcaceresb/stata-honestdid/main") replace
    capture noisily ftools, compile
    capture noisily reghdfe, compile
}
* Verify availability (fails early if a package is missing)
foreach p of local ssc_pkgs {
    capture which `p'
    if _rc & !inlist("`p'", "palettes", "colrspace", "ftools") {
        di as err "Package `p' not found. Set global install_ado = 1 in master.do."
        exit 199
    }
}
adopath

*--- 2. Graph style (grstyle) ------------------------------------------------
set scheme s2color
grstyle clear
grstyle init
grstyle set plain, horizontal grid dotted
grstyle set legend 6, nobox
grstyle set color cblind
grstyle set symbol
grstyle set lpattern
grstyle set size 10pt: heading
grstyle set size 9pt: subheading axis_title
grstyle set size 8pt: tick_label key_label
grstyle set linewidth thin: axisline tick major_grid
graph set eps fontface "Times"
graph set window fontface "Times New Roman"

*--- 3. Shared globals for specifications -----------------------------------
global controls  ""                 // e.g. "ln_pop ln_area pre_growth"
global fe        ""                 // e.g. "nuts_id year"
global clustvar  ""                 // e.g. "nuts2"
global stars     "star(* 0.10 ** 0.05 *** 0.01)"
global tabopts   "booktabs fragment label nonotes b(3) se(3) $stars"
