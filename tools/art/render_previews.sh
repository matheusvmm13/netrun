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
)
for name in "${!SCENES[@]}"; do
  xvfb-run -a -s "-screen 0 1280x800x24" "$GODOT" --path . --rendering-driver opengl3 \
    -s tools/art/render_scene.gd -- "${SCENES[$name]}" "$OUT/${name}_480x270.png" 480x270 "$SCALE" > /dev/null
done
python3 tools/art/palette_check.py --fix "$OUT" > /dev/null
python3 tools/art/palette_check.py "$OUT"
