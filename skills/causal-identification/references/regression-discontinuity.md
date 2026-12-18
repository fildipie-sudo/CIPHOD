# Regression Discontinuity Designs

## Contents
- Sharp vs fuzzy RD
- Estimation and inference (CCT)
- Validity tests
- Local randomization approach
- Geographic / spatial RD
- Extensions: multi-cutoff, multi-score, kink, discrete running variable
- Reporting checklist

## Sharp vs fuzzy RD

- **Sharp**: D = 1[X ≥ c]. The estimand is E[Y(1) − Y(0) | X = c].
- **Fuzzy**: P(D|X) jumps at c by less than 1. The estimate is the ratio of the jumps in Y and D, which is the LATE for compliers at the cutoff. Report the first-stage jump and its robust CI. A small jump is a weak-instrument problem.
- Continuous treatment intensity at the cutoff (e.g. EUR per capita) is a fuzzy RD with a continuous first stage. Interpret the estimate as the effect per unit of intensity.

## Estimation and inference (CCT)

- Local linear (p = 1) with a triangular kernel is the default. Avoid global high-order polynomials (Gelman & Imbens 2019).
- Bandwidth: MSE-optimal `mserd` for point estimation. CER-optimal `cerrd` gives better coverage. Use `msetwo` when density or curvature differs across sides.
- Inference: **robust bias-corrected** CI (Calonico, Cattaneo & Titiunik 2014). Report the conventional point estimate with the robust CI and p-value. Do not report the bias-corrected point estimate with conventional SEs.
- Covariates (`covs()`) improve precision only. They must be predetermined, and the point estimate should not move much when they are added.
- Clustering: `vce(cluster id)` when the running variable is discrete or units repeat.
- Power and sample design: `rdpower`, `rdsampsi`.

## Validity tests

1. **Manipulation / density**: `rddensity` (Cattaneo, Jansson & Ma 2020) replaces McCrary (2008). Report the T-statistic, p-value, and the plot. A rejection is serious when agents could sort precisely, such as on self-reported scores or statistical revisions.
2. **Covariate balance**: run `rdrobust` with each predetermined covariate as the outcome, using the same procedure. Show a balance table and plots.
3. **Placebo cutoffs**: estimate at false cutoffs on each side separately, using only that side's data.
4. **Donut RD**: drop observations within ε of c to address heaping or manipulation near the cutoff.
5. **Bandwidth sensitivity**: plot estimates over a grid from 0.5h to 2h.
6. **Other discontinuities at c**: check whether other policies use the same cutoff (compound treatment). Common with GDP-based EU thresholds.

## Local randomization approach

If units within a narrow window [c−w, c+w] are as good as randomly assigned, use randomization inference (Cattaneo, Frandsen & Titiunik 2015):
- `rdwinselect` chooses the window by balance tests on covariates.
- `rdrandinf` gives Fisher exact p-values and Neyman CI. This is useful when there are few observations near the cutoff or the running variable is discrete.

## Geographic / spatial RD

- The running variable is signed distance to the border. Treatment is on one side.
- Include **border-segment fixed effects** so that comparisons happen within a local segment (Dell 2010). Control for latitude/longitude polynomials or use 2-D local estimation (Keele & Titiunik 2015; `rdms` for multiple boundary points; R `SpatialRDD`).
- Threats: borders often coincide with other administrative discontinuities (taxes, language), sorting of people/firms across the border, and spillovers near the border (consider a donut).
- Inference: spatial correlation. Use Conley SEs or cluster by border segment.

## Extensions: multi-cutoff, multi-score, kink, discrete running variable

- **Multi-cutoff** (different cutoffs across periods or regions): `rdmc` pools or estimates by cutoff. Normalising and pooling estimates a weighted average.
- **Multi-score** (e.g. both GDP and unemployment criteria): `rdms`. Boundary-point estimates.
- **Regression kink** (slope change in the policy rule): `rdrobust ..., deriv(1)`, with a kink-specific density test. Card, Lee, Pei & Weber (2015).
- **Discrete running variable**: few mass points. Use `rdrobust ..., masspoints(adjust)`, local randomization, or Kolesár & Rothe (2018) honest CIs (`RDHonest` in R).

## Reporting checklist

1. RD plot (`rdplot`) with data-driven bins and local fits.
2. Density test statistic and plot.
3. Main table: conventional estimate, robust CI, robust p-value, h (left/right), effective N (left/right), kernel, p.
4. Covariate balance table.
5. Bandwidth sensitivity figure and donut estimate.
6. For fuzzy RD: first-stage jump and reduced form. For geographic RD: segment FE and distance windows.
