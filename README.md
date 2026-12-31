# NETRUN

Play Kestrel, a runner building Scripts from Force, Ghost, Logic and Cache cards. Crack four corporate servers, turn stolen data into new cards and decide when to secure your Payout. See the [NETRUN design document](docs/gdd-cyberpunk-hacking-roguelite.md).

**Dead Signal prototype** • An experimental network-exploration mode in its own scene, `src/dead_signal/dead_signal.tscn`. See [Dead Signal](docs/dead-signal.md).

**Public demo** • Run the project (F5) for one Aurum Trust Job with Standard Issue: Public Gateway, Transaction Network, Secure Archives, Central Vault. The F6 gameplay scene is still a static development sample. Jack In with a boon, and after each clear take a card or skip. Then Jack Out to secure your Payout or Go Deeper. The Market opens once, after Transaction Network. Inspect ICE reopens a decoded report. Central Vault secures the Payout automatically. See the [GDD](docs/gdd-cyberpunk-hacking-roguelite.md) for the playable scope.

**Reading the board** • Your hand holds cards. Select cards to build a Script, then press **Run** to play it. Power appears at the slam. Spend Power on Scrape to remove ICE or keep it for the target. An Interrupt stops one ICE effect for this Run. Security triggers on Run 3 from the second Server onward, regardless of target. You cannot interrupt it. Trace carries across Servers and reaching 100 ends the Job.

**Extraction playtest** • Press F5, Jack In and clear Public Gateway. Choose **Go Deeper** to continue with the Payout at risk, or **Jack Out** to secure it. The Payout is your clear rewards plus unspent Creds, and the hub shows what each choice secures and risks. Your best Payout is saved, and you can type a seed to replay a Job. After Transaction Network, Go Deeper opens the Market. Hidden Databases stay invisible until you meet their condition, such as executing an Echo or reaching Trace 40.

**Discovery playtest** • Press F5 and Jack In. Try matching ranks, then open Script Library while the cards are selected. Hover or focus a tile for a clue. Execute a Script to save its record. Try All patterns, Base scoring and Hints independently. Escape closes the Library. The game stores knowledge and preferences in `user://script_library_v1.cfg`.

Each server allows six Runs. The Trace forecast includes active ICE effects and Security. Cancel a lethal action to keep the selection or return to a relay after clearing the server to cool Trace.

**Score playback** • Select a Script to see its name, known threats, Trace cost and base Points x Mult. Press Run while the marker on the target is on gold or green for a bonus, then watch `+` and `×` land in order, then the Power slam. Space skips. After the hit, Run History is the optional scoring breakdown. A new job clears history.

**Web** • With Python 3 and Godot 4.7.2 export templates installed, run `python3 tools/itch_demo.py` from the project root. Set GODOT to the absolute editor executable if it is outside PATH. This builds `export/NETRUN-itch.zip` from an isolated copy with editor plugins disabled and bundles the asset notices. On itch.io choose HTML, browser play, 16:9 embed and fullscreen. Locally, unpack the ZIP and use `python3 -m http.server 8000` inside the extracted folder, then open http://localhost:8000.

- Engine: **Godot 4.7.2**, static-typed GDScript, GL Compatibility renderer. Project settings avoid anything removed in 4.8, so the project should open on 4.8 unchanged.
- Tests: GdUnit4 6.2.3 (`addons/gdUnit4`).
- UI uses a 1280×720 canvas with Space Grotesk and JetBrains Mono. F5 starts the live network board. F6 from `src/ui/screens/gameplay_screen.tscn` runs the flat sample. Pixel / 480 direction is parked (see `docs/ui-demo-flat-direction.md`).

## Layout

| Path | Contents |
|---|---|
| `src/core/rng` | PCG32 with named streams (`level_gen`, `shuffle`, `data`, `shop`, `salvage`, `effects`, per-fork `route_cache_N`); state serializes as decimal strings. |
| `src/core/content` | Data tables: cards and effects, combos, starter decks, Daemons, ICE, level table, economy, unlocks, content validator. All tunable numbers live here. |
| `src/core/model` | Plain state objects (job, level, targets, card instances, config). |
| `src/core/rules` | Pure rules: hand evaluator, run resolver (scoring pipeline), Scrape rules, piles, offer and shop generators, level generator, preview builder. |
| `src/core/commands`, `src/core/events` | The command and event vocabulary. |
| `src/core/engine/job_engine.gd` | The job/level state machine. |
| `src/tools/bots` | Greedy, heuristic and novice bots, plus helpers (play finder, quick score, Daemon valuator). |
| `src/tools/sim` | Job runner, statistics, report rendering and the CLI entry points. |
| `tests` | GdUnit4 suites (`core`, `tools`), shared `helpers`, golden `fixtures`. |
| `tools` | Shell scripts: tests, sim, sweeps, CI checks. |

## Design rules the code follows

- **Command/event engine.** `engine.apply(command)` validates the command and returns an array of events; UI code only sends commands and renders events. Invalid commands are rejected without changing state.
- **Determinism.** A job is fully determined by its `JobConfig` (seed, deck, unlocks). The action log replays with `JobEngine.replay(config, log)` (JSON round trips safe) and `engine.digest()` hashes the state. `tests/fixtures/golden_jobs.json` pins 36 jobs; regenerate it only on purpose with `godot --headless --path . -s res://tools/regen_golden.gd`.
- **Shared resolution.** The live preview and Run use the same resolver. The signal expresses strength against the selected target before Scrape. The final score appears on execution.

## Commands

```bash
export GODOT=/path/to/godot-4.7.2          # defaults to `godot` on PATH
tools/test.sh                              # all GdUnit4 suites (or: tools/test.sh res://tests/core)
tools/ci.sh                                # hygiene guard + tests + sim smoke run (what CI runs)

# Balance simulation, sharded over all CPUs, merged report on stdout
BOT=heuristic JOBS=5000 SEED=100000 tools/run_sim.sh
BOT=novice    JOBS=5000 SEED=100000 tools/run_sim.sh
BOT=greedy    JOBS=3000 SEED=100000 tools/run_sim.sh

# Live demo rules (Scrape chosen before the Run, demo Market, extraction report)
MODE=demo JACK_OUT=after2 BOT=heuristic JOBS=500 SEED=100000 tools/run_sim.sh
tools/baseline.sh                          # re-save docs/baselines/phase0 (about an hour on 4 CPUs)

# Try tuning variants without editing data ("Class.FIELD.path=json;...")
tools/sweep.sh "base=" "oc2=DaemonCatalogue.DEFS.overclock.n=2"
```

`run_sim.sh` options: `MODE` (`legacy` or `demo`), `JACK_OUT` (`never`, `after1`-`after3`, `trace1`-`trace100`, demo only), `BOT`, `JOBS`, `SEED`, `UNLOCK` (`all` or a list), `DECK`, `SHARDS`, `BOT_OPTS`, `SET`, `SUMMARY=1`.

## Art and UI

**Live network board** • Press F5 and Jack In. Select a Database to see its route, then click the central Main crystal or use the Main control in the header to retarget. A projected Trace of 75 or more turns the network warning pink. The number and lethal warning stay visible. Reduced motion stops the pulse and route animation.

**Flat sample** • 1280×720 combat UI — see [`docs/ui-demo-flat-direction.md`](docs/ui-demo-flat-direction.md). Space Grotesk (display/body/caption) and JetBrains Mono (terminal/numeric); `canvas_items` + aspect keep + fractional scale; navy `StyleBoxFlat` chrome via `DemoPalette`. Pixel art, Galmuri/m5x7 as primary UI fonts, and 480×270 / 640×360 canvases are **parked**.

Open `src/ui/screens/gameplay_screen.tscn` in Godot 4.7.2 and press F6. The Japan Ramen HUD has no side rails: top Main Server bar (identity, `current // target`, rule, Menu), Database towers with gold corner brackets, left terminal well (Script preview with a strength indicator, target/defense, draw/discard), Daemons/RAM under the terminal, hand fan center-bottom, and compact `>> RUN n/max` / `DISCARD n/max` lower right. Click cards to move them between the cropped hand and selected row, or use Tab, the arrow keys and Enter. Click NightMarket Core or a Database to retarget. Hover or focus cards, Databases and Daemons to inspect them; Escape dismisses a tooltip. After Run or Discard the hand refills from the draw pile.

The terminal combo stamp changes style with the share of the remaining target the engine predicts will reach the Main Server. Edit `src/ui/theme/hand_tiers.tres` to tune the thresholds. The score bar fills only when points bank. On a live run, ICE fire on commit. If the Power covers at least one Scrape Cost, PAY SCRAPE? opens: Left/Right picks an ICE, Space toggles it, Enter confirms, and Esc pays nothing. Paying destroys that ICE; paying nothing leaves it. The run is spent after that choice, then the selected cards go to the discard pile and the hand redraws up to hand size (reshuffling discard into draw when empty). Discard spends a discard the same way and redraws the spent count (plus Recycler extras). The sample board still resolves pay-nothing. The art preview `art_preview/gameplay_pay_scrape.tscn` (1280×720) shows the same prompt with a frozen hand.

The UI is built as Godot content (scenes in `src/ui/components` and `src/ui/screens`, the Theme `src/ui/theme/netrun_theme.tres`). `art/` holds the (parked) pixel palette, pixmap sources, credit ledger and [style bible](art/style-bible/README.md); `art_preview/` holds mockup scenes. Run `python3 tools/art/palette_check.py --code` for the palette gate (also part of `tools/ci.sh`; DemoPalette tokens are allowed for the flat demo). Sprite Fusion calls go through `tools/art/sf.py` only (key from `SPRITE_FUSION_API_KEY`, 330-credit hard cap, 22-credit floor).

## Godot MCP toolkit (optional, for AI-assisted editor work)

The editor plugin [godot-mcp-toolkit](https://github.com/NPGameDev/godot-mcp-toolkit) 1.1.2 is vendored in `addons/godot_mcp_toolkit` and enabled in `project.godot`. It lets an MCP client (Cursor, Claude Code) read and drive the open editor: scene tree, project settings, scripts, playtests, screenshots. `tools/ci.sh`, the unit tests and the sim run headless and do not need it.

Setup (Node.js 22 or newer, Godot 4.2 or newer; this project uses 4.7.2):

1. `.mcp.json` at the project root already has the server entry (`npx -y @npgamedev/godot-mcp-server`; `npx` fetches the bridge on first connect). On Windows wrap it as `"command": "cmd", "args": ["/c", "npx", "-y", "@npgamedev/godot-mcp-server"]`. Alternatively regenerate it from the editor with Project > Tools > MCP Toolkit > Write .mcp.json (it also adds a config version marker the bridge otherwise warns about).
2. Open the project in Godot. If the plugin is not active, enable it in Project Settings > Plugins > Godot MCP Toolkit.
3. Confirm the MCP dock (bottom panel) is listening and the Output log prints `[MCPServer] listening on 127.0.0.1:6550` (the port can be 6550 to 6560).
4. Start or reconnect the MCP client from the project root so it loads `.mcp.json`; the dock's peer count goes up by one.
5. Try a read-only request such as "show the scene tree" or "read the project settings". Troubleshooting: the toolkit's `docs/troubleshooting.md`.

Headless VM or CI box: `xvfb-run -a godot --editor --path . --rendering-driver opengl3` starts the editor with the plugin; the bridge then connects the same way.

## Balance snapshot (seed 100000, all unlocks, 5000 jobs per bot and deck)

| Deck | Level targets | Competent job win | Novice job win |
|---|---|---|---|
| Standard Issue | 100% of the GDD table | 52.0% | 18.1% |
| Monochrome | 175% (`target_pct` in `StarterDecks`) | 46.9% | 19.7% |
| Courier | 155% | 52.5% | 16.0% |

Standard Issue per-level clears (competent): 98.8 / 85.1 / 84.2 / 73.4%. The Monochrome and Courier decks are much stronger than Standard Issue at the same targets (a flush every hand, a 15-card deck), so each deck carries a `target_pct` that scales the level table. The tuning report in the project store (`internal/netrun-sim-report.md`) lists every changed number, the per-deck stats and the targets that are still missed.

## Status

The live demo enables protocols in RunFlow. For a matching core replay set both `protocols` and `rig` to true in the job config. The simulation percentages above describe the earlier rules. For the live demo, use the reports in [`docs/baselines/phase0/`](docs/baselines/phase0/).
