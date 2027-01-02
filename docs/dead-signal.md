# Dead Signal · network exploration prototype

> On the `prototype/dead-signal-protocols` branch, Protocol Combat is the default and this document describes the **legacy poker mode**. See [dead-signal-protocols.md](dead-signal-protocols.md).

An experimental mode beside NETRUN. Explore a generated AURUM network, breach security with poker hands, collect Daemons and beat THE JUDGE, the Hunter that deploys when Trace reaches 60. The main NETRUN demo is unchanged.

![Netspace](dead-signal/network.png)
![Breach](dead-signal/encounter.png)

## Launch

Godot 4.7.2, from the repository root:

```sh
godot --path . res://src/dead_signal/dead_signal.tscn
```

In the editor, open that scene and choose **Run Current Scene**. F5 still launches NETRUN.

Web build: `python3 tools/itch_demo.py --dead-signal` writes `export/DeadSignal-web.zip`. Serve the unpacked folder with `python3 -m http.server`. Add `?seed=15` to the address to replay a network.

## Controls

| Action | Mouse or touch | Keyboard | Gamepad |
| --- | --- | --- | --- |
| Move | Click a node, click again to go | WASD or arrows (a breach needs two presses) | D-pad |
| Confirm / cancel | Bottom button / right click | Enter / Esc | A / B |
| LINK, CUT, SCAN, BACKDOOR | Sidebar | L, C, X, B | Y is SCAN |
| Use the site you are on | OPEN | E | X |
| Rewards, shop and card pickers | Click | Arrows, Enter (1-6 for rewards) | D-pad, A, B |
| Select cards | Click | 1-8, or left/right then up | D-pad, A |
| Execute, discard, sort | Buttons | Enter, X, R / T | X, Y |
| Deck, help, debug | Buttons | Tab, H, F1 | Back, Start |

The gamepad mapping covers movement, cards, rewards, the shop and confirmation. It has not been tried on hardware and does not reach LINK, CUT or BACKDOOR.

## Decisions taken where the brief left room

- The canvas is 640×360 with integer scaling: 2× at 720p, 3× at 1080p, 4× at 1440p.
- You never stand on active security. You breach it from the node next to it and move in on a win, so a failure cannot retrigger by itself. There is no retreat once a breach starts.
- Clicking a distant enemy walks up to it; the breach needs its own press. ICE spoils are only dropped with SKIP REWARD.
- CUT is refused if it would strand any location. The one exception is isolating the Hunter, which rebuilds only the cut links on its way back after 3 ticks.
- Routers, safehouses and the entry are Backdoor points. SCAN works anywhere.
- The vault has ICE on its ordinary approaches. Hidden links, LINK and BACKDOOR can offer another way.
- "Sector" (TROJAN, BACKLASH) means the whole run.
- TWIN.EXE applies to the Pair hand only.
- Pursuit: one step per 2 ticks, one per tick after 14 ticks, two per tick after 28.
- Upgraded cards give +10 power when they score. The deck cannot drop below 24 cards.

## Code

| Path | Contents |
| --- | --- |
| `src/dead_signal/core` | Rules with no rendering. `ds_balance.gd` holds every tuning number. `ds_scoring.gd` serves both preview and play. |
| `src/dead_signal/view` | Screens, input, drawing and the pixel art. |
| `src/tools/dead_signal` | Automated player and simulation. |
| `tests/dead_signal` | GdUnit4 suites. |

Reused from NETRUN: the hand evaluator, hand table, card model, PCG32 random generator, fonts, sounds and web export script.

## Tests and generation

`tools/test.sh res://tests/dead_signal` runs the Dead Signal suites. `tools/ci.sh` runs everything.

```sh
godot --headless --path . -s res://src/tools/dead_signal/ds_sim.gd -- runs=300 seeds=1000
```

All 1,000 seeds pass validation, each with 10 security nodes and 34 vertices. On average 32 of them lie within 12 steps of the entry.

## Balance observations

These come from an automated player over 300 seeds. It plays the highest-scoring hand, never hacks and does not plan around THE JUDGE's repeat penalty, so it cannot say how hard the game is for a person.

| Measure | Result |
| --- | --- |
| Firewall / advanced / ICE won | 100% / 94% / 85% |
| Hands per breach | 1.7 / 2.2 / 3.1 |
| Boss won | 60% |
| Median / 90th percentile hand | 158 / 380 |
| Pair, Two Pair, Straight, Full House, Flush | 31%, 25%, 15%, 11%, 8% |
| Vertices visited before the Hunter | 30 of 34 |

- **Boss target lowered from 1,200 to 900.** At 1,200 the same player won about one fight in six (median five-hand total 826).
- **Weak suits barely matter.** In 300 fresh hands, double rank changed the best play 6% of the time, and triple only 8%. A bonus to amplification per weak card is the next thing to try.
- **Pairs still lead.** 56% of hands were Pair or Two Pair.
- **Trace may be generous.** The player saw most of the map before deployment. It knows the whole graph, so people will see less.

## Known issues and gaps

- No human has played a full run. The 10 to 15 minute target is unmeasured.
- The browser checks used developer shortcuts to reach the victory and defeat screens.
- BLACK MARKET and WORKSHOP panels were tested by automated clicks in Godot, not in the browser.
- Checked in headless Chromium at 1280×720, 2560×1440, 1920×1080 and an emulated 844×390 touch phone. No real phone, desktop app or gamepad.
- On a phone, text is small and descriptions appear only after a tap.
- There is no music.

## Next playtest

Watch whether the player plans a route around weak suits, ever uses CUT on the Hunter, finds LINK worth 2 Trace, and feels pressed by 60 Trace.
