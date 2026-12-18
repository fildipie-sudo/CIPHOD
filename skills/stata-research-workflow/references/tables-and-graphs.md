# Publication Tables and Graphs in STATA

## Contents
- Estimates store, restore, save
- esttab booktabs recipe
- Statistics rows: N, R², F, clusters, FE indicators
- Multi-panel and descriptive tables
- outreg2 alternative
- LaTeX integration
- grstyle configuration
- Graph export conventions

## Estimates store, restore, save

```stata
eststo clear
eststo m1: reghdfe y x, absorb(id) vce(cluster region)
estimates save "$est/m1", replace           // .ster, reusable across sessions
* later / robustness file:
estimates use "$est/m1"
eststo m1
estimates restore m1                         // make active for postestimation (test, margins)
estimates dir                                // list stored
```

- `eststo` keeps estimates in memory, `estimates save` writes them to disk. Save every model that enters a table, so table files can rebuild tables without re-estimating.
- After `estimates use`, `e(sample)` is not set. Re-estimate if you need the sample marker, or save it as a variable (`gen byte s_m1 = e(sample)`).

## esttab booktabs recipe

```stata
esttab m1 m2 m3 using "$tables/main.tex", replace ///
    booktabs fragment nonotes nomtitles label ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    keep(x x2) order(x x2) ///
    coeflabels(x "Treatment" x2 "Treatment $\times$ Post") ///
    mgroups("OLS" "IV", pattern(1 0 1) prefix(\multicolumn{@span}{c}{) suffix(}) span ///
            erepeat(\cmidrule(lr){@span})) ///
    stats(N r2 F N_clust clustvar fe_id fe_yr ymean, ///
          fmt(%9.0fc 3 2 %9.0fc 0 0 0 3) ///
          labels("Observations" "R$^2$" "F-statistic" "Clusters" "Cluster level" ///
                 "Unit FE" "Year FE" "Mean dep. var.") ///
          layout(@ @ @ @ "\multicolumn{1}{c}{@}" "\multicolumn{1}{c}{@}" ///
                 "\multicolumn{1}{c}{@}" @))
```

- `fragment` drops the table environment so the paper controls caption, notes, and `threeparttable`.
- `label` uses variable labels. Set them in cleaning do-files, not in table files.
- For `siunitx` alignment, add `alignment(S)` and wrap text cells with `{}` (the `layout()` above).
- Coefficients named differently across models (e.g. IV `x` vs reduced form `z`): `rename(z x)` per model, or `eststo` after `estadd`.

## Statistics rows: N, R², F, clusters, FE indicators

```stata
reghdfe y x controls, absorb(id year) vce(cluster region)
estadd scalar ymean = r(mean)       // after: summarize y if e(sample)
estadd local  clustvar "Region"     // string row
estadd local  fe_id "Yes"
estadd local  fe_yr "Yes"
* F-stat: reghdfe stores e(F) (model Wald F); for IV first stage use e(widstat)
* Within R2 for FE models: e(r2_within)
```

Pattern for the dependent-variable mean (must run before `estadd`):

```stata
eststo m1: reghdfe y x, absorb(id) vce(cluster region)
quietly summarize y if e(sample)
estadd scalar ymean = r(mean) : m1
```

Use `e(N_clust)` for the number of clusters. Always report the cluster level in the notes and/or a row. With few clusters, report wild-bootstrap p-values as an extra row (`estadd scalar p_wcb = r(p)` after `boottest`).

## Multi-panel and descriptive tables

- **Panels A/B** (e.g. outcome families): write two fragments and stack them in LaTeX with `\midrule \multicolumn{4}{l}{\textit{Panel A: ...}}`. Or use esttab `append` with `posthead()`/`prefoot()` text.
- **Summary statistics**: `estpost summarize y x1 x2, detail`, then `esttab using sumstats.tex, cells("mean(fmt(3)) sd(fmt(3)) p50 min max count(fmt(%9.0fc))") nonumber nomtitle booktabs fragment label`.
- **Balance table**: `estpost ttest x1 x2, by(treat)`, then `esttab, cells("mu_1(fmt(3)) mu_2(fmt(3)) b(star fmt(3)) se(par)")`. Add normalized differences (Imbens-Rubin) via a manual matrix.

## outreg2 alternative

```stata
reghdfe y x, absorb(id) vce(cluster region)
outreg2 using "$tables/main_or2.tex", replace tex(frag pretty) label dec(3) ///
    keep(x) addstat("F-statistic", e(F), "Clusters", e(N_clust)) ///
    addtext(Unit FE, Yes, Cluster level, Region) nocons
```

outreg2 is fine for quick tables. esttab gives finer control of booktabs layout and is preferred for papers.

## LaTeX integration

```latex
\begin{table}[htbp]\centering
\begin{threeparttable}
\caption{Main results}\label{tab:main}
\begin{tabular}{l*{3}{c}} \toprule
\input{../output/tables/main.tex}
\bottomrule \end{tabular}
\begin{tablenotes}\footnotesize
\item \textit{Notes:} Standard errors clustered at the NUTS-2 level in parentheses.
* $p<0.10$, ** $p<0.05$, *** $p<0.01$.
\end{tablenotes}
\end{threeparttable}
\end{table}
```

With `fragment`, esttab omits `\toprule`/`\bottomrule`, so add them in LaTeX. Without `fragment`, booktabs adds them automatically. Pick one convention per project.

## grstyle configuration

```stata
grstyle clear
set scheme s2color
grstyle init
grstyle set plain, horizontal grid dotted       // white background, light grid
grstyle set legend 6, nobox                      // legend at 6 o'clock, no box
grstyle set color cblind                         // colour-blind safe palette (Okabe-Ito)
grstyle set symbol                               // distinct marker symbols
grstyle set lpattern                             // distinct line patterns (B/W print)
grstyle set size 10pt: heading
grstyle set size 9pt: subheading axis_title
grstyle set size 8pt: tick_label key_label
grstyle set linewidth thin: axisline tick major_grid
grstyle set margin "3 3 3 3": twoway
graph set window fontface "Times New Roman"      // match paper font (or Helvetica)
graph set eps fontface "Times"
```

Put this once in `00_setup.do`. grstyle writes a scheme for the session. Stata 18 users can alternatively use `set scheme stcolor` (or `schemepack`), but grstyle gives exact control.

## Graph export conventions

```stata
graph export "$figures/fig1_event.eps", replace fontface("Times")
graph export "$figures/fig1_event.png", replace width(2400)
* Optional PDF (Stata 16+ on all OS): graph export "$figures/fig1_event.pdf", replace
```

- Name files after their paper position plus content (`fig1_event`, `figA3_placebo`) so the README can map outputs to exhibits.
- Use `xsize(6.5) ysize(4)` for full text width. Avoid titles inside the figure (put them in the LaTeX caption). Label axes with units.
- Use `name(fig1, replace)` to keep graphs addressable. Use `graph close _all` at the end of each do-file to free memory.
