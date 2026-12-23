#!/usr/bin/env bash
# Saves the demo balance baseline: full reports for the heuristic and novice bots, plus a Jack Out policy comparison.
# Usage: GODOT=/path/to/godot4.7.2 tools/baseline.sh [output dir]
set -euo pipefail
cd "$(dirname "$0")/.."
OUT="${1:-docs/baselines/phase0}"
JOBS="${JOBS:-500}"
SEED="${SEED:-100000}"
export JOBS SEED MODE=demo
mkdir -p "$OUT"
for bot in heuristic novice; do
	BOT="$bot" JACK_OUT=never tools/run_sim.sh >"$OUT/$bot.md"
done
{
	echo "# Jack Out policies, demo rules, $JOBS seeds from $SEED"
	echo
	echo "Every policy plays the same seeds, so Jobs are identical up to the exit."
	echo
	echo "| Bot | Policy | Secured a Payout | Jacked Out | Won | Lost to Trace | Lost out of Runs | Avg Payout (all Jobs) |"
	echo "|---|---|---|---|---|---|---|---|"
	for bot in heuristic novice; do
		for policy in never after1 after2 after3 trace30 trace50; do
			report="$(BOT="$bot" JACK_OUT="$policy" tools/run_sim.sh)"
			grep -q "Rejected commands (must be 0): 0" <<<"$report"
			secured="$(grep '^- Secured a Payout' <<<"$report" | sed -E 's/.*\*\*([0-9.]+%)\*\*.*won ([0-9.]+%), Jacked Out ([0-9.]+%).*/\1|\3|\2/')"
			lost="$(grep '^- Lost the Payout' <<<"$report" | sed -E 's/.*to Trace ([0-9.]+%), out of Runs ([0-9.]+%).*/\1|\2/')"
			avg="$(grep '^- Average Payout' <<<"$report" | sed -E 's/.*\*\*([0-9.]+)\*\*.*/\1/')"
			echo "| $bot | $policy | ${secured//|/ | } | ${lost//|/ | } | $avg |"
		done
	done
} >"$OUT/jack-out.md"
echo "Baseline saved in $OUT"
