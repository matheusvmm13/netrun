# Main Server HUD

**Approved visual design · Dead Signal · Component 02 · Split layout C**

![Four Main Server headers showing the corporate emblems and wordmarks, server names and half-filled score bars](main-server.png)

## Layout

Show one header for the current server. The four rows above compare the same layout at 50% progress.

- **Left** — Place the pixel emblem beside the corporation’s custom wordmark. Set the server name below the wordmark in crisp, smaller lettering. Omit the “Targeted” label.
- **Divider** — Use a thin vertical slate rule. Keep its position fixed as the corporation changes.
- **Right** — Center the score above a continuous bracketed meter. Set the banked score in large white Chakra Petch SemiBold and the target in smaller pale slate type. Keep the numbers and brackets in the same positions across servers.

## Corporate identities

| Corporation | Server | Color | Pixel emblem | Wordmark |
| --- | --- | --- | --- | --- |
| Aurum Trust | Corner Ledger | Gold | Bank façade with an A between the columns | Classical uppercase serif |
| Vigil Industries | NightMarket Core | Teal | Surveillance eye over nested chevrons | Condensed, heavy italic capitals |
| Helix Dominion | Helix Biolabs Mainframe | Green | DNA helix forming a leaf | Geometric mixed case |
| Eidolon | AEGIS-9 | Pink | Angular digital mask | Wide, spaced angular capitals |

Use the same corporate accent for the emblem, wordmark and solid meter fill. Keep the glow subtle and the lettering sharp. The mockup establishes the lettering direction. Production wordmark assets and font files are separate work.

## Score behavior

Read the current score and target from the live level. Fill the track by the banked score divided by the target, capped at 100%. Update it as the score counts up after settlement. Reserve forecast stripes for [Trace](trace.md).

The example targets come from the [level table](../../src/core/content/level_table.gd). See the [design document](../gdd-cyberpunk-hacking-roguelite.md) for corporate assignments and the [Main Server HUD](../../src/ui/components/main_server_hud.gd) for current behavior.
