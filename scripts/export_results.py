"""Run every query marked '-- @result name' and save it to results/name.csv."""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
database = sys.argv[1] if len(sys.argv) > 1 else "zepto"

for sql_file in ("04_original_questions.sql", "05_analysis.sql"):
    text = (ROOT / "sql" / sql_file).read_text(encoding="utf-8")
    parts = re.split(r"^-- @result (\w+)\n", text, flags=re.M)[1:]
    for name, query in zip(parts[::2], parts[1::2]):
        out = subprocess.run(
            ["psql", "-X", "--csv", "-v", "ON_ERROR_STOP=1", "-d", database, "-f", "-"],
            input=query, capture_output=True, text=True, encoding="utf-8",
        )
        if out.returncode:
            sys.exit(f"{name} failed:\n{out.stderr}")
        (ROOT / "results" / f"{name}.csv").write_text(out.stdout, encoding="utf-8")
        print(f"{name}: {len(out.stdout.splitlines()) - 1} rows")
