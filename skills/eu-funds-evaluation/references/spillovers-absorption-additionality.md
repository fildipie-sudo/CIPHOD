# Spillovers, Absorption, and Additionality

## Contents
- Spatial spillovers: why they matter
- Spillover designs (rings, exposure, spatial DiD, SDM)
- Absorption capacity analysis
- Additionality and crowding-out tests
- Interpretation and reporting

## Spatial spillovers: why they matter

SUTVA fails when funds in region *i* affect neighbour *j* through trade, commuting, infrastructure networks, or the relocation of firms (displacement). In RD/DiD, untreated neighbours of treated regions are the controls, so:
- positive spillovers bias the effect **downward**;
- displacement (activity moving into treated regions) biases it **upward**, because controls deteriorate.

## Spillover designs (rings, exposure, spatial DiD, SDM)

**1. Distance rings / exposure (Butts 2021, "Difference-in-differences estimation with spatial spillovers"; Clarke 2017).**

```stata
* exposure: treated neighbours within ring k (centroid distance, km)
gen byte ring1 = !treated & mindist_treated <= 100
gen byte ring2 = !treated & mindist_treated > 100 & mindist_treated <= 200
reghdfe y i.post#(i.treated i.ring1 i.ring2), absorb(nuts_id year) vce(cluster nuts2)
* pure controls = untreated regions beyond 200km; choose ring widths on economic geography
```

The coefficient on `post#treated` is the direct effect net of local spillover contamination, and `post#ring*` gives the spillover gradient. Report robustness to ring cutoffs.

**2. Continuous exposure**: `W*fund_pc`, where W is a row-standardised inverse-distance or contiguity matrix (`spmatrix create idistance W, normalize(row)` in Stata 15+). Include both own intensity and `W*fund_pc`.

**3. Spatial Durbin model (SDM)** for dose-response panels:

```stata
spset nuts_id
spmatrix create contiguity Wc, normalize(row)
xtset nuts_id year
spxtregress growth fund_pc controls, fe dvarlag(Wc) ivarlag(Wc: fund_pc)
estat impact                      // direct, indirect (spillover), total
```

Interpret direct and indirect effects from `estat impact`, not raw coefficients (LeSage & Pace 2009).

**4. Spatial RD at internal borders** (Giua 2017, Italian Objective 1 border): use distance to the eligibility border as the running variable with border-segment fixed effects, and exclude a donut near the border to limit spillovers. See the `causal-identification` skill, geographic RD section.

## Absorption capacity analysis

- Outcome: absorption rate `paid / allocated` by OP and year, from Cohesion Open Data.
- Drivers: QoG/EQI, administrative capacity, national co-financing constraints (fiscal space after 2010), OP complexity (number of priority axes), share of financial instruments.
- Design: panel with OP and year FE. Use the timing of N+k deadlines to model payment spikes (`deadline_yr = (year == commit_year + k)`).
- Use absorption as a **moderator** (heterogeneous effects by QoG tercile or absorption tercile), not as treatment, because it is endogenous.
- Known pattern: low-QoG regions show smaller or zero growth returns (Becker, Egger & von Ehrlich 2013; Rodríguez-Pose & Garcilazo 2015).

## Additionality and crowding-out tests

Additionality principle: EU funds must not replace national structural public expenditure (Art. 95 CPR 1303/2013; ex-ante/mid-term/ex-post verification for less-developed regions).

Empirical tests:
1. **Fiscal substitution**: regress national/regional public investment (GFCF of general government, Eurostat `gov_10a_exp` or national regional accounts) on EU payments, with region and year FE, instrumented with eligibility status or the allocation formula. A coefficient near −1 means full crowding out; 0 means full additionality.
   ```stata
   ivreghdfe pub_inv_pc (eu_pay_pc = elig_x_period), absorb(nuts_id year) cluster(nuts2) first
   ```
2. **Firm-level deadweight**: compare treated firms' investment with matched controls (`firm_psm_ebalance.do`). Zero effect on total investment combined with positive subsidy receipt indicates deadweight. Also test whether private investment increases by more than the grant (leverage > 1).
3. **Co-financing tightness**: use exogenous shocks to national budgets (e.g. post-2010 fiscal consolidation, changes in co-financing rates via the 2011 top-up for programme countries) to test whether EU funds substitute for national spending under fiscal stress.

## Interpretation and reporting

- Report ITT (eligibility), LATE (per EUR), and multipliers: `ΔGDP / ΔFunds` over the period. Benchmark against the estimates collected in `literature.md`.
- State explicitly whether estimates are net of spillovers (ring designs) or gross.
- Separate short-run (within-period demand) from long-run (post-period persistence) effects (e.g. Barone, David & de Blasio 2016 on Abruzzo losing Objective 1 status; Becker, Egger & von Ehrlich 2018).
