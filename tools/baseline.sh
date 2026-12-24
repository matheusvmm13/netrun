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
	report="$(BOT="$bot" JACK_OUT=never tools/run_sim.sh)"
	grep -q "Rejected commands (must be 0): 0" <<<"$report"
	{
		echo "Made by \`tools/baseline.sh\`: \`MODE=demo BOT=$bot JACK_OUT=never JOBS=$JOBS SEED=$SEED tools/run_sim.sh\`."
		echo
		echo "$report"
	} >"$OUT/$bot.md"
done
{
	echo "# Jack Out policies, demo rules, $JOBS seeds from $SEED"
	echo
	echo "Made by \`tools/baseline.sh\`: \`MODE=demo SUMMARY=row\` with each BOT and JACK_OUT below."
	echo "Every policy plays the same seeds, so Jobs are identical up to the exit. ± is the 95% range."
	echo
	columns="$(sed -n '/^const JACK_OUT_COLUMNS/,/]$/p' src/tools/sim/sim_report.gd | grep -o '"[^"]*"' | tr -d '"' | paste -sd'|' | sed 's/|/ | /g')"
	echo "| Bot | Policy | $columns |"
	echo "|---|---|$(sed 's/[^|]//g; s/|/---|/g' <<<"$columns")---|"
	for bot in heuristic novice; do
		for policy in never after1 after2 after3 trace30 trace50 stakes careful; do
			row="$(BOT="$bot" JACK_OUT="$policy" SUMMARY=row tools/run_sim.sh | sed -n 's/^ROW //p')"
			echo "| $bot | $policy | $row |"
		done
	done
} >"$OUT/jack-out.md"
echo "Baseline saved in $OUT"
