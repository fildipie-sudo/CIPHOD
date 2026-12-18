# Data Sources for Cohesion Policy Evaluation

## Contents
- Treatment data (allocations, payments, projects, beneficiaries)
- Regional outcomes and covariates
- Geography and NUTS concordances
- Firm-level data
- Merge checklist

## Treatment data (allocations, payments, projects, beneficiaries)

| Source | Content | Granularity | Notes |
|---|---|---|---|
| DG REGIO *Historic EU payments, regionalised and modelled* (published on the Cohesion Open Data Platform) | ERDF/CF/ESF/EAFRD/EMFF payments 1989–2020+ | NUTS-2 (and NUTS-3 for recent periods), annual, by period | Payments are assigned to the period they belong to. Based on Lo Piano et al. (2017) methodology. This is the default for intensity variables. |
| Cohesion Open Data Platform (cohesiondata.ec.europa.eu) | Planned vs decided vs spent, by fund/OP/thematic objective | OP / category of region, 2014–20 and 2021–27 | Use for absorption-rate analysis. Accessible via the Socrata API. |
| Kohesio (kohesio.ec.europa.eu) | Project and beneficiary list, geocoded, 2014–20 and 2021–27 | Project / beneficiary (with location) | Beneficiary names allow firm matching to Orbis; harmonised version of the national beneficiary lists. |
| National beneficiary lists (Art. 115 CPR 1303/2013; Art. 49 CPR 2021/1060) | Same as above, national formats | Project | Bachtrögler et al. (2019, 2020) harmonised 2007–13 lists for several countries. |
| Commission eligibility decisions (see `institutional-rules.md`) | Category of region | NUTS-2 | Ground truth for status. |
| OpenCoesione (Italy) | Project-level payments, timing, implementation | Project / municipality | High-quality Italian micro data for municipality-level RD/DiD. |

## Regional outcomes and covariates

- **ARDECO** (JRC Annual Regional Database of the European Commission): long harmonised NUTS-2/3 series (GDP, GVA by sector, employment, compensation, population, GFCF) from 1980. This is the preferred source for growth outcomes.
- **Eurostat regional tables** (`nama_10r_*`, `demo_r_*`, `lfst_r_*`): official series, but with breaks at NUTS revisions.
- **Vintage GDP for the running variable**: Eurostat press releases and Cohesion Reports from the eligibility reference period. Archived `reg_e2gdp` (old ESA95) for 2000–06 and 2007–13.
- **Quality of Government EQI** (Charron, Lapuente, Rothstein; Gothenburg): regional institutional quality for heterogeneity analysis and absorption capacity.
- **Eurostat regional R&D and patents** (`rd_e_gerdreg`, OECD REGPAT): innovation outcomes.
- **Corine Land Cover / GHSL / VIIRS nightlights**: outcomes at sub-regional or grid level (useful for spatial RD).

## Geography and NUTS concordances

- NUTS versions: 1999, 2003, 2006, 2010, 2013, 2016, 2021, 2024. Eurostat publishes correspondence tables (`NUTS_changes_*` xlsx) for each revision.
- GISCO shapefiles (`NUTS_RG_01M_<year>_3035`) for distances, contiguity, and border segments. Use EPSG:3035 (LAEA) for distance in metres.
- Re-aggregation rules: split regions by population weights from the finer NUTS-3 units, and merges by summation. Flag every changed region with a dummy and run robustness checks excluding them.
- LAU (municipality) to NUTS-3 tables from Eurostat for municipal designs.

## Firm-level data

- **Orbis / Amadeus (BvD)**: balance sheets for treated/control firm matching. Coverage of small firms is uneven across countries (good: IT, ES, FR, PT; weaker: DE, GR). Check representativeness against Eurostat SBS.
- **National registers**: Italian AIDA/Cerved, Spanish SABI, Portuguese SCIE/IES, Czech MagnusWeb, Polish REGON plus tax data.
- **Matching beneficiaries**: normalise names (legal form suffixes, accents), match on name + NUTS-3/postcode, then validate a random 5% manually. Report the match rate by fund and region.

## Merge checklist

1. Single key `nuts_id` + `nuts_version` + `year`. Run `assert` uniqueness after every merge (`isid nuts_id year`).
2. Deflate monetary series to constant prices (Eurostat HICP or GDP deflator, base 2015). Convert to PPS if comparing across countries.
3. Express intensity per capita, per year, and as % of regional GDP. Report all three.
4. Keep a crosswalk log of every dropped or re-aggregated region.
