# Cohesion Policy Institutional Rules for Identification

## Contents
- Eligibility thresholds by programming period
- Special categories that break sharp assignment
- Absorption rules (N+2 / N+3) and payment timing
- Co-financing and concentration rules
- Coding conventions

## Eligibility thresholds by programming period

The running variable is regional GDP per head in PPS, expressed as a percentage of the EU average, averaged over the reference years. Always check the Commission decision listing eligible regions for the period. The Annex of the decision is the ground truth for treatment status.

| Period | Top category (label) | Threshold | Reference years | EU aggregate | NUTS version | Legal basis / list |
|---|---|---|---|---|---|---|
| 1989–93 | Objective 1 | < 75% | 1983–85 (approx.) | EC12 | NUTS 1988 | Reg. 2052/88 |
| 1994–99 | Objective 1 | < 75% | 1988–90 | EU12 | NUTS 1995 | Reg. 2081/93, Annex I |
| 2000–06 | Objective 1 | < 75% | 1994–96 | EU15 | NUTS 1999 | Reg. 1260/1999; Decision 1999/502/EC |
| 2007–13 | Convergence | < 75% | 2000–02 | EU25 | NUTS 2003/2006 | Reg. 1083/2006; Decision 2006/595/EC |
| 2014–20 | Less developed | < 75% | 2007–09 | EU27 | NUTS 2010 | Reg. 1303/2013; Decision 2014/99/EU |
| 2021–27 | Less developed | < 75% | 2015–17 | EU27 (post-Brexit) | NUTS 2016 | Reg. 2021/1060; Decision (EU) 2021/1130 |

Intermediate categories (second cutoffs, usable as additional RD thresholds):
- 2014–20: *transition* 75–90%, *more developed* ≥ 90%.
- 2021–27: *transition* 75–100%, *more developed* ≥ 100%.
- 2007–13: *phasing-out* (below 75% of EU15 but above 75% of EU25, the "statistical effect") and *phasing-in* (former Objective 1 regions above 75% of EU15).
- 2000–06: *phasing-out* support for former Objective 1 regions.

Cohesion Fund eligibility is set at the **Member State** level: GNI per capita < 90% of the EU average. Use it as a country-level discontinuity, but there are very few units.

## Special categories that break sharp assignment

Code these as separate dummies and run the analysis both with and without them:
- Outermost regions (Art. 349 TFEU): eligible regardless of GDP.
- Former Objective 6 regions (sparsely populated Nordic areas, 1995–99) and their successors.
- Phasing-out/phasing-in regions: partial treatment intensity, so treat them as fuzzy or as a separate cohort.
- 2007–13 Convergence regions with "statistical effect": eligible under EU15 but not EU25. These are the main source of fuzziness at 75% when using the EU25 running variable.
- Regions with NUTS boundary changes between the eligibility vintage and outcome data (e.g. Germany, Ireland, Poland, Hungary, Lithuania). Re-aggregate outcomes to the eligibility NUTS version.

## Absorption rules (N+2 / N+3) and payment timing

Decommitment rule: an annual commitment tranche from year N must be matched by payment claims by the end of year N+k, or the money is lost.

| Period | Rule | Final eligibility date for expenditure |
|---|---|---|
| 2000–06 | N+2 | 31 Dec 2008 (extended to 2009 for some) |
| 2007–13 | N+2 (N+3 for EU-10 accession states + RO/BG for 2007–10 tranches) | 31 Dec 2015 |
| 2014–20 | N+3 | 31 Dec 2023 |
| 2021–27 | N+3 for 2021–26 tranches, N+2 for 2027 tranche | 31 Dec 2029 |

Implications for evaluation:
- Payments are back-loaded. Usually 40–60% of a period's envelope is paid in the last 3 years, plus the years after the period ends. Annual payment series therefore overlap across periods, so assign payments to the programming period they belong to (DG REGIO historic expenditure data distinguishes this).
- Absorption rate = cumulative payments / allocation. It is endogenous to institutional quality (Charron–Lapuente QoG index), so do not use it as an exogenous treatment.
- The pre-deadline spike in payments ("absorption rush") can be used as an instrument for timing, but it correlates with lower project quality.

## Co-financing and concentration rules

- EU co-financing ceilings: 75–85% in less-developed regions, 60% in transition regions, 40–50% in more-developed regions (varies by period). National co-financing is required, which matters for additionality (see `spillovers-absorption-additionality.md`).
- Thematic concentration (2014–20 onward): minimum ERDF shares for research and innovation, SMEs, ICT, and the low-carbon economy, differing by category. Composition shifts at the thresholds, so the RD estimates a bundle of effects.
- Capping rule: total cohesion transfers capped at a share of national GDP (e.g. around 2.35–2.59% in 2014–20 depending on GDP). This creates nonlinearity in intensity for poorer member states.

## Coding conventions

```stata
* running variable normalised per period: x = GDPpc_PPS_ref / EU_ref * 100 - 75
gen double x = gdppc_ref_pct - 75
gen byte   elig = x < 0                   // sharp assignment
gen byte   special = outermost | obj6 | phasing
* treated = actual status from Commission decision (for fuzzy RD)
* intensity in EUR (2015 prices) per capita per year, payments-based
gen double fund_pc = payments_real / pop / years_in_period
```

Always merge treatment status from the official list, not from a recomputed threshold. Use the recomputed `x` only as the running variable.
