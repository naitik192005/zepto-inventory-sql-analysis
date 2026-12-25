#!/usr/bin/env bash
# Download the dataset from the original project, pinned to one commit.
set -euo pipefail
cd "$(dirname "$0")/.."
commit=594c633bc9da10e6c504bf22a8c0b1e680f11272
curl -fsSL -o data/zepto_v2.csv \
  "https://raw.githubusercontent.com/amlanmohanty1/zepto-SQL-data-analysis-project/$commit/zepto_v2.csv"
rows=$(($(wc -l < data/zepto_v2.csv) - 1))
echo "Saved data/zepto_v2.csv ($rows rows)"
