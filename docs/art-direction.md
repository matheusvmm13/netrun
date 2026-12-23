# Dead Signal visual production

## 01 · Indexed cartridge B — locked

![All ranks and protocols rendered by Godot](hud/indexed-cards.png)

The ivory body occupies 40 × 56 artwork units inside the existing 96 × 136 interaction cell at 2×. Four gold contacts extend upward. Use a cyan selection edge. Keep rank and protocol in the top half so both survive hand clipping.

Use the HUD's Chakra Petch SemiBold for every rank. At the 1280 × 720 reference viewport, draw ranks at 26 px on a common baseline, including 10, J, Q, K and A. Keep rank text independent of the artwork. The live board and reward choice both use ProtocolFace.

## 02 · Protocol symbols A — locked

Use set A on the indexed B card. Keep the lighter strokes and the same silhouette in the corner and center. The rank and small symbol must remain fully visible when the bottom half of the card is concealed.

| Protocol | Symbol | Color |
| --- | --- | --- |
| Force | Lightning bolt | Red |
| Ghost | Open ring | Teal |
| Logic | Two upward chevrons | Purple |
| Cache | Three horizontal bars | Amber |

## 04 · Special cards C — locked

The icon strip occupies rows 18–27 of the 40 × 56 body. Keep it directly under the rank and protocol so all icons remain visible at half height. Standard cards have no strip.

| Symbol | Meaning |
| --- | --- |
| Cyan key | Breaker, including Ghost Key |
| Purple plus | Other modifier |
| Gold hourglass | Single use |

A salvaged special card keeps its effect icon on the left and gains the hourglass on the right. Hover or focus to read the effect and use restrictions.

Edit [badges.ase](../art/cards/badges.ase) in LibreSprite. Export [badges.png](../assets/ui/cards/badges.png) at 1× as three 9 × 9 white masks on transparent pixels, in the order above. Godot applies the colors.

## 05 · Cartridge rack B — locked

[LibreSprite source](../art/cards/cartridge_rack.ase) · [Runtime sprite](../assets/ui/cards/cartridge_rack.png)

The 360 × 12 rail renders at 2× along the bottom of the board. It covers the lower half of resting cards. Focus or hover raises a card by 76 display pixels in 100 ms. Reduced motion skips the transition. Activating a card moves it into the selected row or back into the hand.

Press S to alternate rank and protocol sorting. Alt+R and Alt+P select either order directly. Sorting preserves the selected script.

## 06–08 · Rig B and separate equipment — locked

[LibreSprite source](../art/cards/rig_rail.ase) · [Runtime sprite](../assets/ui/cards/rig_rail.png)

Render the 300 × 26 rail at 2×. Space the five sockets 104 display pixels apart and align their gold contacts with the cartridge pins. Keep empty sockets visible with open corners. The 30-cell meter and the terminal share the same five strength tiers relative to the selected objective.

Keep Daemons in the right column above Hardware. Allow a fourth slot when RAM expands. Script Library and Inspect ICE sit below the terminal.

## Combat art export rules

Use the 1280 × 720 game view to check legibility. Export each sprite at its native resolution. The server room uses nearest sampling at 2×. Keep each Trace state in the same position within its frame so the character stays still as it becomes more alert.

| Artwork | Native PNG size | Validation |
| --- | --- | --- |
| Night Auditor, Prism, Culture and Mirror | 320 × 68 | Four occupied 80 × 68 frames from idle to maximum alert, with a separate palette for each character |
| Open, guarded and offline databases | 32 × 31 | One occupied sprite with its state’s exact palette |
| Corporation logos and equipment icons | 24 × 24 | ENDESGA 32 |
| Tripwire, Sentry, Barrier and Wraith | 96 × 96 | Opaque RGB portraits with approved shading |
| Network frame and grid | 640 × 142 and 410 × 90 | RGBA layers with approved transparency |
| Network fan | 384 × 32 | Twelve horizontal 32 × 32 frames with approved transparency |

Character sheets, database sprites and icons use RGBA with binary alpha. Clear the RGB channels of transparent pixels. The four portraits and three network layers use SHA-256 checks on the decoded samples, including hidden RGB and alpha where present. Lossless recompression is safe within the file size limit. Review a new render in Godot before updating a digest.

Use non-interlaced, 8-bit channels. The combat exports listed in [the validator](../tools/art/palette_check.py) accept untagged PNGs, sRGB intent 0 and standard sRGB chromaticities. Keep ICC profiles, gamma overrides and embedded animations out of the exports. Keep these files under 64 KiB each.

Run `python3 tools/art/palette_check.py --code` from the project root. Add new combat artwork by its exact project path with its native size and palette or approved sample digest. Other sprites retain the existing 17-color rules, with separate checks for icons, tint masks and measured preview edges.

## Asset checklist

- [x] 01 · Indexed body and contacts
- [x] 02 · Protocol symbols A and colors at hand size
- [x] 03 · Shared rank typography
- [x] 04 · Special and single-use badges C
- [x] 05 · Half-hidden hand, focus, hover and sorting
- [x] 06–08 · Rig sockets, signal meter and separate Daemon panel
- [ ] 09–16 · Terminal, existing HUD components, hardware and actions
- [ ] 17–24 · Server room, targets, ICE and reactions


## Editing the indexed card in LibreSprite

Open [indexed_card.ase](../art/cards/indexed_card.ase) in LibreSprite and export the entire 48 × 74 canvas at 1× to [indexed_card.png](../assets/ui/cards/indexed_card.png). Keep white pixels fully opaque and the background transparent. Godot supplies the colors, the selection outline and the live type.

| Region | Origin | Size |
| --- | --- | --- |
| Force, Ghost, Logic, Cache | (0, 0), (12, 0), (24, 0), (36, 0) | 12 × 12 each |
| Gold contacts | (0, 12) | 40 × 6 |
| Ivory body | (0, 18) | 40 × 56 |

The corner and central marks share one source per protocol. At 1280 × 720, nearest sampling renders each source pixel as a 2 × 2 block in the corner and a 4 × 4 block in the center. Check the exported mask with `python3 tools/art/palette_check.py assets/ui/cards/indexed_card.png`.
