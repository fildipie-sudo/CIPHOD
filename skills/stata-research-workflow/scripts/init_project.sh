#!/usr/bin/env bash
# init_project.sh: scaffold a reproducible STATA research project
# Usage: bash init_project.sh <project_path> [project_name]
set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: bash init_project.sh <project_path> [project_name]" >&2
  exit 1
fi
ROOT="$1"
NAME="${2:-$(basename "$ROOT")}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -e "$ROOT/master.do" ]; then
  echo "Refusing to overwrite: $ROOT/master.do already exists" >&2
  exit 1
fi

mkdir -p "$ROOT"/code/{01_clean,02_descriptives,03_estimation,04_robustness,programs} \
         "$ROOT"/data/{raw,intermediate,analysis} \
         "$ROOT"/output/{tables,figures,estimates,logs} \
         "$ROOT"/ado/plus "$ROOT"/paper

for d in data/raw data/intermediate data/analysis output/tables output/figures \
         output/estimates output/logs ado/plus code/programs; do
  touch "$ROOT/$d/.gitkeep"
done

sed "s/__PROJECT__/$NAME/g" "$HERE/master.do" > "$ROOT/master.do"
cp "$HERE/00_setup.do"            "$ROOT/code/00_setup.do"
cp "$HERE/01_clean_template.do"   "$ROOT/code/01_clean/01_clean_source1.do"
cp "$HERE/table_template.do"      "$ROOT/code/03_estimation/01_main_tables.do"
cp "$HERE/graph_template.do"      "$ROOT/code/03_estimation/02_main_figures.do"
for s in 02_descriptives 04_robustness; do
  printf '*==== %s/01_%s.do ====\n* Purpose:\n* Inputs : $analysis/...\n* Outputs: $tables/... $figures/...\n' \
    "$s" "$s" > "$ROOT/code/$s/01_$s.do"
done

cat > "$ROOT/.gitignore" <<'EOF'
# data (licensed / large) - keep folder skeleton
data/*/*
!data/*/.gitkeep
# logs and Stata binaries
output/logs/*
!output/logs/.gitkeep
*.smcl
*.log
*.gph
*.ster
*.dta
!data/crosswalks/*
# LaTeX build
paper/*.aux
paper/*.bbl
paper/*.blg
paper/*.out
paper/*.synctex.gz
paper/*.fdb_latexmk
paper/*.fls
# OS
.DS_Store
Thumbs.db
EOF

cat > "$ROOT/.gitattributes" <<'EOF'
*.do   text eol=lf
*.ado  text eol=lf
*.sthlp text eol=lf
*.tex  text eol=lf
*.md   text eol=lf
*.dta  binary
*.gph  binary
*.ster binary
*.eps  binary
*.png  binary
EOF

cat > "$ROOT/README.md" <<EOF
# $NAME: Replication Package

Follow the Social Science Data Editors template:
https://social-science-data-editors.github.io/template_README/

## Overview
Run \`master.do\` after setting the root path for your user. Expected runtime: TBD.

## Data Availability and Provenance Statements
TBD: one entry per source (provider, access, licence, citation, date accessed).

## Computational Requirements
Stata version: TBD. Packages are pinned in \`ado/\` (installed by \`code/00_setup.do\`).

## List of Tables and Figures
| Exhibit | Program | Output file |
|---|---|---|
EOF

if command -v git >/dev/null 2>&1 && [ ! -d "$ROOT/.git" ]; then
  git -C "$ROOT" init -q
  git -C "$ROOT" add -A
  git -C "$ROOT" commit -q -m "chore: scaffold project structure" || true
fi

echo "Project scaffolded at $ROOT"
find "$ROOT" -path "$ROOT/.git" -prune -o -type f -print | sort
