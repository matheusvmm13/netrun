# NETRUN

Cyberpunk hacking roguelite built on poker hands (design: NETRUN GDD v2, kept in the project store, not in this repo). A job is four levels (L1 to L3 plus a boss). Each level is a layout of targets (the Main Server and Databases) guarded by ICE; you play poker hands as runs, score through a fixed pipeline, install Daemons and shop between levels.

This repository holds the **pure-logic core, a headless balance simulation, tests and a prototype slice**. The project entry `src/game/run_flow.tscn` starts a Standard Issue job on Corner Ledger (the Open Board), offers a database card pick on breach, and returns to the hub. Shop and later levels are not in the slice.

- Engine: **Godot 4.7.2**, static-typed GDScript, GL Compatibility renderer. Project settings avoid anything removed in 4.8, so the project should open on 4.8 unchanged.
- Tests: GdUnit4 6.2.3 (`addons/gdUnit4`).
- UI: pixel fonts m5x7 (body) and Galmuri11 Bold (display numerals); Japan Ramen gameplay HUD in `src/ui/screens/gameplay_screen.tscn`.

## Layout

| Path | Contents |
|---|---|
| `src/core/rng` | PCG32 with named streams (`level_gen`, `shuffle`, `data`, `shop`, `salvage`, `effects`); state serializes as decimal strings. |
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
- **Preview equals resolution.** The preview shown before committing a run and the real resolution share the same pure functions (`RunResolver`, `ScrapeRules`, `PreviewBuilder`).

## Commands

```bash
export GODOT=/path/to/godot-4.7.2          # defaults to `godot` on PATH
tools/test.sh                              # all GdUnit4 suites (or: tools/test.sh res://tests/core)
tools/ci.sh                                # hygiene guard + tests + sim smoke run (what CI runs)

# Balance simulation, sharded over all CPUs, merged report on stdout
BOT=heuristic JOBS=5000 SEED=100000 tools/run_sim.sh
BOT=novice    JOBS=5000 SEED=100000 tools/run_sim.sh
BOT=greedy    JOBS=3000 SEED=100000 tools/run_sim.sh

# Try tuning variants without editing data ("Class.FIELD.path=json;...")
tools/sweep.sh "base=" "oc2=DaemonCatalogue.DEFS.overclock.n=2"
```

`run_sim.sh` options: `BOT`, `JOBS`, `SEED`, `UNLOCK` (`all` or a list), `DECK`, `SHARDS`, `BOT_OPTS`, `SET`, `SUMMARY=1`.

## Art and UI

Open `src/ui/screens/gameplay_screen.tscn` in Godot 4.7.2 and press F6. The Japan Ramen HUD has no side rails: top bar (server title, long `current // target` score bar, Menu), Database towers with gold corner brackets, bottom-left terminal well (hand name, target/defense, draw/discard counts) with Daemon icons above, hand fan center-bottom, and `RUN [n/max]` / `DISCARD [n/max]` lower right. Click cards to move them between the cropped hand and selected row, or use Tab, the arrow keys and Enter. Click NightMarket Core or a Database to retarget. Hover or focus cards, Databases and Daemons to inspect them; Escape dismisses a tooltip. After Run or Discard the hand refills from the draw pile.

The hand name changes style with the share of the remaining target the engine predicts will reach the Main Server. Edit `src/ui/theme/hand_tiers.tres` to tune the thresholds. The score bar fills only when points bank. Run resolves a sample with no Scrape payment, counts up the Score, spends the selected cards into the discard pile, and redraws from the draw pile up to hand size (reshuffling discard into draw when empty). Discard spends a discard the same way and redraws the spent count (plus Recycler extras). The Draw dock shows live deck and discard counts. For the separate post-commit payment example, run `art_preview/gameplay_pay_scrape.tscn`, change the checked rows and confirm either option; the committed hand is frozen while the prompt is open.

![In-PC gameplay, rendered at 1440×810](art/style-bible/gameplay_480x270_3x.png)

The 480×270 logical layout uses integer `canvas_items` stretch: nearest-filtered artwork stays pixel-sharp and the font rasterizes at the window resolution. See the [style bible](art/style-bible/README.md) for the separate artwork and glyph-coverage checks.

The UI is built as Godot content (scenes in `src/ui/components` and `src/ui/screens`, the Theme `src/ui/theme/netrun_theme.tres`, SpriteFrames next to the ICE sprites), authored through the Godot MCP toolkit below. `art/` holds the palette, pixmap sources, the credit ledger and the style bible (`art/style-bible/README.md`); `art_preview/` holds the mockup scenes. Run `python3 tools/art/palette_check.py --code` for the palette gate (also part of `tools/ci.sh`) and `tools/art/render_previews.sh` to re-render the previews from the scenes under Xvfb. Sprite Fusion calls go through `tools/art/sf.py` only (key from `SPRITE_FUSION_API_KEY`, 330-credit hard cap, 22-credit floor).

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

Core rules, content, sim and an interactive hand preview are in place. Full command/event UI integration is still pending.
