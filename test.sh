#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d /tmp/spellbound.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
export XDG_DATA_HOME="$tmp" SPELL_TEST=1
timeout 30 ./jugar.sh --headless --script tests/smoke.gd | tee "$tmp/log"
grep -qx PASS "$tmp/log"
