#!/usr/bin/env bash
# Runs the GdUnit4 suites headless. Usage: tools/test.sh [res://tests/path ...]
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
targets=("$@")
[ ${#targets[@]} -eq 0 ] && targets=("res://tests")
args=()
for t in "${targets[@]}"; do args+=(-a "$t"); done
out="$(mktemp)"
timeout "${TEST_TIMEOUT:-900}" "$GODOT" --headless --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd --ignoreHeadlessMode "${args[@]}" >"$out" 2>&1
code=$?
sed -r 's/\x1b\[[0-9;]*m//g' "$out" | grep -E 'FAILED|ERROR|Statistics|Overall Summary|Line:|Expecting|but was|but found|SCRIPT ERROR|Parse Error' | grep -vE 'STARTED' || true
rm -f "$out"
exit $code
