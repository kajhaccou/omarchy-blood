#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d /tmp/omarchy-search.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
export PATH="$PWD/../.tools:$PATH" BLOOD_CACHE_DIR="$tmp/cache"
base=/usr/share/omarchy
services=$base/shell/services
echo "bbc4965f7b46932bd7127b5d921b977679f2a892e6bd9672f29049d340821bd7  $services/AppSearch.js" | sha256sum -c -
blood --version
blood check
blood build launcher.main --release --opt 3 -o search
cp Probe.qml "$services/AppSearch.js" "$tmp/"
desktop="${XDG_CURRENT_DESKTOP:-}:${XDG_SESSION_DESKTOP:-}:${DESKTOP_SESSION:-}"
HIDDEN_IDS=$({ cat "$base/default/omarchy/launcher.hides"
  "$services/desktop-entries.sh" "$desktop" | awk -F '\t' '$1=="hidden"{print $NF}'
} | jq -Rn 'reduce inputs as $id ({}; .[$id|rtrimstr(".desktop")]=true)')
export HIDDEN_IDS SEARCH="$PWD/search"
export XDG_RUNTIME_DIR="$tmp" XDG_CACHE_HOME="$tmp" QT_QPA_PLATFORM=offscreen
timeout 60 qs --no-color -p "$tmp/Probe.qml" >"$tmp/log" 2>&1 || { tail "$tmp/log"; exit 1; }
grep 'CHECKED' "$tmp/log" || { tail "$tmp/log"; exit 1; }
[[ ${CHECK_ONLY:-0} == 1 ]] && exit 0
out=$(mktemp -d ../results.XXXXXX)
sed -n 's/^.*qml: RESULT //p' "$tmp/log" | jq -se 'select(length==3)' >"$out/launcher.json"
echo "Saved $out/launcher.json"
python3 report.py "$out/launcher.json"
