# NETRUN style bible, Stage 0

> **Parked for the flat demo.** The current combat UI baseline is **1280×720** with Space Grotesk + JetBrains Mono — see [`docs/ui-demo-flat-direction.md`](../../docs/ui-demo-flat-direction.md). The `*_480x270*` stills and integer nearest-stretch notes below are historical pixel-direction reference, not the live demo.

The scene previews come from Godot 4.7.2 (`tools/art/render_previews.sh`). Each `*_480x270.png` shows the (parked) 480 logical layout;
`*_480x270_3x.png` is a separate 1440×810 render. Judge the type at display scale. The qualification sheet is a static art comparison.

| Preview | Godot scene |
|---|---|
| `gameplay_480x270.png` | `src/ui/screens/gameplay_screen.tscn` ("inside the PC": simplified score rail, guarded and open Databases, cropped hand) |
| `gameplay_hand_strong_480x270.png`, `gameplay_hand_critical_480x270.png` | Same Flush and target, starting at 300 and 360 instead of 240 |
| `gameplay_pay_scrape_480x270.png` | `art_preview/gameplay_pay_scrape.tscn` (gameplay screen plus the PAY SCRAPE? prompt) |
| `gameplay_tooltip_480x270.png`, `..._card_` | the gameplay screen with focus on the Glass Cannon special (`--focus=Board/Cards/Card8/Tip`) and a regular Queen of Hearts hovered |
| `gameplay_tooltip_daemon_480x270.png`, `..._database_`, `..._database_open_` | the same screen with a Daemon, the ICE-guarded Database and the open Database focused |
| `gameplay_hand_preview_480x270.png` | `art_preview/in_pc_hand_preview.tscn` (two cards selected, a hand card raised by hover) |
| `card_gallery_480x270.png` | `art_preview/card_gallery.tscn` (52 regular mini cards with corner marks only, 10 special mini cards) |
| `card_samples_480x270.png` | `art_preview/card_samples.tscn` (Card L: regular corner-mark cards, back, common, uncommon and rare specials with a center emblem) |
| `card_modes_480x270.png` | `art_preview/card_modes.tscn` (four color, classic, high contrast suit modes) |
| `ui_kit_480x270.png` | `art_preview/ui_kit.tscn` (buttons, plates, chips, bars, checkboxes, icons, fonts) |
| `font_test_480x270.png` | `art_preview/font_test.tscn` (Space Grotesk Bold at 8, 10, 12 and 24 logical pixels) |
| `qualification_contact_sheet.png` | the six Sprite Fusion qualification sprites, raw (top) and after `snap_to_palette` (bottom) |

## Rebuild

```bash
python3 tools/art/gen_palette_gd.py          # palette.gd, netrun17.png and the GIMP palette from the .hex file
python3 tools/art/build_cards.py             # card sheets from the pixmaps in art/sources
python3 tools/art/build_ui_kit.py            # frames, buttons, bars, icons
python3 tools/art/build_nodes.py             # node placeholders and ICE/Daemon qualification sprites
python3 tools/art/build_in_pc.py             # room, rails, action states, selection marks, ICE recolor
tools/art/render_previews.sh                 # renders the scenes under Xvfb, normalizes and palette-checks them
python3 tools/art/palette_check.py --code    # the gate: images, palette files and color literals in code and scenes
```

The scenes, the Theme (`src/ui/theme/netrun_theme.tres` and its StyleBoxTexture files) and the SpriteFrames are Godot resources.
The scripts produce pixel art and check rendered scenes. The original 32×31 Database, stacked deck and coin come from Midnight Exchange.

`palette_check.py --code` still enforces the exact 17-color palette on sprites, scene inks and resources. Only antialiased
glyph edges in specific rendered previews may blend. For each size, `render_scene.gd` captures the scene and repeats it
with transparent, black and white font ink, leaving buttons, icons and rich-text backgrounds intact. `validate_previews.py`
requires an opaque, strictly palette-only art pass and verifies that each off-palette pixel has partial glyph coverage and
matches palette ink. It stores a digest of those exact positions and colors in `glyph_edges.json`. A new off-palette pixel,
including one inside a label's bounding box, fails the normal gate. Re-render to update the digests; never edit them by hand.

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

## Midnight Exchange treatment

- Keep the room, the two rows and the two rails. Borrow the dark finish, cut edges, rules and accents, not the concept's
  top bar or skyline. The score is numeric only. There is no selection counter.
- Space Grotesk Bold (SIL OFL 1.1) is the Theme font, with Regular for a Weak hand. Integer `canvas_items`
  scaling lets the engine rasterize glyphs at display resolution while all sprite textures remain nearest-filtered.
  See `assets/fonts/CREDITS.md` and `OFL-SpaceGrotesk.txt`.
- **Sample state**: Level 2 "NightMarket Core" (target 520, score 240, three runs and one discard left), Archive-7 as a tier II
  Database (defense 180) guarded by Tripwire and Tarpit, Vault-2 as a tier I Database with no ICE. The Flush uses Chameleon
  as a spade: 90 points with Cache Line, reduced to 85 by SHRED, with a multiplier of 4. Paying nothing leaves 340 Net
  Score, of which 160 reaches the Main Server. That covers 160 of the missing 280 (Solid); Run counts from 240 to 400.

### Hand strength

Only the name previews a hand. Compare predicted `main_gain` (Net Score on Main, overflow on a Database) with
`target_score - score`. Default to paying nothing; when the Scrape prompt is open, use its checked rows.
The two adjustable percentages live in `src/ui/theme/hand_tiers.tres`. The Theme pairs a label and a plate per tier:

- **Weak** (under 25%): muted Regular text, no plate.
- **Solid** (25% through 60%): bold frost text on indigo.
- **Strong** (above 60%, short of clearing): larger bold text on an edged teal plate.
- **Critical** (clears the server): large text, gold plate and a dithered glow. A 0.24-second shake plays only on entry.

## Tooltips

`src/ui/components/game_tooltip.tscn` is one reusable tooltip: a title, an optional caption line, an optional inner well and, for Daemons only,
a rarity badge. `tip_source.tscn` makes any Control a source: mouse hover or keyboard focus shows it, leaving or losing focus hides it,
Escape dismisses it until the source is left, and a focus ring marks the focused source. The tooltip is placed above, below, right or left
of the source (first fit), clamped to the 480x270 canvas, and never covers the source.

Only three things have tooltips, and `TooltipContent` builds each from the existing catalogues and tables:

- **Cards**: the title (`7 of Spades`), then `+7 points`. Special cards add only the effect description (no effect name, no rarity).
- **Databases**: `Defense 180`, and when the Database is guarded one `ICE Scrape N` line per ICE with that ICE's own cost (never a sum).
- **Daemons**: name, caption, effect and sell price, with the rarity badge.

ICE, the Main Server and the level rule have no tooltip source. Tests: `tests/ui/tooltip_test.gd`.

## In-PC layout

The gameplay screen is a perspective room: Databases on the back wall in front of a faint original server face. A Database guarded by ICE is
the same cylinder sprite recolored (teal highlights, rose lamps, frost rims) inside an animated protection outline with a shield seal, so it differs
by silhouette and markings as well as color; an open Database has none of these. The left rail holds only the Main Server name, the target,
the current score and the hand name; the right rail holds creds, a small RAM readout, small
Daemon slots, Run/Discard and the deck. `HandBoard` keeps the selected row over a hand cropped by the bottom of the screen
(`tests/ui/hand_board_test.gd`). The pay prompt (`gameplay_pay_scrape`) still lists each ICE cost on its own row.

### Polish pass (`tools/art/build_in_pc.py`)

- **Room and depth**: the back wall has bays, a faint violet glow behind the face and a baseboard; the Databases stand on a lit shelf drawn over the face
  (`bg_in_pc_shelf_248x21.png`) with a dithered contact shadow under each one. The shelf front carries the name strips, so nothing floats.
- **Rails**: narrow rules group the original information; gold identifies the target, teal the score caption, and frost the score.
- **Counters**: lime Run and amber Discard share a 10 px label above a centered icon and remaining-use badge.
  Each has normal, hover, pressed and disabled styles. The deck count sits in the lower-right badge.
- **Cards and slots**: every card has a dither drop shadow (`ui_card_cast_50x72.png`); empty selected slots are dashed outlines (`ui_card_slot_48x68.png`).
- **Feedback**: gold brackets identify the target; Database focus overlays them in frost. Cards and Daemons show gold corners on
  hover or keyboard focus. Selected cards have a teal edge and pointer. Hand cards rise far enough to reveal both lower corners.
- **Pay Scrape**: shield icons replace the placeholder squares, each row sits in a well, each ICE cost is a score deduction in points (`-40 pts`, no coin), Net score and Breach are two aligned stat blocks and the room
  behind is dimmed with a 1-in-4 dither (`ui_scrim_336x134.png`), all on the 17-color palette without alpha. While the prompt is open the screen is post-commit:
  one run is spent (Run badge and `RUNS LEFT` agree) and Run and Discard are locked. Either confirmation counts up the
  Score by the resolved Main Server gain without spending another run. The sample ends there.

## Card faces

All cards use stepped transparent corners with light and shadow rims. Each regular suit shares one face; two native `Label` nodes supply the rank.
Regular cards (A to K, four suits) carry rank and suit corner marks only (top-left, repeated rotated 180 degrees bottom-right), on neutral
bone stock with a blank center and no portraits. Special cards keep their fixed rank and suit corner marks and add a central emblem plate
holding the existing 12x12 effect icon at native size (no scaling), with a rarity band color, 4 rays for uncommon, 8 rays and a top tab for rare,
so rarity never depends on color alone. Effect text stays in the tooltip. `tests/art/test_cards.py` checks the blank centers and the emblems.

## Placeholders that Stage 1 to 3 replace

- The subroutine icon and code chip in the pay prompt (ICE tiles show a numbered chip for subroutines that have no icon yet) are placeholders.
- The protection aura is a scripted placeholder. Defense and Scrape costs appear in the tooltip only.
- Special card emblems reuse the 12x12 effect icons; larger hand-drawn or generated emblems are a Stage 2 decision.
