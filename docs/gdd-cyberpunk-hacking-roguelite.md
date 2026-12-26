# NETRUN — Game Design Document

This document is the source of truth for the playable demo. It keeps two kinds of design:

- **Current.** What the demo does after Demo v0.2 milestones 1 to 3 (milestone 3 is build phase 1).
- **Planned.** Approved Demo v0.2 work that is not on `main` yet.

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
| Layers | Public Gateway 450, Transaction Network 1,100, Secure Archives 2,300, Central Vault 3,800 |
| Deck | Standard Issue, 18 ordinary protocol cards |
| Hand | 8 cards. Play 1 to 5. |
| Runs | 6 per Server |
| Discards | 3, except Transaction Network has 2. Packet Buffer adds 1. |
| After a clear | Go Deeper or Jack Out |
| Market | One Market, after Transaction Network |
| Databases | One Visible, one Encrypted, the rest Hidden. |
| Build choices | A Daemon at Jack In, an offer after Servers 1 to 3, Database rewards, one Market. Up to 3 build upgrades per Job |
| Scoring | Hide Points, Mult, and Power before commit. Show them in the cascade and slam. |
| UI | Flat 1280×720 demo HUD. Space Grotesk and JetBrains Mono. |

### Job loop

```text
Jack In → pick 1 of 3 Daemons or skip
  → Public Gateway
  → pick 1 of 2 cards or a Script upgrade, or skip
  → Go Deeper or Jack Out
  → Transaction Network
  → pick 1 of 3 Daemons or skip
  → Go Deeper or Jack Out
  → Market
  → Secure Archives
  → pick 1 of 2 cards or a Script upgrade, or skip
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

Every card has a rank and a protocol. Only scoring cards add rank points and trigger effects. Kickers do not. Ranks 2 to 10 score their number. J, Q, and K score 10. A scores 11. The starter has no special effects. F5 uses the demo content pool.

| Protocol | Suit mark | Trigger | Benefit |
|---|---|---|---|
| Force | spades | 2 / 3 / 4 / 5 unlocked scoring cards | +15 / +30 / +50 / +80 Points |
| Ghost | hearts | 2 / 3 / 4 / 5 unlocked scoring cards | 1 / 1 / 2 / 3 Interrupts and 1 / 3 / 4 / 6 less Trace for the Run |
| Logic | diamonds | 2 / 3 / 4 / 5 unlocked scoring cards | +2 / +4 / +6 / +9 Mult |
| Cache | clubs | 2 / 3 / 4 / 5 unlocked scoring cards | +1 / +2 / +3 / +4 Creds, and 1 / 2 / 3 / 4 Points for each Cred held, counting up to 15 Creds |

While cards are selected, one line under them names the strongest protocol, what it adds and what one more card would add. Hand cards that would make a protocol stronger get a colored outline. When 2 or more selected cards share a protocol but do not score together, the line says that only scoring cards count. Jobs before route version 11 keep the flat bonuses.

Standard Issue:

| Protocol | Ranks |
|---|---|
| Force | 5, 7, 10, J |
| Ghost | 3, 5, 8, 10 |
| Logic | 3, 4, 6, 8, 10 |
| Cache | 2, 5, 7, 9, J |

Ranks in the deck: 2×1, 3×2, 4×1, 5×3, 6×1, 7×2, 8×2, 9×1, 10×3, J×2.

Special cards can enter later from Databases and the Market. A special card keeps its rank and protocol and adds one effect. The live Job draws only from the demo content pool (`DemoPool`), which replaces Rep locks.

The demo offers all ten:

| Card | Rank | Effect |
|---|---|---|
| Bonus Packet | 9 | +8 Points |
| Recycler | Q | When discarded, draw 1 extra card |
| Lockpick | 7 | Scrape Cost −10 this Run, once |
| Payload | 8 | +2 Creds on a Database breach |
| Breaker | 10 | Interrupts one ICE effect when it scores |
| Surge Chip | 3 | +1 Mult |
| Shielded Chip | 8 | ICE cannot modify this card |
| Wide Net | 3 | A Database breach offers 1 extra reward |
| Chameleon | 3 | Wild for Scripts and Daemon bonuses while its effect works |
| Glass Cannon | 2 | ×2 Mult; 25% chance to destroy after the Run |

Chameleon completes Stream, Bandwidth, Singularity, Nexus and Supernova as any protocol, and counts for Force Amplifier. For protocol bonuses and Interrupts it is only Logic. If ICE suppresses it, the Script becomes whatever the printed protocols make, and a lost Stream also loses its Interrupt. The Run history says so.

Wide Net adds a special card to the offer of any Database category: a fourth card on a Visible one, or a card beside the Daemon, Creds or Trace of the others.

Jobs before route version 9 keep the older rules: six cards in the pool, a Chameleon that stays wild when suppressed, and Wide Net on Visible Databases only.

Breaker is the only card that grants an Interrupt. It needs no Pair. Historical jobs keep the older rules: without protocols, Breaker needs matching ranks, and before route version 6 any selected Breaker or Shielded Chip granted an Interrupt.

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

Chain, Stream, four scoring protocols, and each scoring Breaker grant an Interrupt. Ghost grants 1 to 3 (table above). Spare cards do not count. Interrupts stack and stop ICE effects in order on this target for this Run. Spare Interrupts expire. Security cannot be interrupted.

ICE can suppress an Interrupt. If an effect that locks a protocol or disables card effects gets through, the cards it hits grant no Interrupt on that Run. Script Interrupts and Shielded Chip are immune. Run History says when an Interrupt was suppressed.

Jack In offers 3 Daemons, one for each build: matching ranks, sequences and one protocol. From then on the game knows which build the player leans towards, from installed Daemons, upgrades and Scripts run. Every clear offer and Database card offer holds at least one card that fits, every Daemon offer and the Market hold at least one Daemon that fits while any are left, and they carry the tag FITS YOUR BUILD. Clearing Public Gateway or Secure Archives offers 2 cards (each with a 50% chance to be special) or a build upgrade. Clearing Transaction Network offers 3 Daemons, or the cards and the upgrade when RAM is full. The player takes one or skips. Every offer is a Download: it adds to what you have. The deck view (board, reward screen, Market) lists every card by protocol and never shows draw order.

A build upgrade adds 50% of the base Points and base Mult, rounded up, to every Script of one build for the rest of the Job. Matching covers Echo, Double Echo, Fork, Trinity and Swarm. Sequence covers Chain, Pipeline and Singularity. One protocol covers Stream and Bandwidth. It is always for the build of the Script the player has run most (on a tie, the stronger one). Upgrades stack, with 3 per Job. Because it is a share of the base, a rare Script stays ahead of an easy one. The offer shows the exact change. After that the board, the count-up, the Script Library and Run History show the level, such as `Echo Lv 2`.

## 4. Scoring presentation

The resolver still computes Points, Mult, and Power. Hiding them is a presentation rule.

| Moment | Show | Hide |
|---|---|---|
| Before commit | Script name, known threats, Trace cost and its sources, qualitative strength, what the selected protocol adds | Points, Mult, Power |
| After commit | Points and Mult charge up in the terminal, one source at a time | The product |
| Slam | Points and Mult crash into the final Power, which then fires at the target. From 500, 1,000 and 2,000 Power the number counts up for longer and sounds louder. A new best hand of 500 or more is stamped | A second full formula |
| After the hit | Run History as the optional breakdown | Nothing required |

The terminal shows strength as a Signal meter: a word and up to five lit blocks under the Script name. It compares the selected hand with what the selected target still needs, and it never shows a number.

| Signal | Meaning |
|---|---|
| Weak | Below 25% of what the target still needs |
| Steady | From 25% |
| Close | From 60% |
| Strong | From 100%: this Run should break it |
| Overload | From 150% |

The meter counts everything the player can already see: cards, Script, Daemons, upgrades, and ICE that has been read. Unread ICE never moves it. The meter says `+ ICE UNREAD` instead, so the mystery is the ICE and the answer is to scout. Rules are never hidden: every Script, card, and Daemon explains itself. There is no exact Power preview.

The sequence follows the real scoring order:

1. **Commit.** The cards slam, the other controls dim, the music dips, and the Signal word flickers out.
2. **Load.** The terminal shows the Script's base Points and Mult, in two colours.
3. **Cards, protocols, and Daemons.** Each one jumps in turn and its number flies into the total. Each tick sounds a little higher.
4. **ICE.** What ICE took drops the number in red. The ICE pop-up before the Run is separate and does not change.
5. **Last multiplier.** A short silence, then the heaviest hit.
6. **Fire.** Points and Mult crash into Power, which shoots into the target and fills the Breach bar. A broken Server is stamped, and 150% or more is an Overload.
7. **Trace.** Trace moves last, so the tension comes back after the hit.

Only one thing moves at a time. A plain hand takes about 2 seconds and a huge one stays under 5. Hard shakes and the loudest sounds are only for big hands. The first tap, click, or Space plays the rest three times faster, and a second one ends it. Reduced motion skips the sequence. Generated Power, Scrape spend, and damage that reaches the target stay distinct.

Power is floor(Points × Mult) after ICE, Daemons, and card effects. ICE penalties cannot push Power below 25% of the unguarded result, except Kill Switch, which can end the Run.

### Timing games

A short timing game plays after Run is pressed and before the scoring sequence. If the target has ICE, the ICE pop-up comes first and is unchanged. The player taps once, with a click, Space or Enter, while the marker is on a zone.

| Hand | Game | How it looks |
| --- | --- | --- |
| Matching ranks | Lock | A needle turns around a ring |
| Sequence | Catch | Packets climb three lanes to a line |
| One protocol | Tune | A diamond closes over bands |
| Ping | Swing | A pendulum swings over an arc |

- Green adds 5% Power. Gold adds 15%. A miss adds 1 Trace, and never ends the Job on its own. No tap changes nothing.
- There is always one gold zone. Hands with more scoring cards have more green zones, up to three.
- A running protocol changes the game. Force raises gold to 25%, Logic slows the marker, Cache pays 1 Cred on gold, and Ghost makes a miss free.
- The bonus is the last step of the scoring sequence, as "Clean hit" or "Gold hit".
- Timing games can be turned off in the menu. Reduced motion turns them off too.

This is a rough version for the playtest. It stays only if players find it fun and still think about their hand first.

## 5. Servers

| Layer | Target | Rule | Main ICE | Security on Run 3 |
|---|---|---|---|---|
| Public Gateway | 450 | None | None | None |
| Transaction Network | 1,100 | 2 discards | 1 tier I | Lose 1 discard |
| Secure Archives | 2,300 | Tier II Main ICE | 1 tier II | Draw 1 fewer card |
| Central Vault | 3,800 | Repeat a Script: −1 base Mult, min 1 | 1 tier II, then Black Ice | Lose up to 3 Creds |

A clear pays the layer reward plus 2 Creds per unused Run above the old four-Run budget. Rewards: 4, 5, 10, then 14. Starting Creds: 4.

Live targets climb faster than a starting deck can follow, so the build has to grow: a novice's best hand should be about three times larger on Central Vault than on Public Gateway. Scrape Costs and Database Defense scale with the target.

## 6. Databases

A Database has Defense. If remaining Power meets Defense, the breach succeeds, overflow goes to Main, and the Database is consumed. ICE still on a breached Database vanish. If Power falls short, the Run is spent and the Database stays.

| Category | On the board | Reward |
|---|---|---|
| Visible | Open from the start | 3 special cards, pick 1 (4 at tier III) |
| Encrypted | Shown locked, with part of its condition | A Daemon, or 4 + tier Creds if RAM is full |
| Hidden | Not drawn until its condition is met | 4 + tier Creds, or 10 Trace recovery |

| Tier | Defense | Special rarity C/U/R on Visible offers |
|---|---|---|
| I | 20% of target | 70 / 25 / 5 |
| II | 35% | 55 / 34 / 11 |
| III | 55% | 42 / 38 / 20 |

Defense for targets 450 / 1,100 / 2,300 / 3,800: 90/160/250, 220/385/605, 460/805/1,265, 760/1,330/2,090. The Database marked SECURITY has 50% more (section 8).

Each Server has 3 Databases on the first two layers and 4 on the last two: one Visible, one Encrypted and the rest Hidden.

Conditions: execute an Echo, deal 100+ damage in one Run, execute a Stream, interrupt an ICE subroutine, execute a Full House, or reach Trace 40. Interrupt is offered only when that layer has ICE. Meeting a condition opens the Database, lights its cable and shows a notice.

## 7. ICE

ICE guard a target. On the live demo, Scrape is paid before the Run. Paid ICE are removed before resolution, so they do not fire on this Run. Scrape still spends Power. Historical jobs without protocols pay after the Run: those ICE have already fired, and payment only stops later Runs.

The board and Inspect ICE keep subroutines unread until a Run. The Scrape encounter shows the effects before commit. Inspect ICE after that Run still reports the ICE name, Scrape cost, and whether it may drop a card.

| ICE | Role | Effects | Scrape on 450 / 1,100 / 2,300 / 3,800 | May guard Main |
|---|---|---|---|---|
| Tripwire | Firewall | Last scoring card loses 5 points | 35 / 90 / 185 / 305 | Yes |
| Sentry | Hunter | Mult −1, min 1; adds 2 extra Trace | 35 / 90 / 185 / 305 | Yes |
| Tarpit | Leech | Lose 1 discard | 45 / 110 / 230 / 380 | Yes |
| Barrier | Firewall | Last scoring card loses 8 points; shown protocol scores 0 and loses its effect | 40 / 100 / 205 / 340 | Yes |
| Scrambler | Scrambler | Highest scoring card scores 0; draw 1 fewer | 40 / 100 / 205 / 340 | Yes |
| Leech | Leech | Lose 3 Creds; Power −10% | 35 / 90 / 185 / 305 | Yes |
| Wraith | Scrambler | Disable card effects this Run; halve base Points | 100 / 240 / 505 / 835 | No |
| Kill Switch | Black ICE Firewall | End the Run if Power is below 30% of the target | 100 / 240 / 505 / 835 | No |
| Black Ice | Black ICE Scrambler | Remove the last scoring card until the next Server; Power −10% | 65 / 155 / 320 / 530 | Boss only |

Kill Switch thresholds: 135 / 330 / 690 / 1,140. Crowbar cuts Scrape cost by 40% and rounds the result down to 5. A destroyed ICE may drop a one-use Salvage card. Salvage sits in 3 slots, can be a Queen or Ace, and stays hidden until the ICE is destroyed.

The role label sits beside the name. Black ICE is a severity tag on a role. Subroutines stay unknown until the ICE fires, then Inspect ICE lists them.

Keep these names. Do not rename Wraith, Barrier, Tarpit, or the rest to role labels.

## 8. Trace and Security

Trace carries across Servers. At 100 the Job ends, even if that Run cleared Main. A lethal Run or discard asks for confirmation.

| Source | Trace |
|---|---|
| Base per Run | 4, 5, 6, then 8 |
| Each ICE effect that fires | +1 |
| Sentry's Trace effect, when it fires | +2 more |
| Security | +3 |
| Discard | +1 |
| Signal Filter | −1 per Run |

Before commit, the board lists what the Run would add: the Server, each read ICE, and Security, such as `Server +6 · Sentry +4 · Security +3`. An interrupted ICE is named as interrupted and adds nothing. Unread ICE shows only as `ICE unread`: the cost, the meter and the warnings leave it out. If unread ICE could reach the limit, the warning is the same whatever the ICE is. The Scrape encounter reveals the effects, marks the interrupted ones, and shows the Trace of the Run with and without that ICE. Run History keeps the same list.

The live board keeps the current Trace number hidden during normal play. The meter with its projected rise, warning colour from a projected 75, and lethal confirmation remain. The Market can cool up to 15 Trace once per visit for 4 Creds.

Security fires on Run 3 from Transaction Network onward, on any target. Interrupts and Scrape cannot stop it. The board names the upcoming penalty.

There is one counterplay. From Transaction Network onward, Security runs from the Database that is open at the start, and the board marks it SECURITY. Breaching it with Run 1 or Run 2 cancels Security on that Server: no penalty and no extra Trace. The mark costs something: that Database has 50% more Defense, and the Run is aimed away from Main. It still pays its normal reward. A breach on Run 3 or later pays the reward but cancels nothing, and breaching another Database never cancels Security.

The first marked Server explains this in full. After that the arrival report uses one line, the board shows how many Runs are left to act, and a short notice confirms the cancel.

## 9. Market, Daemons, and Hardware

The Market opens once, after Transaction Network, if the player Goes Deeper. It is not offered after every clear.

| Offer | Current stock |
|---|---|
| Daemons | 2, from the demo pool |
| Cards | 2. 50% special. Special rarity 45 / 35 / 20 |
| Build upgrade | 1 for the build of the most played Script, 5 Creds |
| Hardware | Signal Filter and Packet Buffer |
| Refresh | Replaces Daemons and cards. 3 Creds, then +1 each Refresh this visit |
| Cooling | Once, 4 Creds, up to 15 Trace |

Purge removes one card the player picks from the whole deck, then confirms. It costs 4 Creds, 2 more after each use in the Job, and never takes the deck below 12 cards.

Card prices: regular 2, Common special 4, Uncommon special 6, Rare special 9. The Market has 2 Hardware slots. RAM Board is catalogue content. This demo Market does not stock it.

| Hardware | Price | Current Market |
|---|---|---|
| Signal Filter | 6 | Yes. Every Run adds 1 less Trace |
| Packet Buffer | 6 | Yes. One extra discard on each future Server |
| RAM Board | 8 | No. One extra Daemon slot |

The player starts with 3 RAM. Each Daemon uses 1 RAM. Daemons cannot be installed twice. Selling pays half, rounded down.

Demo pool:

| Daemon | Price | Effect |
|---|---|---|
| Overclock | 7 | +1 Mult for each earlier Run of the same Script this Job, up to +4 |
| Turbo Cache | 6 | Each scoring Cache gives +8 Points |
| Twin Process | 6 | +3 Mult if the Script contains matching ranks |
| Packet Train | 6 | +3 Mult if the Script is a sequence: Chain, Pipeline or Singularity |
| Force Amplifier | 6 | Each scoring Force gives +1 Mult |
| Signal Splitter | 8 | Protocols that are running count 1 extra card, up to x5 |
| Crowbar | 9 | Scrape Costs −40%, round down to 5 |
| Backdoor | 9 | Database Defense −40% |
| Overdrive | 11 | ×1.5 Mult if the Script is upgraded |
| Ghost Protocol | 10 | Interrupt the first 3 ICE effects each Run |

Catalogue content, outside the demo:

| Daemon | Price | Effect |
|---|---|---|
| Spillway | 9 | Database overflow ×2.6 |
| Laundromat | 9 | +5 Creds at the end of every Server |

Payout is the sum of clear rewards plus the Creds still held. A clear reward is also paid in Creds, so it counts twice until those Creds are spent. Spending at the Market buys power with Payout. Jack Out or a Central Vault win secures it. A loss forfeits it.

After each clear the hub sets the two choices side by side. Jack Out shows the Payout it secures and what it is made of. Go Deeper shows the next Server, the least its clear reward is worth, that Creds spent or lost to ICE and Security come off, Trace now and per Run, the Security penalty, and the Payout lost on a failure. The Market line says that entering commits the player.

The best secured Payout is saved across sessions. It is a record and unlocks nothing. The hub also takes an optional seed, shown in every recap, to replay the same Job.

## 10. UI

The playable HUD is the Japan Ramen layout on a flat 1280×720 canvas: Main Server bar on top, Databases in the middle, terminal at bottom left, hand fan, Run and Discard. Style tokens live in `ui-demo-flat-direction.md`. Pixel canvases and pixel chrome are parked.

Tooltips stay on cards, Databases, and Daemons. Before commit, card tips say what a protocol is for, and the line under the selected cards holds the numbers. The first Job opens with short Runs and Trace lines. A lost Job says whether Trace reached 100 or the Server ran out of Runs, how many Servers were breached, and that the Payout was lost.

Script Library records Scripts, plays, and preferences in `user://script_library_v1.cfg`. New Jobs keep that knowledge. The engine and replays never read it.

## 11. Planned

Stop after each phase and wait for approval. Do not start later work from this document alone.

Remaining work follows the [Demo v0.2 build phases](https://claude.ai/artifact/PctPjh8V5HmnK9nfbovJgw). Phase 0 (demo simulation, Jack Out policies and saved baseline reports in `baselines/phase0/`) measures the game without changing its rules. Phase 1 (Database categories, ICE roles and reward delivery), Phase 2 (readable Trace and scoring-only Interrupts), Phase 3 (Security counterplay), and Phase 4 (Extraction stakes) are in the sections above. Of Phase 5a, the special card check and Purge in the Market are done. Patch and Overwrite are left out of the playtest demo. Step P1 (Script upgrades, Daemon picks and climbing targets) is in the sections above, with its reports in `baselines/p1/`.

### Later planned work

| Work | Player experience |
|---|---|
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
| Payout | Job score: clear rewards plus unspent Creds |
| Jack Out | Secure the Payout and end the Job |
| Go Deeper | Continue, with the Payout still at risk |
