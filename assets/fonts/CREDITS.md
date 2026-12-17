# Font credits

## Flat demo UI (current)

- **Space Grotesk** (`space_grotesk_regular.ttf`, `space_grotesk_bold.ttf`) — The Space Grotesk Project Authors, SIL OFL 1.1. See `OFL-SpaceGrotesk.txt`.
- **JetBrains Mono** (`jetbrains_mono_regular.ttf`, `jetbrains_mono_bold.ttf`) — JetBrains, SIL OFL 1.1. See `OFL-JetBrainsMono.txt`. Used for terminal and numeric readout.

## Parked pixel direction

The earlier combat UI used Galmuri (Lee Minseo / quiple, SIL OFL 1.1) and m5x7 (Daniel Linssen, CC0). Those files remain in-tree for the parked pixel art direction; see `docs/ui-art-direction.md`.


---

## Previous notes

# Font credits

The interface and card ranks use `space_grotesk_bold.ttf` (Latin 700), with `space_grotesk_regular.ttf` (Latin 400)
for the unplated Weak hand preview. Both are faces of
[Space Grotesk](https://github.com/floriankarsten/space-grotesk), copyright 2020 The Space Grotesk Project Authors.
Both fonts come from `@fontsource/space-grotesk` 5.3.1, unpacked from WOFF2 to TTF using fontTools.
Keep `OFL-SpaceGrotesk.txt` with the font (SIL Open Font License 1.1).

## Previous artwork and font studies

The earlier UI used the Galmuri family by Lee Minseo (quiple), released under the SIL Open Font License 1.1.
Source: https://github.com/quiple/galmuri, release v2.40.4 (the vector `.ttf` files of the release zip), downloaded on 2026-12-15.
The licence text is `OFL-Galmuri.txt` (copied from the repository's `LICENSE.txt`). It declares no Reserved Font Name, so subsetting and renaming are allowed.

Every Galmuri file here is a Latin subset (Basic Latin, Latin-1 punctuation, the arrows and symbols the UI uses) made with fontTools
(`python3 -m fontTools.subset`), which keeps each file near 30 KB. They were rendered with antialiasing off, hinting off and subpixel
positioning off, and only at the design sizes below, so each glyph pixel lands on one screen pixel.

| File | Design size | Use | Notes |
|---|---|---|---|
| `galmuri9.ttf` | 10 | body text, tooltips, buttons | clean sans, caps 9 px tall, lower case legible at 480x270 |
| `galmuri7.ttf` | 8 | captions and section titles (sage, uppercase) | caps 7 px tall |
| `galmuri11_bold.ttf` | 12 and 24 | numerals, hand name, headings, slam text, Mult chip | caps 11 px at 12, bold numerals |
| `m5x7.ttf` | 16 | former mini card ranks | Daniel Linssen (managore), CC0 per https://managore.itch.io/m5x7 |
| `Silkscreen-Regular.ttf` | n/a | unused, kept with `OFL.txt` until it is removed | SIL OFL 1.1 |

Licence check (Stage 0 revision): the Galmuri repository ships `LICENSE.txt` with the OFL 1.1 text and the copyright line
"Copyright (c) 2019-2025 Lee Minseo (quiple@quiple.dev)"; the release zip is the same file set. OFL fonts may be bundled, embedded and
subset in commercial games as long as the licence text travels with the font and the font is not sold by itself.
Re-check the repository before a release.

Attribution line for the credits screen:

> Space Grotesk by The Space Grotesk Project Authors (SIL OFL 1.1).
