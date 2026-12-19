#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d /tmp/spellbound.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
export XDG_DATA_HOME="$tmp" SPELL_TEST=1
for script in tests/smoke.gd tests/progress_test.gd; do
	timeout 30 ./jugar.sh --headless --script "$script" | tee "$tmp/log"
	grep -qx PASS "$tmp/log"
done
