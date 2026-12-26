#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$PWD/../.tools:$PATH" LC_ALL=C.UTF-8
export TAB_SCANNER="$PWD/scan"
tmp=$(mktemp -d /tmp/omarchy-tab.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
export BLOOD_CACHE_DIR="$tmp/cache"
ref=/usr/share/omarchy/default/bash/completions
echo "a19c05f8b9d6e5429ba6c3c1ec13f685a9514bc9fd58a86fca0726b405da3202  $ref" | sha256sum -c -
blood --version
blood check
blood build tabscan.main --release --opt 3 -o scan
# Only substitute the metadata and filename loops in the verified script.
{ head -n 269 "$ref"; cat scan.bash; tail -n +312 "$ref"; } > "$tmp/candidate"
bash -n "$tmp/candidate"
python3 verify.py "$ref" "$tmp/candidate"
[[ ${CHECK_ONLY:-0} == 1 ]] && exit 0
out=$(mktemp -d ../results.XXXXXX)
commands=()
for group in "" snapshot models; do
  for source in "$ref" "$tmp/candidate" standalone.bash; do
    commands+=("bash query.sh $source 5 $group ''")
  done
done
hyperfine --shell=none --warmup 5 --runs 30 --export-json "$out/timings.json" "${commands[@]}"
echo "Saved $out/timings.json"
python3 report.py "$out/timings.json"
