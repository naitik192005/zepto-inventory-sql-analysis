#!/usr/bin/env bash
# Rebuild everything from scratch. Usage: bash run.sh [database]
set -euo pipefail
cd "$(dirname "$0")"
db=${1:-zepto}
[ -f data/zepto_v2.csv ] || bash scripts/get_data.sh
psql -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname = '$db'" | grep -q 1 || createdb "$db"
for f in 01_schema 02_load 03_clean; do
  psql -X -q -v ON_ERROR_STOP=1 -d "$db" -f "sql/$f.sql"
done
python3 scripts/export_results.py "$db"
python3 scripts/make_charts.py
