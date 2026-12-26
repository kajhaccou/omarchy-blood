#!/usr/bin/env bash
set -euo pipefail
# The router discovers commands beside its invocation path. Keep symlinks intact.
router=$(type -P omarchy)
export CATALOGUE_BIN="$(cd -- "$(dirname -- "$router")" && pwd)"
export OMARCHY_SYSTEM_BIN_DIR='' LC_ALL=C
echo "Scanning $CATALOGUE_BIN with $router"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"$router" commands --json > "$tmp/reference"
python3 - "$tmp/reference" <<'PYTHON'
import json, os, sys
from pathlib import Path
rows = json.loads(Path(sys.argv[1]).read_bytes())["commands"]
directory = Path(os.environ["CATALOGUE_BIN"])
for row in rows:
    file = directory / row["binary"]
    if not file.is_file() or not os.access(file, os.X_OK):
        sys.exit(f"Unexpected command outside the scan set: {file}")
print(f"{len(rows)} visible commands")
PYTHON
./omarchy-commands-blood > "$tmp/candidate"
cmp "$tmp/reference" "$tmp/candidate"
echo "JSON output matches byte for byte."
if [[ ${CHECK_ONLY:-0} == 1 ]]; then exit 0; fi
out=$(mktemp -d ./results.XXXXXX)
hyperfine --shell=none --warmup 5 --runs 30 --export-json "$out/timings.json" \
  'omarchy commands --json' './omarchy-commands-blood'
echo "Saved $out/timings.json"
python3 - "$out/timings.json" <<'PYTHON'
import json, sys
rows = json.load(open(sys.argv[1]))["results"]
# Hyperfine 2 groups statistics by metric. Version 1 used flat rows.
baseline, blood = stats = [
    row["summary"]["time_wall_clock"] if "summary" in row else row for row in rows
]
for row, timing in zip(rows, stats):
    print(f"{row['command']}  {timing['mean']*1000:.3f} ms (SD {timing['stddev']*1000:.3f} ms)")
print(f"Omarchy mean / Blood mean = {baseline['mean']/blood['mean']:.3f}")
PYTHON
