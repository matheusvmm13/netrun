> **DEMO UI DIRECTION — for Matheus review.**  
> This document is the **current demo baseline**. Pixel art direction is **PARKED**. Do not treat 480×270 / 640×360 canvases, Galmuri/m5x7 as primary UI fonts, or the 17-colour lock as active for demo chrome.

# NETRUN — Flat demo UI direction

Approved demo presentation. Gameplay rules stay in the GDD; this file covers look, canvas, type, palette tokens, and component roster for the flat combat HUD.

## Style

- **Flat, clean, minimal.** Dark navy surfaces; thin **1 px** borders; corner radius **2–4** via `StyleBoxFlat` (typical chrome uses 3).
- **No** pixel fonts, dither fills, pixel-snap transforms, or nearest-only UI text. Smooth (hinted) text.
- **Tone:** hostile-system / terminal fantasy — Netrunner vocabulary; Balatro-like information hierarchy; sparse chrome.

## Canvas

| Setting | Value |
|---|---|
| Logical size | **1280×720** |
| Stretch mode | `canvas_items` |
| Aspect | `keep` |
| Scale mode | `fractional` |

Region tokens: `CombatLayout` (`CANVAS = 1280×720`). Pixel canvases (480×270, 640×360) are parked.

## Type

| Level | Role | Family |
|---|---|---|
| **Display** | Score / target, combo stamps, primary CTAs | Space Grotesk |
| **Body** | Labels, terminal lines, status | Space Grotesk |
| **Caption** | Secondary captions, pile counts, hints | Space Grotesk |
| **Mono** | Terminal readout, numeric columns, scrape costs | JetBrains Mono |

Nothing essential below **12 px** on the 720 logical canvas. Galmuri / m5x7 are **not** primary UI fonts for the demo.

## Palette tokens (`DemoPalette`)

Mapped in `src/ui/demo_palette.gd` and theme styles. The **17-colour pixel lock is PARKED** for UI chrome.

| Token | Hex | Use |
|---|---|---|
| `NAVY_0` | `#151921` | Room / deepest surface |
| `NAVY_1` | `#1c2230` | Panels / terminal well |
| `NAVY_2` | `#252b3a` | Raised chrome / chips |
| `CREAM` | `#e8e0d0` | Card face |
| `INK` | `#1a1c22` | Text on cream |
| `TEXT` | `#d8dee8` | Primary light text |
| `TEXT_DIM` | `#8a93a8` | Captions / secondary |
| `TEAL` | `#70b0b0` | Progress / info |
| `GREEN` | `#88a070` | Success / projected breach / RUN |
| `AMBER` | `#c2a878` | Defense / rule / DISCARD / scrape |
| `PINK` | `#d08090` | Modifier / card selection |
| `GOLD` | `#caa857` | Database selection ring |
| `BORDER` | `#3a4254` | Thin 1 px borders on navy |

## Components

| Component | Role |
|---|---|
| **MainServerHUD** | Top antagonist strip |
| **Terminal** | Left evaluation well (combo stamp uses HandWeak/Solid/Strong/Critical) |
| **Databases** | Mid-field targets; flat SVG icons |
| **Cards** | Flat cream panels; SVG suits / emblems |
| **ActionPad** | Compact vertical RUN / DISCARD |
| **InteractionWindow / PayScrape** | Floating pay prompt |
| **SystemDock** | Programs / RAM |

Composition hierarchy stays Japan Ramen–shaped. Exact rects live in `CombatLayout`.

## Parked

- Pixel art direction and 480×270 / 640×360 canvases
- Galmuri / m5x7 as primary UI fonts
- 17-colour lock for UI chrome (sprites/art pipeline may still reference it historically)
- Style-bible `*_480x270*` stills — historical; see flat captures under the project store `media/hybrid-ui/`
