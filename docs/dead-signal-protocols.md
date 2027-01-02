# Dead Signal · Protocol Combat

An experimental combat system inside the Dead Signal network prototype. Exploration, Trace, the Hunter and hacking are unchanged. Breaches use three protocols and one formula:

**POWER × REP × SYNC = BREACH**

- **ADD** every number into POWER.
- **Repeat** numbers to multiply: REP = 1 + cards − distinct numbers.
- **Match protocols** to multiply again: SYNC.

![A synced, replicated execution](dead-signal-protocols/05-stacked.png)

## Branch and launch

Branch `prototype/dead-signal-protocols`, from `prototype/dead-signal-netspace`. Godot 4.7.2, from the repository root:

```sh
godot --path . res://src/dead_signal/dead_signal.tscn            # Protocol Combat
godot --path . res://src/dead_signal/dead_signal.tscn -- --legacy  # poker prototype
python3 tools/itch_demo.py --dead-signal                          # export/DeadSignal-web.zip
```

To play on a phone, `python3 tools/artifact_demo.py` (after the web build) writes `export/artifact/`, the files for a private claude.ai artifact page. Play it sideways.

On the web, `?seed=15` replays a network and `?mode=poker` opens the legacy mode. The title screen also switches MODE, the combat preset (DECK) and the Sync variant, and opens the Combat Lab.

## Scoring rules

The deck is FORCE (red triangle), CACHE (gold square) and GHOST (cyan circle), numbers 1–9: 27 cards.

| Part | Rule |
| --- | --- |
| POWER | Sum of every selected card. |
| REP | 1, plus 1 for every card whose number already appeared. 7 7 5 5 is ×3. |
| SYNC (B, Direct, default) | All one protocol and 2+ cards: × number of cards. |
| SYNC (A, Progressive) | 2 or 3 cards ×2, 4 cards ×3, 5 cards ×4. |

Resolution order, implemented once in `ds_protocol.gd` and used by preview, play, the bot, the Lab and the tutorial:

1. Cards in selection order.
2. Effective numbers (the experimental Wild One).
3. Effective protocols.
4. Printed number.
5. Upgrade (+3).
6. UNDERFLOW.
7. Weak protocol (+3 per card).
8. BLACKLIST or FILTER (half that card).
9. POWER: sum, then CASCADE, OVERCLOCK, BACKLASH, then ZERO DAY (×2).
10. Base REP.
11. Base SYNC.
12. Enemy caps on the base, then FORK, COMPRESSION, MICROCODE, RESONANCE, TRINITY.
13. POWER × REP × SYNC, rounded down once.

## A breach

- Draw 7, select up to 4, **8 bandwidth**. Each card costs 1; each execution adds 1 Trace.
- Cards you keep stay in hand. The hand refills; an empty draw pile reshuffles the used pile.
- 2 discard actions, each up to a register's worth of cards, at no bandwidth or Trace cost.
- Reaching the target wins, even with the last bandwidth. Running out of bandwidth fails.

## Reading a hand

Before you execute, the terminal names every combination:

- Registers that share a number are framed orange and labelled (PAIR 7, TRIPLE 7). Synced cards sit inside one cyan rail.
- Each register shows what its card adds to POWER.
- Cards in hand are badged +REP, +SYNC or +BOTH when they would build on the selection.
- Daemons that the selection would trigger are outlined in the sidebar.

Executing plays the hand out one activation at a time: each card scores, then each multiplier and Daemon is called out, its card or slot lights up, and it joins the ACTIVATED list. This takes about two to four seconds. Click or press a key to skip, or set SPEED x4. With reduced motion the result and the full list appear at once.

## Controls

| Action | Mouse or touch | Keyboard | Gamepad |
| --- | --- | --- | --- |
| Select / deselect | Click a card or its register | 1–9, or left/right then up | D-pad, A |
| Reorder | `<` between registers | | |
| Execute | EXECUTE | Enter | X |
| Discard | DISCARD | X | Y |
| Clear | CLEAR | Esc | B |
| Sort by number / protocol | VALUE / PROTO | R / T | |
| Deck, help | DECK, HELP | Tab, H | Back, Start |

Netspace controls are the same as in the legacy mode. The gamepad was not tried on hardware and does not reach LINK, CUT, BACKDOOR or sorting.

## Encounters

Targets for Tactical with Direct Sync. Other presets scale them (`DsRules.TABLE`).

| Enemy | Target | Bandwidth | Discards | Win | Fail | Restriction |
| --- | --- | --- | --- | --- | --- | --- |
| Firewall | 140 | 8 | 2 | 5 cr | −2 integrity | none |
| Advanced Firewall | 150 | 8 | 2 | 8 cr | −2 | one of ANTIVIRUS, SCRAMBLER, FILTER, AMPLIFIER |
| Black ICE | 220 | 10 | 2 | 10 cr + reward | −3 | one of COMPRESSOR, ANTIVIRUS, SCRAMBLER, FILTER |
| THE JUDGE | 600 | 12 | 3 | ends the demo | ends the run | BLACKLIST |

- Every Firewall and ICE has a weak protocol: +3 Power per matching card.
- **BLACKLIST:** numbers run in one execution give half Power in the next. They still replicate.
- **ANTIVIRUS** caps base REP at ×2. **SCRAMBLER** caps base SYNC at ×2. **COMPRESSOR** leaves three registers. **FILTER** halves odd numbers. **AMPLIFIER** doubles the weak bonus.
- At 25% Trace, Firewall and Advanced targets rise 12%.
- The restriction of each node is fixed by the seed and shown in Netspace.

## Presets

| Preset | Drawn | Registers | Bandwidth | Target scale, Direct / Progressive |
| --- | --- | --- | --- | --- |
| Micro | 5 | 3 | 6 | 0.55 / 0.50 |
| Compact | 6 | 4 | 8 | 0.85 / 0.75 |
| **Tactical** | 7 | 4 | 8 | 1.0 / 0.85 |
| Extended | 7 | 5 | 10 | 1.25 / 1.1 |
| Classic | 8 | 5 | 10 | 1.4 / 1.2 |

## Deck and equipment

- **Data Cache:** a Daemon, credits, a new protocol card, or a deck change.
- **Workshop:** upgrade, remove, copy or convert one card.
- **Black Market:** Daemons, remove, copy, convert, upgrade and one piece of hardware.
- The deck cannot drop below 15 cards. Copies keep their upgrade and get a new ID.
- **Hardware, 2 slots:** EXPANSION BUS (+1 register, max 5), MEMORY CHIP (+1 card in hand), BATTERY PACK (+2 bandwidth). Sold at markets (12 cr), found in vaults and ICE spoils.

## Daemons (6 slots)

| Daemon | Effect | Legacy counterpart |
| --- | --- | --- |
| OVERCLOCK | +10 POWER | new |
| FORK | +1 REP when a number repeats | TWIN.EXE |
| RESONANCE | +1 SYNC when synced | SNAKE |
| UNDERFLOW | 1–3 give +6 POWER | BLOODSPORT |
| TRINITY | Three protocols: SYNC at least ×2 | new |
| COMPRESSION | Exactly two cards: +1 REP | new |
| MICROCODE | Numbers totalling 10 or less: +2 REP | new |
| CASCADE | Register 01 adds its Power twice | same idea |
| OVERFLOW | 25% of excess carries over, max 60 | same |
| GHOST, RADAR, TUNNEL, SANDBOX, PROXY | Exploration, unchanged | same |
| WORM | Win with REP ×2+: reveal a hidden link | Straight |
| TROJAN | Win synced: a Data Cache, once | Flush |
| GHOST PROTOCOL | Win synced on GHOST: refund 2 Trace | Clubs |
| DIVIDEND | Win synced on CACHE: +3 credits | new |
| BACKLASH | +1 POWER per original link cut, max +6 | amplification |
| ZERO DAY | First execution after a Backdoor: POWER ×2 | ×3 |

## Differences from the poker mode

No hand types, face cards or suits. Bandwidth replaces hands. Every selected card scores. Unplayed cards are a plan, not leftovers. Decks are 27 cards (minimum 15), not 52 (minimum 24). THE JUDGE punishes repeated numbers, not repeated hand types. Advanced security and ICE carry a visible restriction. Hardware is new.

## Decisions made where the briefs left room

An earlier brief that today's rules refer to (presets, hardware, Combat Lab) was not available, so these are choices, not requirements:

- Micro to Classic bandwidth (6, 8, 8, 10, 10) and their target scales.
- Hardware sources and the 12 credit price.
- Which restrictions appear on which enemies. Ordinary Firewalls have none.
- The weak protocol stays on every Firewall and ICE; AMPLIFIER doubles it.
- A discard can throw as many cards as there are registers.
- Wild One is a Combat Lab switch, off by default. With global REP it adds at most 1 REP.
- The Lab's fourth protocol (RELAY) exists only for experiments.

## Code and tests

| Path | Contents |
| --- | --- |
| `core/ds_protocol.gd` | The scoring function |
| `core/ds_protocol_run.gd` | Breaches, equipment and rewards, on top of `DsRun` |
| `core/ds_rules.gd` | Presets and Lab settings |
| `view/ds_terminal.gd` | The combat terminal |
| `view/ds_protocol_screens.gd`, `ds_lab.gd` | Deck, pickers, help, tutorial, Combat Lab |

```sh
tools/test.sh res://tests/dead_signal
S=res://src/tools/dead_signal/ds_protocol_sim.gd
godot --headless --path . -s $S -- section=openings
godot --headless --path . -s $S -- section=encounters fights=1000
godot --headless --path . -s $S -- section=experiments fights=300
godot --headless --path . -s $S -- section=runs runs=300
```

## Balance results

Full tables: [simulation results](dead-signal-protocols/simulation.md).

Bot play only, not human playtesting. Percentages are the efficient bot on Tactical with Direct Sync unless stated.

**Recommendation: keep Direct Sync, with the Tactical preset.**

| | Direct | Progressive |
| --- | --- | --- |
| Full runs won, efficient / greedy bot (300 runs) | 61% / 47% | 67% / 49% |
| Best opening uses SYNC / REP | 56% / 44% | 33% / 67% |
| Best opening fills all four registers | 82% | 96% |
| Mono-protocol deck against an unprepared JUDGE | 37% | 18% |

Direct is one rule to learn, keeps REP and SYNC in balance and leaves more reason to play fewer than four cards. Progressive's advantage is that it weakens the single-protocol deck, though not enough to fix it.

- **Replication and Sync never combine in the starting deck.** There is one copy of each number per protocol, so a synced hand has no repeats. POWER × REP × SYNC only stacks after copying, converting or with Daemons. No opening or simulated execution on the unmodified deck had both.
- **High numbers matter.** Removing 7–9 drops the Firewall win rate from 96% to 39%. Removing 1–3 raises Black ICE from 19% to 66%.
- **Conversion and copies work, one protocol works too well.** Converting four cards raises ICE from 19% to 49%. An all-FORCE deck wins 92%.
- **Daemons are very uneven.** One Daemon moves ICE from 19% to 38% (FORK), 80% (TRINITY), 99% (MICROCODE) or 100% (OVERCLOCK).
- **A fifth register is modest** (ICE 26%). BATTERY PACK is the strongest hardware (ICE 50%).
- **THE JUDGE cannot be beaten by an unprepared deck** (0%). In full runs the efficient bot beat it 68% of the time.
- **Trace:** breaches add about 22 of the 60 Trace that deploys the Hunter.

## Known issues

- UNDERFLOW + MICROCODE + COMPRESSION wins 86% against THE JUDGE (100% under Progressive) and every other fight. This is the first thing to fix.
- OVERCLOCK and MICROCODE alone make Black ICE nearly automatic.
- An all-one-protocol deck dominates.
- Bandwidth and the weak bonus swing results sharply: ICE goes 8% / 19% / 34% at 7 / 8 / 9 bandwidth (its own +2 on top), and 4% / 19% / 50% at weak +0 / +3 / +6.
- Wild One raises ICE from 19% to 58%, so it stays off.
- Judge targets assume a built deck; a run that finds little equipment will lose there.
- On a phone the game fills the screen at an uneven pixel scale, and there is no hover preview.
- Not checked: a real phone or tablet, gamepad hardware, and a full run played by hand. Whole runs were driven through the screen by an automated test and by the bot.

## Next playtest

1. Can a new player predict BREACH before hovering, after the tutorial?
2. Do players notice that REP and SYNC need copies or converted cards to combine, and is that a fun goal or a disappointment?
3. Is 1–9 addition quick enough in the head with four cards and an upgrade?
4. Do players ever choose two or three cards on purpose to save bandwidth?
5. Is the blacklist understood before meeting THE JUDGE, and does it change how players build?
6. Does a run feel paced, with about a third of the Trace going to breaches?
