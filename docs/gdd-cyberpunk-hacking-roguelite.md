# NETRUN — Game Design Document

This document is the source of truth for the playable demo. It keeps two kinds of design:

- **Current.** What is on `main` after Demo v0.2 milestones 1 and 2.
- **Planned.** Approved Demo v0.2 work that is not on `main` yet. Milestone 3 was closed without merging (PR #34) and will be rebuilt in fresh code, so it is planned here, not shipped.

Anything that is neither current nor planned is out of this demo.

Engine: Godot 4.7.2, GDScript, kept 4.8-compatible. Numbers are tunable unless marked fixed.

## 1. Pitch and pillars

You are Kestrel, a netrunner. A Job is one break-in against Aurum Trust. You play Scripts from a small deck, crack Servers, steal from Databases, and decide when to Jack Out.

**Hook.** Every hand is a hack. Hit the Server, steal from a Database, or spend Power to tear down ICE, then decide how much of the haul to risk.

| Pillar | Test |
|---|---|
| Deckbuilding first | The deck, Daemons, and Hardware are the build. Databases and the Market change the next Server. |
| Hacking second | Each Run is a choice of target, Script, Interrupt, and Scrape. |
| Extraction third | After a clear, Go Deeper leaves the Payout at risk. Jack Out banks it. |
| Readable enemy | Known threats and a qualitative strength read are visible before commit. Exact Power waits for the slam. |
| Short Job | Four Aurum Trust layers. One Market. About 12–20 minutes. |

## 2. Current demo

F5 starts one Aurum Trust Job with Standard Issue.

| Item | Current rule |
|---|---|
| Corporation | Aurum Trust only |
| Layers | Public Gateway 300, Transaction Network 520, Secure Archives 950, Central Vault 1,050 |
| Deck | Standard Issue, 18 ordinary protocol cards |
| Hand | 8 cards. Play 1 to 5. |
| Runs | 6 per Server |
| Discards | 3, except Transaction Network has 2. Packet Buffer adds 1. |
| After a clear | Go Deeper or Jack Out |
| Market | One Market, after Transaction Network |
| Databases | One accessible Database. The rest stay hidden until a named condition. |
| Scoring | Hide Points, Mult, and Power before commit. Show them in the cascade and slam. |
| UI | Flat 1280×720 demo HUD. Space Grotesk and JetBrains Mono. |

### Job loop

```text
Jack In → Public Gateway
  → Go Deeper or Jack Out
  → Transaction Network
  → Go Deeper or Jack Out
  → Market
  → Secure Archives
  → Go Deeper or Jack Out
  → Central Vault
  → Payout secured, or Job lost
```

A Server is cleared when its score reaches the target. The fourth clear banks the Payout. Running out of Runs, or reaching Trace 100, loses the Job and the unsecured Payout.

### Server loop

```text
Deal 8 cards
  → select a target and 1 to 5 cards
  → optional Scrape
  → Run
  → ICE and Security resolve
  → cascade, slam, then the hit
  → redraw
until the Server is cleared, Runs are gone, or Trace reaches 100
```

A discard swaps up to 5 cards, spends one discard, and adds 1 Trace. It does not spend a Run.

## 3. Cards and Scripts

Every card has a rank and a protocol. Only scoring cards add rank points and trigger effects. Kickers do not. Ranks 2 to 10 score their number. J, Q, and K score 10. A scores 11. The starter has no special effects. F5 uses the starting unlock pool.

| Protocol | Suit mark | Trigger | Benefit |
|---|---|---|---|
| Force | spades | Each unlocked scoring card | +3 Points |
| Ghost | hearts | At least two selected | Interrupt one ICE effect |
| Logic | diamonds | At least two unlocked scoring cards | +1 Mult |
| Cache | clubs | At least two unlocked scoring cards | +1 Cred |

Standard Issue:

| Protocol | Ranks |
|---|---|
| Force | 5, 7, 10, J |
| Ghost | 3, 5, 8, 10 |
| Logic | 3, 4, 6, 8, 10 |
| Cache | 2, 5, 7, 9, J |

Ranks in the deck: 2×1, 3×2, 4×1, 5×3, 6×1, 7×2, 8×2, 9×1, 10×3, J×2.

Special cards can enter later from Databases and the Market. A special card keeps its rank and protocol and adds one effect. The live Job keeps the starting unlock pool.

Starting pool:

| Card | Rank | Effect |
|---|---|---|
| Bonus Packet | 9 | +8 Points |
| Recycler | Q | When discarded, draw 1 extra card |
| Lockpick | 7 | Scrape Cost −10 this Run, once |
| Payload | 8 | +2 Creds on a Database breach |
| Zero Day | 10 | Selecting it grants an Interrupt |
| Surge Chip | 3 | +1 Mult |

Locked catalogue, outside the starting pool:

| Card | Rank | Effect |
|---|---|---|
| Ghost Key | 8 | ICE cannot modify this card. Selecting it grants an Interrupt |
| Wide Net | 3 | A breach reveals 1 extra card |
| Chameleon | 3 | Counts as every protocol for matching |
| Glass Cannon | 2 | ×2 Mult; 25% chance to destroy after the Run |

Zero Day and Ghost Key are ICE-Breakers. Selecting either one grants an Interrupt. Historical jobs without protocols keep the older Breaker rule: matching ranks interrupt the first ICE effect.

### Scripts

| Script | Pattern | Base Points × Mult |
|---|---|---|
| Ping | Highest card | 5 × 1 |
| Echo | Pair | 10 × 2 |
| Double Echo | Two pairs | 20 × 2 |
| Fork | Three equal | 30 × 3 |
| Chain | Exactly three consecutive ranks, ace high | 10 × 2 |
| Stream | Exactly four of one protocol, excluding four equal | 18 × 3 |
| Pipeline | Five consecutive, including A-2-3-4-5 | 30 × 4 |
| Bandwidth | Five of one protocol | 35 × 4 |
| Trinity | Triple and pair | 40 × 4 |
| Swarm | Four equal | 60 × 7 |
| Singularity | Pipeline of one protocol | 100 × 8 |
| Cascade | Five equal | 120 × 12 |
| Nexus | Trinity of one protocol | 140 × 14 |
| Supernova | Cascade of one protocol | 160 × 16 |

Chain, Stream, two Ghosts, all four protocols in one play, and each ICE-Breaker grant an Interrupt. Interrupts stack and stop ICE effects in order on this target for this Run. Spare Interrupts expire. Security cannot be interrupted.

## 4. Scoring presentation

The resolver still computes Points, Mult, and Power. Hiding them is a presentation rule.

| Moment | Show | Hide |
|---|---|---|
| Before commit | Script name, known threats, Trace cost, qualitative strength | Points, Mult, Power, protocol bonus digits |
| After commit | `+` and `×` in order, running Points and Mult | The product |
| Slam | Final Power, then the hit | A second full formula |
| After the hit | Run History as the optional breakdown | Nothing required |

Strength is qualitative and target-relative:

| Read | Meaning |
|---|---|
| Weak | Below 25% of the selected objective |
| Stable | From 25% |
| Strong | From 60% |
| Critical | From 100% |
| Overkill | From 150% |

Unread ICE or a conditional cut makes the read uncertain, and the board says so. Space skips playback. Reduced motion skips it. Generated Power, Scrape spend, and damage that reaches the target stay distinct.

Power is floor(Points × Mult) after ICE, Daemons, and card effects. ICE penalties cannot push Power below 25% of the unguarded result, except Kill Switch, which can end the Run.

## 5. Servers

| Layer | Target | Rule | Main ICE | Security on Run 3 |
|---|---|---|---|---|
| Public Gateway | 300 | None | None | None |
| Transaction Network | 520 | 2 discards | 1 tier I | Lose 1 discard |
| Secure Archives | 950 | Tier II Main ICE | 1 tier II | Draw 1 fewer card |
| Central Vault | 1,050 | Repeat a Script: −1 base Mult, min 1 | 1 tier II, then Black Ice | Lose up to 3 Creds |

A clear pays the layer reward plus 2 Creds per unused Run above the old four-Run budget. Rewards: 4, 5, 6, then 8. Starting Creds: 4.

## 6. Databases

A Database has Defense. If remaining Power meets Defense, the breach succeeds, overflow goes to Main, and the Database is consumed. ICE still on a breached Database vanish. If Power falls short, the Run is spent and the Database stays.

| Tier | Defense | Offer | Regular / special | Special rarity C/U/R |
|---|---|---|---|---|
| I | 20% of target | 3 cards, pick 1 | 75 / 25 | 70 / 25 / 5 |
| II | 35% | 3 cards, pick 1 | 50 / 50 | 55 / 34 / 11 |
| III | 55% | 4 cards, pick 1 | 25 / 75 | 42 / 38 / 20 |

Offers draw from the starting unlock pool. Locked specials do not appear.

Defense for targets 300 / 520 / 950 / 1,050: 60/105/165, 105/180/285, 190/335/525, 210/370/580.

Each layer starts with one accessible Database. Public Gateway and Transaction Network hide two more. Secure Archives and Central Vault hide three. A hidden Database stays invisible, including its cable, until its condition is met.

Conditions: execute an Echo, deal 100+ damage in one Run, execute a Stream, interrupt an ICE subroutine, execute a Full House, or reach Trace 40. Interrupt is offered only when that layer has ICE. Meeting a condition lights the cable and shows a notice. Main damage or a breach alone does not reveal a hidden Database.

## 7. ICE

ICE guard a target. On the live demo, Scrape is paid before the Run. Paid ICE are removed before resolution, so they do not fire on this Run. Scrape still spends Power. Historical jobs without protocols pay after the Run: those ICE have already fired, and payment only stops later Runs.

The board and Inspect ICE keep subroutines unread until a Run. The Scrape encounter shows the effects before commit. Inspect ICE after that Run still reports the ICE name, Scrape cost, and whether it may drop a card.

| ICE | Effects | Scrape on 300 / 520 / 950 / 1,050 | May guard Main |
|---|---|---|---|
| Tripwire | Last scoring card loses 5 points | 25 / 40 / 75 / 85 | Yes |
| Sentry | Mult −1, min 1 | 25 / 40 / 75 / 85 | Yes |
| Tarpit | Lose 1 discard | 30 / 50 / 95 / 105 | Yes |
| Barrier | Last scoring card loses 8 points; shown protocol scores 0 and loses its effect | 25 / 45 / 85 / 95 | Yes |
| Scrambler | Highest scoring card scores 0; draw 1 fewer | 25 / 45 / 85 / 95 | Yes |
| Leech | Lose 3 Creds; Power −10% | 25 / 40 / 75 / 85 | Yes |
| Wraith | Disable card effects this Run; halve base Points | 65 / 115 / 210 / 230 | No |
| Kill Switch | End the Run if Power is below 30% of the target | 65 / 115 / 210 / 230 | No |
| Black Ice | Remove the last scoring card until the next Server; Power −10% | 40 / 75 / 135 / 145 | Boss only |

Kill Switch thresholds: 90 / 155 / 285 / 315. Crowbar cuts Scrape cost by 40% and rounds the result down to 5. A destroyed ICE may drop a one-use Salvage card. Salvage sits in 3 slots, can be a Queen or Ace, and stays hidden until the ICE is destroyed.

Keep these names. Do not rename Wraith, Barrier, Tarpit, or the rest to role labels.

## 8. Trace and Security

Trace carries across Servers. At 100 the Job ends, even if that Run cleared Main. A lethal Run or discard asks for confirmation.

| Source | Trace |
|---|---|
| Base per Run | 4, 5, 7, then 9 |
| Each ICE effect that fires | +1 |
| Security | +3 |
| Discard | +1 |
| Signal Filter | −1 per Run |

The live board keeps the numeric Trace readout hidden during normal play. The meter, warning colour from a projected 75, and lethal confirmation remain. The Market can cool up to 15 Trace once per visit for 4 Creds.

Security fires on Run 3 from Transaction Network onward, on any target. Interrupts and Scrape cannot stop it. The board names the upcoming penalty.

## 9. Market, Daemons, and Hardware

The Market opens once, after Transaction Network, if the player Goes Deeper. It is not offered after every clear.

| Offer | Current stock |
|---|---|
| Daemons | 2, from the starting unlock pool |
| Cards | 1. 50% special. Special rarity 45 / 35 / 20 |
| Hardware | Signal Filter and Packet Buffer |
| Refresh | Replaces Daemons and cards. 3 Creds, then +1 each Refresh this visit |
| Cooling | Once, 4 Creds, up to 15 Trace |

Card prices: regular 2, Common special 4, Uncommon special 6, Rare special 9. The Market has 2 Hardware slots. RAM Board is catalogue content. This demo Market does not stock it.

| Hardware | Price | Current Market |
|---|---|---|
| Signal Filter | 6 | Yes. Every Run adds 1 less Trace |
| Packet Buffer | 6 | Yes. One extra discard on each future Server |
| RAM Board | 8 | No. One extra Daemon slot |

The player starts with 3 RAM. Each Daemon uses 1 RAM. Daemons cannot be installed twice. Selling pays half, rounded down.

Starting pool:

| Daemon | Price | Effect |
|---|---|---|
| Overclock | 7 | +3 Mult |
| Turbo Cache | 6 | +20 Points |
| Twin Process | 6 | +5 Mult if the Script contains matching ranks |
| Force Amplifier | 6 | Each scoring Force gives +2 Mult |
| Crowbar | 9 | Scrape Costs −40%, round down to 5 |
| Backdoor | 9 | Database Defense −40% |

Locked catalogue, outside the starting pool:

| Daemon | Price | Effect |
|---|---|---|
| Spillway | 9 | Database overflow ×2.6 |
| Laundromat | 9 | +5 Creds at the end of every Server |
| Overdrive | 11 | ×1.75 Mult |
| Ghost Protocol | 10 | Interrupt the first 3 ICE effects each Run |

Payout is the sum of clear rewards. Spending Creds does not reduce it. Jack Out or a Central Vault win secures it. A loss forfeits it.

## 10. UI

The playable HUD is the Japan Ramen layout on a flat 1280×720 canvas: Main Server bar on top, Databases in the middle, terminal at bottom left, hand fan, Run and Discard. Style tokens live in `ui-demo-flat-direction.md`. Pixel canvases and pixel chrome are parked.

Tooltips stay on cards, Databases, and Daemons. Before commit, card tips keep protocol identity and do not print Point, Mult, or Cred digits. The first Job opens with short Runs and Trace lines. A lost Job says whether Trace reached 100 or the Server ran out of Runs, how many Servers were breached, and that the Payout was lost.

Script Library records Scripts, plays, and preferences in `user://script_library_v1.cfg`. New Jobs keep that knowledge. The engine and replays never read it.

## 11. Planned

Stop after each phase and wait for approval. Do not start later work from this document alone.

Remaining work follows the [Demo v0.2 build phases](https://claude.ai/artifact/PctPjh8V5HmnK9nfbovJgw). Phase 0 (demo simulation, Jack Out policies and saved baseline reports in `baselines/phase0/`) measures the game without changing its rules. Milestone 3 below is Phase 1.

### Milestone 3 — Databases and ICE roles

PR #34 was closed without merging. Rebuild this on `main` in fresh code, using that PR only as a design reference.

| Category | Rule |
|---|---|
| Visible | Open from the start |
| Encrypted | Visible and locked until a partly shown condition |
| Hidden | Concealed until an unusual action. Current hidden discovery becomes Hidden. |

One Database still starts accessible. Later layers keep one Visible Database. A viable build must not need every Hidden Database.

Initial Database rewards: special cards, Daemons, Creds, and Trace recovery. Visible Databases should offer a build piece before the Market. The Market must not be the first real chance to form a build. Other reward types wait until this loop is validated.

Classify existing ICE by role. Keep the current names. Put the role label beside the name. Use existing portraits or symbols. Do not produce new art. Exact subroutines can stay unknown until encounter, then remembered.

| Role | Planned job | Names |
|---|---|---|
| Firewall | Cuts damage until destroyed | Tripwire, Barrier |
| Hunter | Raises Trace | Sentry |
| Scrambler | Disrupts combinations or protocols | Scrambler, Wraith |
| Leech | Consumes resources | Tarpit, Leech |
| Black ICE | Severe, and clearly named | Kill Switch, Black Ice |

Sentry may carry the Hunter label before Hunter Trace raise lands. Classify effects first. Do not rewrite them in this milestone.

Milestone 2 scoring stays: hide Points, Mult, and Power before commit.

### Later planned work

| Work | Player experience |
|---|---|
| Trace agency | Trace punishes exposure. Base rise, ICE exposure, Interrupts, and Security Backdoor recovery are readable. No aggressive-Script Trace penalty until that curve is validated. No new action modes. |
| Security forecast and counterplay | Forecast Security before it fires, show the consequence, and allow counterplay: breach before activation, a Security Backdoor, or spending discards first. Full popup on first or dangerous responses. |
| Extraction stakes | Go Deeper or Jack Out shows unsecured Payout, Trace, and the deeper reward. The vault reward should be large enough that going deeper is tempting. Early extraction stays valid. |
| Power jumps | Player power can outrun resistance. Occasional one-Run clears and overwhelming ICE breaks are wanted. Do not raise enemy needs just because the player found a strong synergy. |
| Strategy Daemons | After the loop is readable, prefer strategy Daemons and protocol builds over flat damage. Ghost can support stealth later. |

Balance and pacing come after those beats.

### Out of this demo

Extra corporations, meta-progression, horizontal unlocks, spendable permanent currency, new art, Plot Route, and a Market after every clear.

## 12. Technical notes

Resolution is deterministic and independent of animation timing. Keep seeded Jobs, simulations, and existing tests. The shared scoring resolver stays authoritative.

A Job is fixed by seed, deck, and action log. Named RNG streams cover level generation, shuffles, offers, Salvage, and effects.

Demo mode uses Standard Issue, Trace, protocols, and Go Deeper. Historical jobs without those flags keep the older rules so golden replays stay valid.

## 13. Glossary

| Term | Meaning |
|---|---|
| Job | One Aurum Trust attempt |
| Server | One layer with a target score |
| Run | One committed Script against a target |
| Script | The pattern formed by 1 to 5 cards |
| Power | The scored result before Scrape |
| Database | A side target with Defense and a reward |
| ICE | A guard that fires effects on a Run into its target |
| Interrupt | Stops one ICE effect this Run |
| Scrape | Spend Power to destroy ICE |
| Trace | Exposure from 0 to 100. 100 ends the Job. |
| Security | The Run 3 penalty on later Servers |
| Daemon | An installed program that uses RAM |
| Hardware | A Market rig piece |
| Market | The one shop, after Transaction Network |
| Payout | Session score from clears |
| Jack Out | Secure the Payout and end the Job |
| Go Deeper | Continue, with the Payout still at risk |
