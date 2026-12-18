# Replication Package and Version Control Standards

## Contents
- Standards to target
- Journal-specific notes
- README structure (AEA template)
- Git conventions for STATA projects
- Pre-submission checklist

## Standards to target

- **DCAS (Data and Code Availability Standard, v1.0)**: endorsed by AEA, ReStud, EJ, Econometrica, and others. It requires: a data availability statement for every source; raw data included or detailed access instructions; all code to go from raw data to the final outputs; a README in a standard format; citation of all datasets in the paper's references; and a stated licence.
- **AEA Data Editor guidance** (aeadataeditor.github.io): template README, the "self-checking README" approach, and the requirement that a replicator can run the package with a single command plus documented manual steps.
- **Social Science Data Editors template README** (social-science-data-editors.github.io/template_README): use it verbatim as the skeleton.

## Journal-specific notes

Check the current author guidelines at submission time, because policies are revised.
- **AER / AEA journals**: deposit in the AEA Data and Code Repository at openICPSR. The Data Editor reproduces results before acceptance, and the README must follow the template. Confidential data requires a detailed access path and, where possible, a synthetic or sample dataset so the code can be tested.
- **ReStat**: deposit on the journal's Harvard Dataverse. A data editor checks reproducibility conditional on acceptance and follows DCAS-style requirements.
- **JPubE (Elsevier)**: Elsevier research data policy. Data and code are deposited in a repository (e.g. Mendeley Data, openICPSR, Zenodo) and linked from the article. Confirm the current journal-specific replication requirements in the Guide for Authors.

## README structure (AEA template)

1. **Overview**: what the package does, the main file to run (`master.do`), and the expected runtime.
2. **Data Availability and Provenance Statements**: per source, give the name, provider, access conditions, licence, how obtained, date accessed, file names, and a citation. Include a rights statement ("I certify that the author(s) have legitimate access...").
3. **Dataset list**: a table of file, source, notes, and whether it is provided.
4. **Computational requirements**: Stata version and edition (MP/SE, cores), every package with its version (provided in `ado/`), OS, hardware, runtime, and storage.
5. **Description of programs/code**: what each folder and file does.
6. **Instructions to replicators**: numbered steps. Edit the root in `master.do`, then run it. List any manual steps.
7. **List of tables and programs**: a table mapping each exhibit (Table 1, Figure A3) to the program, line number, and output file.
8. **References**: data citations.

Example exhibit map:

| Figure/Table | Program | Line | Output file | Note |
|---|---|---|---|---|
| Table 1 | code/02_descriptives/sumstats.do | 15 | output/tables/sumstats.tex | |
| Table 2 | code/03_estimation/main.do | 40 | output/tables/main.tex | |
| Figure 1 | code/03_estimation/event_study.do | 88 | output/figures/fig1_event.eps | |

## Git conventions for STATA projects

- **Track**: `*.do`, `*.ado`, `*.sthlp`, `*.tex`, `*.bib`, `README.md`, `.gitignore`, small codebooks, and the `ado/` folder (pinned packages are part of the replication package).
- **Ignore**: `data/` (licensed/large; keep `data/**/.gitkeep`), `output/logs/`, `*.smcl`, `*.log`, `*.gph`, `*.dta` (except tiny crosswalks, which you can whitelist with `!data/crosswalks/*.dta`), `*.ster`, OS files.
- Line endings: `.gitattributes` with `*.do text eol=lf`, `*.ado text eol=lf`, `*.dta binary`, `*.gph binary`, `*.ster binary`. This keeps diffs readable across Windows and macOS co-authors.
- **Commits**: one logical change per commit with an imperative message ("Add donut RD robustness", "Fix NUTS-2013 concordance for PL"). Never commit credentials or confidential extracts.
- **Branches**: `main` always runs end to end. Use feature branches for new analyses (`feat/spillover-rings`) and merge after the master runs cleanly.
- **Tags**: `git tag -a submission-v1 -m "AER submission"`, then `resubmission-r1`, `accepted`. Record the tag in the README so reported numbers map to a commit.
- **Outputs**: either commit the final `.tex`/`.eps` outputs at tagged versions (so co-authors compile the paper without running Stata), or regenerate them in CI. Choose one and document it.
- Large files: avoid Git LFS for data deposits. Use the journal repository for data and keep Git for code.

## Pre-submission checklist

- [ ] Fresh session: delete `output/*` and `data/intermediate/*`, run `master.do` from a new Stata instance, check that it completes with no errors, and record the runtime.
- [ ] Run on a second machine or a co-author's computer (path detection works and no personal ado files are used).
- [ ] `adopath` shows only the base folders and the project `ado/`. Check `which` for each package against its pinned version.
- [ ] Every table and figure in the paper and appendix is produced by code and listed in the exhibit map. In-text numbers come from `numbers.tex`.
- [ ] Seeds are set and outputs are identical across two runs (diff `.tex` files).
- [ ] Logs show row counts and `assert` checks at every merge. No unexplained "(x observations deleted)".
- [ ] Raw data are unmodified, with checksums (`datasignature` or `md5`) recorded in the README.
- [ ] Data citations are in the paper's bibliography, and licence terms permit redistribution (if not, give access instructions).
- [ ] The README follows the template, including computational requirements and the data availability statement.
- [ ] Confidential data: provide simulated/sample data and run the code on it end to end.
- [ ] The package folder name and the paper title match. A `LICENSE` file is present (e.g. MIT for code, CC-BY for data you own).
- [ ] The Git tag for the submitted version exists and is pushed.
