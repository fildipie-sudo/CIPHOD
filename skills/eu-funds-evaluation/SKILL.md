---
name: eu-funds-evaluation
description: Expert workflow for counterfactual impact evaluation of EU Structural and Cohesion Funds (ERDF, ESF, CF, EAFRD) at NUTS-2/NUTS-3, municipal, and firm level. Covers the 75% GDP-per-capita threshold RD design, staggered DiD across programming periods, Synthetic Control with small donor pools, PSM and entropy balancing for firm subsidies, spatial spillovers, N+2/N+3 absorption dynamics, and additionality tests, with STATA templates (rdrobust, csdid, eventstudyinteract, synth, psmatch2, ebalance). Use when evaluating Cohesion Policy, Objective 1 / Convergence / less-developed region status, regional or firm-level EU grants, Kohesio or DG REGIO expenditure data, or when replicating Becker-Egger-von Ehrlich, Pellegrini et al., or Bachtrögler et al.
---

# EU Funds Counterfactual Impact Evaluation

Workflow for credible causal estimates of Cohesion Policy effects. The methods themselves are covered in the `causal-identification` skill. This skill covers the EU-specific institutional details that decide which design is valid.

## Overview

| Question | Unit | Preferred design | Template |
|---|---|---|---|
| Effect of Objective 1 / less-developed status on growth | NUTS-2 | Sharp or fuzzy RD at 75% of EU average GDP p.c. (PPS) | `scripts/rd_75_threshold.do` |
| Effect of funding intensity (EUR p.c.) | NUTS-2/3 | Fuzzy RD with continuous treatment, or GPS dose-response | `scripts/rd_75_threshold.do` (section 5) |
| Effects of entry or exit of status across periods | NUTS-2 | Staggered DiD (CS / SA), with phasing-out regions as cohorts | `scripts/staggered_did_periods.do` |
| Single country or region program (e.g. one OP, one accession) | Region or country | Synthetic Control / ASCM | `scripts/scm_region.do` |
| Firm grants (ERDF investment aid, R&D, SME support) | Firm | PSM / entropy balancing + DiD | `scripts/firm_psm_ebalance.do` |
| Leakage to neighbours, displacement | NUTS-3 / municipality | Spatial DiD with distance rings, SDM | `references/spillovers-absorption-additionality.md` |

## Workflow

1. **Fix the programming period and eligibility rule.** Each period uses a different reference window and EU aggregate for the 75% rule, and a different NUTS version. Look them up in `references/institutional-rules.md`, then rebuild the running variable from the vintage of data the Commission actually used. Do not use revised Eurostat series.
2. **Harmonise geography.** Concord all outcomes to the NUTS version used for eligibility (NUTS 1999/2003/2006/2013/2016/2021). Concordance tables and breaks are listed in `references/data-sources.md`.
3. **Measure treatment.** Separate *status* (eligibility), *allocation* (commitments), and *payments* (expenditure). Payments lag commitments by 2–4 years because of N+2/N+3 rules, so use payment-based intensity for dose-response and status for ITT.
4. **Choose the design** from the table above. Default for regional growth is the RD at 75%, reported as ITT (sharp on eligibility) plus fuzzy LATE (instrumenting transfers with eligibility).
5. **Validate identification.** For RD: density test at the cutoff (manipulation of GDP statistics is a known concern), covariate balance on pre-period growth, donut RD excluding |x−75| < 1pp, and bandwidth sensitivity. For DiD: event-study pre-trends plus HonestDiD bounds. For SCM: pre-RMSPE, in-space and in-time placebos.
6. **Test spillovers and additionality** before interpreting magnitudes (see `references/spillovers-absorption-additionality.md`). Spillovers bias DiD/RD estimates when neighbours of treated regions act as controls.
7. **Report** ITT, LATE, and implied multiplier/cost per job (EUR per job or per GDP point). Compare with benchmarks in `references/literature.md`.

## Key pitfalls

- **Running-variable vintage**: eligibility was based on GDP figures available when the period was negotiated. Revised data misclassify regions near the cutoff and turn a sharp design into a fuzzy one.
- **Special cases break sharpness**: phasing-out/phasing-in regions, outermost regions, Nordic sparsely populated areas, and Cohesion Fund national eligibility (90% GNI). Code them explicitly and either drop them or treat the design as fuzzy.
- **Multiple cutoffs over time**: pooling periods gives a multi-cutoff RD. Normalise the running variable per period (`x − 75`), or estimate with `rdmc`.
- **Small N**: there are about 270 NUTS-2 regions. Use CCT robust bias-corrected inference and report effective N on each side. Avoid high-order polynomials.
- **Anticipation**: regions learn their status 1–2 years before the period starts, so set the event-study reference period before the announcement.
- **Clustering**: cluster at NUTS-2 (the treatment level) even for NUTS-3 or firm outcomes. With fewer than 50 clusters, use wild cluster bootstrap (`boottest`).

## Reference Files

- `references/institutional-rules.md`: eligibility rules, reference years and thresholds by period, absorption rules (N+2/N+3), co-financing rates, special categories.
- `references/data-sources.md`: Kohesio, Cohesion Open Data, ARDECO, DG REGIO historic expenditure, NUTS concordances, firm data (Orbis, national registers).
- `references/spillovers-absorption-additionality.md`: spatial spillover designs, absorption-capacity analysis, additionality and crowding-out tests.
- `references/literature.md`: key papers with designs and benchmark estimates for calibrating results.

## Scripts

- `scripts/rd_75_threshold.do`: sharp/fuzzy RD, density, balance, donut, bandwidth grid, multi-period pooling.
- `scripts/staggered_did_periods.do`: cohort construction from status changes; csdid, eventstudyinteract, HonestDiD.
- `scripts/scm_region.do`: synth plus placebo inference and leave-one-out; ASCM note.
- `scripts/firm_psm_ebalance.do`: psmatch2 and ebalance on pre-treatment firm data, combined with DiD.

## Dependencies

STATA 17+:

```stata
foreach p in rdrobust rddensity lpdensity rdlocrand rdmulti csdid drdid eventstudyinteract ///
             avar reghdfe ftools synth psmatch2 ebalance boottest coefplot estout {
    ssc install `p', replace
}
net install honestdid, from("https://raw.githubusercontent.com/mcaceresb/stata-honestdid/main") replace
net install synth_runner, from("https://raw.github.com/bquistorff/synth_runner/master/") replace
```

R (optional): `augsynth`, `sf`, `spdep`, `did`, `rdrobust`.
