# CIPHOD Skills Library

A version-controlled library of economic research skills for the EconMind agent. Each skill packages expert workflows, reference notes and ready-to-run STATA/R templates for one research domain.

## Structure

```
skills/
├── README.md                 # this file (library-level docs only)
├── .registered               # JSON maintained by the EconMind sync daemon — do not edit by hand
└── <skill-name>/
    ├── SKILL.md              # required: YAML frontmatter (name, description) + concise body
    ├── references/           # optional: detailed docs, loaded on demand
    └── scripts/              # optional: executable .do / .R / .sh templates
```

## Current skills

| Skill | Scope |
|---|---|
| `eu-funds-evaluation` | Counterfactual impact evaluation of EU Structural & Cohesion Funds (75% RD, staggered DiD, SCM, PSM/entropy balancing, spillovers, absorption, additionality) |
| `causal-identification` | IV/2SLS with weak-IV inference, heterogeneity-robust staggered DiD, sharp/fuzzy/geographic RD, DML and causal forests |
| `var-risk-models` | VaR/ES (HS, FHS, parametric, copula MC), GARCH family, backtesting, CoVaR/SRISK, stress testing, LVaR |
| `time-series-macro` | Box-Jenkins, unit roots, cointegration, VAR/SVAR/VECM, local projections, panel VAR, Markov-switching, forecast comparison |
| `stata-research-workflow` | Reproducible STATA projects, master do-files, publication tables/graphs, replication packages |

## Adding a new skill

1. Create a folder `skills/<skill-name>/` using lowercase letters, digits and hyphens.
2. Add a `SKILL.md` that follows the create-skill spec:
   - YAML frontmatter with **only** `name` (must match the folder name) and `description` (third person; states what the skill does **and** when to use it; max 1024 characters).
   - Body under 500 lines, written as a table of contents that points to bundled files. Trigger conditions belong in the description, not the body.
3. Put executable code in `scripts/` and long-form documentation in `references/`. Any reference file longer than 100 lines must open with a `## Contents` section listing each `##` heading.
4. Do not add README or other human-facing docs inside skill folders.
5. Commit and push to `main`.

## Sync to EconMind

The EconMind sync daemon scans `skills/*/SKILL.md` and automatically detects and registers new or updated skills within 24 hours. Registered skill names are tracked in `skills/.registered`. The daemon maintains this file, so do not edit it manually.
