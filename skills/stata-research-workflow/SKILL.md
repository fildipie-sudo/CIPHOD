---
name: stata-research-workflow
description: Sets up and maintains reproducible STATA research projects to top-journal replication standards (AER/AEA Data Editor, ReStat, JPubE). Provides a scaffolding script for the numbered project structure (01_clean, 02_descriptives, 03_estimation, 04_robustness), a master do-file architecture with path auto-detection, project-local ado libraries and version control, data-pipeline logging and assertion checks, estimates store/restore patterns, esttab/outreg2 export of LaTeX booktabs tables (N, R², F-stat, cluster level, FE indicators), grstyle publication graphs exported as .eps and .png, Git practices for .do files, and a replication-package checklist. Use when starting or restructuring a STATA project, writing master or cleaning do-files, producing regression tables or figures for a paper, preparing a replication package or README for journal submission, or auditing a project for reproducibility.
---

# Reproducible STATA Research Workflow

One master do-file runs the entire project from raw data to every table and figure, in a clean Stata session, on any machine. Everything in this skill serves that goal.

## Overview

```
project/
├── master.do                 # single entry point: paths, settings, run switches
├── code/
│   ├── 00_setup.do            # packages (project-local ado), graph style, globals
│   ├── 01_clean/              # raw -> intermediate -> analysis datasets
│   ├── 02_descriptives/       # summary stats, balance, descriptive figures
│   ├── 03_estimation/         # main specifications
│   ├── 04_robustness/         # alternative specs, placebo, sensitivity
│   └── programs/              # project-specific ado/programs (*.ado)
├── data/
│   ├── raw/                   # read-only, never modified (gitignored if licensed)
│   ├── intermediate/
│   └── analysis/
├── output/
│   ├── tables/                # .tex fragments (booktabs)
│   ├── figures/               # .eps + .png
│   ├── estimates/             # .ster files from estimates save
│   └── logs/
├── ado/                       # project-local packages (pinned versions)
├── paper/                     # LaTeX source, \input{} tables directly
└── README.md                  # AEA template replication README
```

Create it with `scripts/init_project.sh <path>`. This copies `scripts/master.do`, `scripts/00_setup.do`, and the stage templates into place and initialises Git with `.gitignore`/`.gitattributes`.

## Workflow

1. **Scaffold**: run `bash scripts/init_project.sh ~/projects/myproj`, then edit the user/path block in `master.do`.
2. **Pin packages**: list every SSC/net package in `00_setup.do`. With `$install_ado = 1`, they install into `ado/`, and `sysdir set PLUS` points there, so the project never depends on the user's personal ado folder.
3. **Clean** (`01_clean/`): one do-file per raw source, then a merge file. After each step, check keys and invariants (`isid`, `assert`, `datasignature`) and log row counts. Never overwrite `data/raw`. Save intermediate files with `compress` and `label data`.
4. **Describe** (`02_descriptives/`): summary statistics and balance tables via `estpost` + `esttab`, plus descriptive figures.
5. **Estimate** (`03_estimation/`): store every model (`eststo`/`estimates store`), add table rows with `estadd` (FE indicators, cluster level, mean of the dependent variable, F-stat), save `.ster` files, and export LaTeX fragments. Patterns are in `references/tables-and-graphs.md` and `scripts/table_template.do`.
6. **Robustness** (`04_robustness/`): load stored estimates (`estimates use`) to build comparison tables without re-estimating.
7. **Figures**: apply grstyle once in `00_setup.do`, export each graph as `.eps` (vector, for LaTeX/journals) and `.png` (2400 px, for slides/review). See `scripts/graph_template.do`.
8. **Version control**: commit `.do`, `.ado`, `.tex`, and README. Ignore data and logs. Tag the commit used for each submission (`git tag submission-v1`). See `references/replication-checklist.md`.
9. **Replicate**: before submission, delete `output/` and `data/intermediate/`, run `master.do` in a fresh Stata session, diff the outputs, and complete the checklist.

## Rules

- Start every do-file with a header (purpose, inputs, outputs, author, date). Never put `clear all` in sub-files except at the top of a stage that loads data, and never `cd` inside sub-files: use globals (`$data`, `$out`) only.
- Fix randomness: set `set seed` and `set sortseed` in `master.do`. Use `sort, stable` and `isid` before any operation that depends on order.
- Put `version 17` (or your version) in `master.do` and in each ado program. Use `set varabbrev off` to prevent silent abbreviation bugs.
- Avoid hard-coded numbers in the text. Write scalars to `output/tables/numbers.tex` as `\newcommand` macros (pattern in `scripts/table_template.do`).
- One log per stage (`log using ..., name()`), plus the master log.

## Reference Files

- `references/tables-and-graphs.md`: esttab/outreg2 option recipes for booktabs tables (stats rows, FE indicators, multi-panel tables, coefficient labelling), estimates store/restore/save patterns, grstyle configuration and export conventions.
- `references/replication-checklist.md`: AEA Data Editor / DCAS requirements, journal-specific notes (AER, ReStat, JPubE), README contents, Git conventions for .do files, pre-submission checklist.

## Scripts

- `scripts/init_project.sh`: scaffolds the folder tree, copies templates, creates `.gitignore`/`.gitattributes`, and runs `git init`.
- `scripts/master.do`: master file with user-based root detection, run switches, logging, timing.
- `scripts/00_setup.do`: project-local ado installation, grstyle scheme, common globals.
- `scripts/01_clean_template.do`: cleaning stage template with assertion and logging pattern.
- `scripts/table_template.do`: estimation, estadd, esttab (booktabs), outreg2 alternative, numbers.tex export.
- `scripts/graph_template.do`: coefficient/event-study plot and binscatter with dual export.

## Dependencies

STATA 16+ (17+ recommended). Packages (installed by `00_setup.do`): `estout`, `outreg2`, `reghdfe`, `ftools`, `grstyle`, `palettes`, `colrspace`, `coefplot`, `binscatter`, `gtools`. Git ≥ 2.30. LaTeX with the `booktabs`, `threeparttable`, `siunitx` packages for the paper.
