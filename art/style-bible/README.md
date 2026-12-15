# NETRUN style bible, Stage 0

Everything in this folder is rendered from real Godot scenes (`tools/art/render_previews.sh`), not drawn in an image tool:
each `*_480x270.png` is a 480x270 render of a scene with the project Theme, and `*_480x270_3x.png` is the same image scaled by an
integer factor with nearest neighbour. `tools/art/palette_check.py` fails the build if any pixel is off the 17-color palette.

| Preview | Godot scene |
|---|---|
| `gameplay_480x270.png` | `src/ui/screens/gameplay_screen.tscn` ("inside the PC": simplified score rail, guarded and open Databases, cropped hand) |
| `gameplay_pay_scrape_480x270.png` | `art_preview/gameplay_pay_scrape.tscn` (gameplay screen plus the PAY SCRAPE? prompt) |
| `gameplay_tooltip_480x270.png`, `..._card_` | the gameplay screen with focus on the Glass Cannon special (`--focus=Board/Cards/Card8/Tip`) and a regular Queen of Hearts hovered |
| `gameplay_tooltip_daemon_480x270.png`, `..._database_`, `..._database_open_` | the same screen with a Daemon, the ICE-guarded Database and the open Database focused |
| `gameplay_hand_preview_480x270.png` | `art_preview/in_pc_hand_preview.tscn` (two cards selected, a hand card raised by hover) |
| `card_gallery_480x270.png` | `art_preview/card_gallery.tscn` (52 regular mini cards with corner marks only, 10 special mini cards) |
| `card_samples_480x270.png` | `art_preview/card_samples.tscn` (Card L: regular corner-mark cards, back, common, uncommon and rare specials with a center emblem) |
| `card_modes_480x270.png` | `art_preview/card_modes.tscn` (four color, classic, high contrast suit modes) |
| `ui_kit_480x270.png` | `art_preview/ui_kit.tscn` (buttons, plates, chips, bars, checkboxes, icons, fonts) |
| `font_test_480x270.png` | `art_preview/font_test.tscn` (Galmuri9 at 10, Galmuri7 at 8, Galmuri11 Bold at 12 and 24) |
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

## HUD revision (user feedback on the first mockup)

References (in the Project store `uploads/`): the Balatro HUD, the Citizen Sleeper UI and the Balatro tooltip.

- **Reading order of the left column** follows the Balatro idea without copying its layout: level name, a TARGET plate with the large
  number and the REWARD, a SCORE well with a thin progress bar, a plate with the hand name and two emphatic blocks (Points on teal,
  Mult on crimson) where the score math lives, then discrete RUNS and DISCARDS boxes. The level rule moved to a top-bar chip.
- **Citizen Sleeper treatment**: calm sans, dark soot plates with 1 px rules (`BoxPlate`, `BoxPlateHi`, `BoxPlateGold`), flat chips,
  thin bars (`ProgressBarThin`), accents kept to lime, teal, gold and amber. No colors were added; every pixel stays on the 17 colors.
- **Fonts**: Galmuri (SIL OFL 1.1) replaces m5x7 and m6x11plus for the UI. Body Galmuri9 at 10, captions Galmuri7 at 8 (sage), numerals
  and headings Galmuri11 Bold at 12, slam text Galmuri11 Bold at 24. Antialiasing, hinting and subpixel positioning are off, and only
  these design sizes are used, so every glyph pixel is one screen pixel (see `font_test`). Licence evidence: `assets/fonts/CREDITS.md` and `OFL-Galmuri.txt`.
  Contrast rules still hold: crimson, violet, magenta, rose and slate are never text on dark; frost on crimson (Mult) uses the bold display font only.
- **Facts in the mockup follow the catalogues**: Level 2 "NightMarket Core" (target 520, reward 5, Rationed Net: 2 discards), Archive-7 as a tier II
  Database (defense 180) guarded by Tripwire and Tarpit, Vault-2 as a tier I Database with no ICE, Scrape Costs from
  `IceCatalogue`, a spade Flush using Chameleon as a spade (Points 90 with Cache Line, Mult 4, SHRED 5 on the last scoring card).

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

## In-PC layout (third feedback)

The gameplay screen is a perspective room: Databases on the back wall in front of a faint original server face. A Database guarded by ICE is
the same rack sprite recolored (teal screens, rose lamps, frost rims) inside an animated protection outline with a shield seal, so it differs
by silhouette and markings as well as color; an open Database has none of these. The left rail holds only the Main Server name, the target,
the current score and a compartmented plate with the hand name and Points x Mult; the right rail holds creds, a small RAM readout, small
Daemon slots, quiet Run/Discard and the deck. `HandBoard` keeps the selected row over a hand cropped by the bottom of the screen
(`tests/ui/hand_board_test.gd`). The pay prompt (`gameplay_pay_scrape`) still lists each ICE cost on its own row.

### Polish pass (`tools/art/build_in_pc.py`)

- **Room and depth**: the back wall has bays, a faint violet glow behind the face and a baseboard; the Databases stand on a lit shelf drawn over the face
  (`bg_in_pc_shelf_248x21.png`) with a dithered contact shadow under each one. The shelf front carries the name strips, so nothing floats.
- **Rails**: both rails are one piece of chrome (`ui_rail_*`): a lit edge toward the room, rivets, a dither shadow cast onto the room, and every block
  on a plate on the same 4 px rhythm (creds, RAM and Daemons module, actions, deck on the right; name, target, score plate and hand plate on the left).
- **Counters**: Run and Discard show what is left as pips under the button (lime and amber lit, dark when spent) instead of badges over the label; the
  deck count straddles the deck's top edge; the selection counter is a tab beside the row that turns lime at 5/5 and flashes amber on a rejected pick.
- **Cards and slots**: every card has a dither drop shadow (`ui_card_cast_50x72.png`); empty selected slots are dashed outlines (`ui_card_slot_48x68.png`).
- **Feedback**: cards rise on hover and focus; Databases and Daemons show the focus ring on hover as well as keyboard focus.
- **Pay Scrape**: shield icons replace the placeholder squares, each row sits in a well, each ICE cost is a score deduction in points (`-40 pts`, no coin), Net score and Breach are two aligned stat blocks and the room
  behind is dimmed with a 1-in-4 dither (`ui_scrim_336x134.png`), all on the 17-color palette without alpha. While the prompt is open the screen is post-commit:
  one run is spent (pips and `RUNS LEFT` agree) and Run and Discard are locked.

## Card faces (second feedback)

Regular cards (A to K, four suits) carry rank and suit corner marks only (top-left, repeated rotated 180 degrees bottom-right), on neutral
bone stock with a blank center and no portraits. Special cards keep their fixed rank and suit corner marks and add a central emblem plate
holding the existing 12x12 effect icon at native size (no scaling), with a rarity band color, 4 rays for uncommon, 8 rays and a top tab for rare,
so rarity never depends on color alone. Effect text stays in the tooltip. `tests/art/test_cards.py` checks the blank centers and the emblems.

## Placeholders that Stage 1 to 3 replace

- The subroutine icon and code chip in the pay prompt (ICE tiles show a numbered chip for subroutines that have no icon yet) are placeholders.
- Database node art and the protection aura are scripted placeholders; the three ICE qualification sprites are not used by the gameplay screen any more.
- The Database defense number sits on a small plate over the lower right corner of the node art because the 60 px name strip cannot hold both.
- Special card emblems reuse the 12x12 effect icons; larger hand-drawn or generated emblems are a Stage 2 decision.
