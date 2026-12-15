# NETRUN style bible, Stage 0

Everything in this folder is rendered from real Godot scenes (`tools/art/render_previews.sh`), not drawn in an image tool:
each `*_480x270.png` is a 480x270 render of a scene with the project Theme, and `*_480x270_3x.png` is the same image scaled by an
integer factor with nearest neighbour. `tools/art/palette_check.py` fails the build if any pixel is off the 17-color palette.

| Preview | Godot scene |
|---|---|
| `gameplay_480x270.png` | `src/ui/screens/gameplay_screen.tscn` (GDD 14.1 layout) |
| `gameplay_pay_scrape_480x270.png` | `art_preview/gameplay_pay_scrape.tscn` (gameplay screen plus the PAY SCRAPE? prompt) |
| `card_gallery_480x270.png` | `art_preview/card_gallery.tscn` (52 regular and 10 special mini cards) |
| `card_samples_480x270.png` | `art_preview/card_samples.tscn` (Card L: regular, back, common, uncommon and Rare specials, a selected card) |
| `card_modes_480x270.png` | `art_preview/card_modes.tscn` (four color, classic, high contrast suit modes) |
| `ui_kit_480x270.png` | `art_preview/ui_kit.tscn` (buttons, frames, bars, checkboxes, icons, fonts) |
| `font_test_480x270.png` | `art_preview/font_test.tscn` (m5x7 at 16, m6x11plus at 18 and 36) |
| `qualification_contact_sheet.png` | the six Sprite Fusion qualification sprites, raw (top) and after `snap_to_palette` (bottom) |

## Rebuild

```bash
python3 tools/art/gen_palette_gd.py          # palette.gd, netrun17.png and the GIMP palette from the .hex file
python3 tools/art/build_cards.py             # card sheets from the pixmaps in art/sources
python3 tools/art/build_ui_kit.py            # frames, buttons, bars, icons
python3 tools/art/build_nodes.py             # node placeholders and ICE/Daemon qualification sprites
tools/art/render_previews.sh                 # renders the scenes under Xvfb, normalizes and palette-checks them
python3 tools/art/palette_check.py --code    # the gate: images, palette files and color literals in code and scenes
```

The scenes, the Theme (`src/ui/theme/netrun_theme.tres` and its StyleBoxTexture files) and the SpriteFrames are Godot resources.
The scripts only produce pixels (card sheets, UI kit, node placeholders) and check them.

## Generator qualification (Sprite Fusion), verdict: GO

Six single 32 px generations (3 ICE, 3 Daemon icons) with the saved palette `netrun-evangelion17`, 18 credits (balance 352 to 334).

- Every output was already 100% on palette with only alpha 0 or 255. The free `snap_to_palette` call changed 0 pixels, so the generator
  honors the palette and the snap is a pure safety net.
- The only fix needed is the outline color: outlines come back black (`#000000`), mapped to soot (`#140e0b`) by `tools/art/cleanup.py`.
- Style is consistent across calls (dark outline, dithered shading, top-left light) and reads at 32x32 on the navy board.
  ICE came out as crystal clusters with red eyes (three usable variants); Daemon chips are clean and distinct. Usable yield 5 of 6.
- Cost model confirmed: 3 credits per single up to 80 px, so the 330-credit cap leaves room for the Stage 2 and 3 plan in `art/ledger/budget.yaml`.
- Weak spots: faces and fine text are not generated (cards and glyphs stay pixmap or script art); animation frames are derived by
  palette swaps in `build_nodes.py`, not generated.

The prompts are in `art/prompts/stage0_qualification.yaml`; the credit ledger is `art/ledger/credits.csv` (numbers only, no key).

## Placeholders that Stage 1 to 3 replace

- Card portraits (J, Q, K) and the 12x12 ICE mini sprite in the pay prompt are placeholders.
- Main Server and Database node art are scripted placeholders; ICE tiles use the three qualification sprites.
- The ICE tile moves the Salvage crate to (50, 24): the spec places the Scrape Cost chip and the crate both near (36 to 59, 2).
- The Database name strip shows the defense number only (no "def" word): a 60 px strip cannot hold a name plus "def N" in m5x7.
