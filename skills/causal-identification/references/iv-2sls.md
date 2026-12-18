# IV / 2SLS: Validity, Weak Instruments, Robust Inference

## Contents
- Assumptions and what can be tested
- Weak-instrument diagnostics and thresholds
- Weak-IV robust inference
- Many instruments: LIML, JIVE, UJIVE
- Common designs: shift-share, judge/examiner, policy formula
- Reporting checklist

## Assumptions and what can be tested

| Assumption | Testable? | Evidence to provide |
|---|---|---|
| Relevance | Yes | First-stage F (robust/effective), first-stage coefficient sign and magnitude |
| Exclusion | No (only indirectly) | Reduced form in placebo samples where the first stage is zero ("zero-first-stage test"); plausibly-exogenous bounds (Conley, Hansen & Rossi 2012: `plausexog`) |
| Independence / as-good-as-random | Partially | Balance of predetermined covariates on Z; insensitivity to adding controls |
| Monotonicity (LATE) | Partially | First stage positive in all subgroups; for judge designs, the Frandsen-Leslie-McIntyre (2023) test |
| Overidentification | Only with >1 instrument | Hansen J (it tests homogeneity of LATEs as much as validity, so it does not "validate" instruments) |

## Weak-instrument diagnostics and thresholds

- **Homoskedastic iid errors**: Cragg-Donald F against Stock-Yogo (2005) critical values. For one endogenous regressor and one instrument, the 10% maximal IV size critical value is 16.38. `ivreg2` prints these.
- **Heteroskedastic/clustered errors (the usual case)**: Kleibergen-Paap rk Wald F is reported, but Stock-Yogo critical values are *not* valid for it. Use the **Montiel Olea-Pflueger (2013) effective F** (`weakivtest` after `ivreg2`) with its own critical values (τ = 10% worst-case bias). For a single instrument, effective F = robust F.
- **Rule of thumb F > 10 is inadequate for t-test inference.** Lee, McCrary, Moreira & Porter (2022, *AER*) show a valid 5% t-test needs F > 104.7. Otherwise use their **tF** adjusted critical values, or AR.
- Report the first stage for each endogenous regressor. With multiple endogenous regressors, use Sanderson-Windmeijer conditional F (`ivreg2` reports SW F).

## Weak-IV robust inference

- **Anderson-Rubin (AR)**: valid for any first-stage strength and efficient in the just-identified case. Stata: `weakiv` after `ivreg2`/`ivreghdfe` (also reports CLR, K, and J tests; use `level()` and `gridpoints()`). R: `ivmodel::AR.test`, or `ivDiag` (Lal, Lockhart, Xu & Zu 2024), which reports AR, tF, and bootstrap together.
- **CLR (Moreira 2003)**: preferred in over-identified models.
- AR confidence sets can be unbounded or disjoint. Report them as sets.
- Clustered AR: `weakiv` with `cluster()`; wild bootstrap AR via `boottest` after `ivreg2` (`boottest, ar`).

## Many instruments: LIML, JIVE, UJIVE

- 2SLS bias grows with the number of instruments (#Z/N). Use alternatives when there are many instruments (judge dummies, interacted instruments).
- **LIML** (`ivreg2 ..., liml`): median-unbiased under weak instruments, but has no moments.
- **JIVE / UJIVE** (Angrist, Imbens & Krueger 1999; Kolesár 2013): leave-one-out first-stage fitted values remove own-observation bias. Stata `jive y (x = z*) w, ujive1 robust`. R `SteinIV::jive.est`. For judge designs, the leave-one-out judge mean is the standard instrument. Kolesár shows UJIVE is consistent with heterogeneous effects where JIVE1 is not.
- Report 2SLS, LIML, and UJIVE side by side. Large divergence signals many-weak-instrument bias.

## Common designs: shift-share, judge/examiner, policy formula

- **Shift-share (Bartik)**: identification comes from either exogenous shares (Goldsmith-Pinkham, Sorkin & Swift 2020: report Rotemberg weights via `bartik_weight`) or exogenous shocks (Borusyak, Hull & Jaravel 2022: shock-level regression via `ssaggregate`). Use Adão-Kolesár-Morales (2019) standard errors (`reg_ss` in R ShiftShareSE).
- **Judge/examiner**: leave-one-out mean of the judge, with random assignment within court × time cells (include cell FE). Test monotonicity and exclusion.
- **Policy-formula instruments (e.g. EU allocation formula, 75% eligibility)**: the simulated instrument uses only predetermined inputs. Control for the smooth function of the running variables.

## Reporting checklist

1. First stage: coefficient, SE, effective F (MOP) or KP F, plus Stock-Yogo values when assumptions hold.
2. Reduced form (always; its sign must match the 2SLS estimate).
3. 2SLS with clustered SE, plus AR confidence set (or tF-adjusted CI).
4. OLS for comparison, with a discussion of the direction of bias.
5. Complier characteristics (Abadie κ-weighting) when external validity matters.
6. Overidentification test (if over-identified) and LIML/UJIVE comparison.
