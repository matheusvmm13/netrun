#!/usr/bin/env bash
# Renders the art_preview scenes and the gameplay screen with the Godot renderer under Xvfb, writes
# 480x270 PNGs plus integer-scaled previews to art/style-bible/, then normalizes and palette-checks them.
set -euo pipefail
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
OUT=art/style-bible
SCALE="${SCALE:-3}"
declare -A SCENES=(
  [gameplay]=res://src/ui/screens/gameplay_screen.tscn
  [gameplay_pay_scrape]=res://art_preview/gameplay_pay_scrape.tscn
  [card_gallery]=res://art_preview/card_gallery.tscn
  [card_samples]=res://art_preview/card_samples.tscn
  [card_modes]=res://art_preview/card_modes.tscn
  [ui_kit]=res://art_preview/ui_kit.tscn
  [font_test]=res://art_preview/font_test.tscn
  # a scene followed by --focus=<node> (keyboard focus) or --hover=<node> (mouse over its visible part) renders with that tooltip open
  [gameplay_hand_preview]="res://art_preview/in_pc_hand_preview.tscn --hover=Screen/Board/Cards/Card6/Tip"
  [gameplay_tooltip]="res://src/ui/screens/gameplay_screen.tscn --focus=Board/Cards/Card8/Tip"
  [gameplay_tooltip_card]="res://src/ui/screens/gameplay_screen.tscn --hover=Board/Cards/Card4/Tip"
  [gameplay_tooltip_daemon]="res://src/ui/screens/gameplay_screen.tscn --focus=SideRail/DaemonSlot2/Tip"
  [gameplay_tooltip_database]="res://src/ui/screens/gameplay_screen.tscn --focus=NodeZone/Database1/Tip"
  [gameplay_tooltip_database_open]="res://src/ui/screens/gameplay_screen.tscn --focus=NodeZone/Database2/Tip"
)
for name in "${!SCENES[@]}"; do
  spec="${SCENES[$name]}"
  extra=""
  [[ "$spec" == *" "* ]] && extra="${spec#* }"
  # shellcheck disable=SC2086
  xvfb-run -a -s "-screen 0 1280x800x24" "$GODOT" --path . --rendering-driver opengl3 \
    -s tools/art/render_scene.gd -- "${spec%% *}" "$OUT/${name}_480x270.png" 480x270 "$SCALE" $extra > /dev/null
done
python3 tools/art/palette_check.py --fix "$OUT" > /dev/null
python3 tools/art/palette_check.py "$OUT"
