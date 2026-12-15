#!/usr/bin/env bash
# One summary line per tuning variant. Usage: BOT=heuristic JOBS=600 tools/sweep.sh "label=SET string" ...
# Example: tools/sweep.sh "base=" "oc2=DaemonCatalogue.DEFS.overclock.n=2"
set -euo pipefail
cd "$(dirname "$0")/.."
for variant in "$@"; do
	label="${variant%%=*}"
	set_string="${variant#*=}"
	line="$(SUMMARY=1 SET="$set_string" tools/run_sim.sh | grep '^SUMMARY' | sed 's/^SUMMARY //')"
	echo "$label: $line"
done
