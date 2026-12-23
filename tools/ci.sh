#!/usr/bin/env bash
# CI-style checks: the art palette gate, GdUnit4 suites, a sim smoke run with zero rejected commands, and the repo hygiene guard.
# Usage: GODOT=/path/to/godot4.7.2 tools/ci.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
export GODOT

echo "== Godot version"
"$GODOT" --version

echo "== Hygiene: no remnants of the superseded game"
if grep -rEIiw --exclude-dir=.git --exclude-dir=.godot --exclude-dir=addons --exclude-dir=reports --exclude=ci.sh \
	-e 'server[ _-]?heist' -e 'heat' -e 'harden' -e 'repair' -e 'river' .; then
	echo "Found terms that belong to the superseded game" >&2
	exit 1
fi

echo "== Art gate: palette (images, palette files, color literals) and art tool tests"
python3 tools/art/gen_palette_gd.py --check
python3 tools/art/palette_check.py --code
python3 -m unittest discover -s tests/art -p 'test_*.py'

echo "== GdUnit4 suites"
tools/test.sh

echo "== Sim smoke (heuristic, 120 jobs)"
BOT=heuristic JOBS=120 SEED=7 tools/run_sim.sh | tee /tmp/netrun_ci_sim.md | sed -n 1,12p
grep -q "Rejected commands (must be 0): 0" /tmp/netrun_ci_sim.md

echo "== Sim smoke (demo rules, heuristic, 60 jobs, Jack Out)"
MODE=demo JACK_OUT=after2 BOT=heuristic JOBS=60 SEED=7 tools/run_sim.sh >/tmp/netrun_ci_demo_sim.md
grep -q "Rejected commands (must be 0): 0" /tmp/netrun_ci_demo_sim.md
grep -q "Secured a Payout" /tmp/netrun_ci_demo_sim.md

echo "CI checks passed"
