#!/usr/bin/env bash
# Balance simulation: BOT=heuristic JOBS=2000 SEED=1 UNLOCK=all DECK=standard_issue BOT_OPTS=use_databases=false tools/run_sim.sh
# SUMMARY=1 prints one line; SUMMARY=row prints one Jack Out comparison row (demo only).
# MODE=demo plays the live demo's rules (UNLOCK and DECK are fixed there). JACK_OUT=never|after1|after2|after3|trace50|stakes|careful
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
MODE="${MODE:-legacy}"
JACK_OUT="${JACK_OUT:-never}"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
pids=()
files=()
for ((i = 0; i < SHARDS; i++)); do
	out="$TMP/shard$i.json"
	files+=("$out")
	"$GODOT" --headless --path . -s res://src/tools/sim/sim_cli.gd -- \
		--mode "$MODE" --jack_out "$JACK_OUT" --bot "$BOT" --jobs "$JOBS" --seed "$SEED" --shard "$i/$SHARDS" --unlock "$UNLOCK" --deck "$DECK" --bot_opts "${BOT_OPTS:-}" --set "${SET:-}" --out "$out" >/dev/null &
	pids+=($!)
done
for pid in "${pids[@]}"; do wait "$pid"; done
# A shard that rejects its options or crashes writes no file.
for f in "${files[@]}"; do
	[ -s "$f" ] || { echo "Sim shard failed. Check MODE, JACK_OUT and the other options." >&2; exit 1; }
done
IFS=,
"$GODOT" --headless --path . -s res://src/tools/sim/sim_report_cli.gd -- --in "${files[*]}" --bot "$BOT" --summary "${SUMMARY:-0}" | grep -v -E '^(Godot Engine|\[MCP)'
