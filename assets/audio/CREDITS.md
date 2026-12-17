# Audio credits

Sound effects and the Hub loop come from [soundza.com](https://soundza.com). Thanks to soundza.com for the free sounds.
They are under the [Soundza Standard License](https://soundza.com/license), not under this repository's terms (see
`SOUNDZA-LICENSE.txt`). Each file was processed for NETRUN by `tools/audio/build_audio.py`: trim, pitch, band filter,
light bit-crush and level. The exact chains are in `tools/audio/sources.json`.

The current set uses Soundza's keyless sample sounds. A curated search set and generated loops will replace them once
the build runs with `SOUNDZA_API_KEY`. The file names stay the same.

| File | Used for | Source | Soundza id |
|---|---|---|---|
| `sfx/ui_press.wav` | Button press | [UI Click](https://soundza.com/sound/ui-click) | `cmvcmc87hgzf3uucy2sw01dvc` |
| `sfx/card_hover.wav` | Card hover | [UI Click](https://soundza.com/sound/ui-click) | `cmvcmc87hgzf3uucy2sw01dvc` |
| `sfx/card_select.wav` | Card select / deselect | [UI Click](https://soundza.com/sound/ui-click) | `cmvcmc87hgzf3uucy2sw01dvc` |
| `sfx/card_deal.wav` | Card dealt into the hand | [Swipe UI Transition](https://soundza.com/sound/swipe-ui-transition) | `cmujgwiaemieyyycjr33k5tab` |
| `sfx/card_play.wav` | Played cards fly to the target | [Quick Air Whoosh](https://soundza.com/sound/quick-air-whoosh) | `cmujf9hu5kt4uctc82ipzfo2x` |
| `sfx/run.wav` | RUN | [Small Laser 3](https://soundza.com/sound/small-laser-3) | `cmv5n0uyt017t06l40vm4kdqv` |
| `sfx/discard.wav` | DISCARD | [Swipe UI Transition](https://soundza.com/sound/swipe-ui-transition) | `cmujgwiaemieyyycjr33k5tab` |
| `sfx/score_tick.wav` | Score count-up tick | [UI Click](https://soundza.com/sound/ui-click) | `cmvcmc87hgzf3uucy2sw01dvc` |
| `sfx/score_pop.wav` | Score popup / Main Server gain | [Pop-Up Notification Chime](https://soundza.com/sound/pop-up-notification-chime) | `cmujgiu330pk9elyt85dggi9i` |
| `sfx/breach_hit.wav` | Database breach / hit | [Punch Impact](https://soundza.com/sound/punch-impact) | `cmvcm7a6809ezelyj5xjojlco` |
| `sfx/ice_fire.wav` | ICE subroutine fires | [Error Beep](https://soundza.com/sound/error-beep) | `cmujgpldqzlhc2mvxt816d8ny` |
| `sfx/probe_reveal.wav` | Probe maps an offline Database | [Power-Up Apply Chime](https://soundza.com/sound/power-up-apply-chime) | `cmvjojndbtrytenjwifst69oo` |
| `sfx/access_granted.wav` | ACCESS GRANTED | [Level Complete Victory Stinger](https://soundza.com/sound/level-complete-victory-stinger) | `cmukcoyaw6cw3tgbqo1uoedvs` |
| `sfx/connection_lost.wav` | CONNECTION LOST | [8-Bit Game Over Jingle](https://soundza.com/sound/8-bit-game-over-jingle) | `cmukcq5xz7yxa5bcws4c454e8` |
| `music/hub_loop.ogg` | Hub music (loop) | [Ambient Arp Pad](https://soundza.com/sound/ambient-arp-pad) by LABADI | `cmtl4ineo89bx3g5mpe112h4b` |
| `music/combat_loop.ogg` | Combat music (loop) | NETRUN original, synthesized by `tools/audio/build_audio.py` (placeholder) | — |
