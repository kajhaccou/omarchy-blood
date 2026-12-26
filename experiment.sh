#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$PWD/.tools:$PATH"
if [[ -z ${BLOOD_CACHE_DIR:-} ]]; then
  BLOOD_CACHE_DIR=$(mktemp -d /tmp/omarchy-blood.XXXXXXXX)
  export BLOOD_CACHE_DIR
  trap 'rm -rf -- "$BLOOD_CACHE_DIR"' EXIT
fi
blood --version
blood check
blood build catalogue.main --release --opt 3 -o ./omarchy-commands-blood
python3 fixtures.py
./compare.sh
