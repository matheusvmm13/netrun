#!/usr/bin/env bash
# Balance simulation: BOT=heuristic JOBS=2000 SEED=1 UNLOCK=all DECK=standard_issue BOT_OPTS=use_databases=false tools/run_sim.sh
# Runs SHARDS parallel Godot processes (default: CPU count) and prints the merged report.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
BOT="${BOT:-heuristic}"
JOBS="${JOBS:-1000}"
SEED="${SEED:-1}"
UNLOCK="${UNLOCK:-all}"
DECK="${DECK:-standard_issue}"
SHARDS="${SHARDS:-$(nproc)}"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
pids=()
files=()
for ((i = 0; i < SHARDS; i++)); do
	out="$TMP/shard$i.json"
	files+=("$out")
	"$GODOT" --headless --path . -s res://src/tools/sim/sim_cli.gd -- \
		--bot "$BOT" --jobs "$JOBS" --seed "$SEED" --shard "$i/$SHARDS" --unlock "$UNLOCK" --deck "$DECK" --bot_opts "${BOT_OPTS:-}" --set "${SET:-}" --out "$out" >/dev/null &
	pids+=($!)
done
for pid in "${pids[@]}"; do wait "$pid"; done
IFS=,
"$GODOT" --headless --path . -s res://src/tools/sim/sim_report_cli.gd -- --in "${files[*]}" --bot "$BOT" --summary "${SUMMARY:-0}" | grep -v '^Godot Engine'
