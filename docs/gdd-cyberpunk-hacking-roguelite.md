---
cursor:
  subagentId: "bc-7414c066-81af-5070-be75-20d2068159c6"
---

# NETRUN (working title) — Game Design Document

**Playable edition · Kestrel's first contract**

Section 18.1 defines the live demo and takes precedence over earlier rules. The Script and security systems are enabled by the job configuration flag `protocols`. Keep that flag with a seed and action log when reproducing a job. The original tables, old replays and simulator results describe the baseline with the flag off.

**Original design baseline** a roguelite deckbuilder where a netrunner plays Balatro-style poker hands against corporate servers. Target engine: **Godot 4.7.2 (GDScript)**, kept compatible with Godot 4.8 (section 17.1).
All numbers are **defaults and tunable** (they live in data, not code) unless marked **fixed**. The numbers were run through the NETRUN headless simulator (Godot, section 17.6; three bots, 5,000 jobs per bot and deck) in two tuning passes: the values in this document are the **post-sim values of tuning pass 2**, and the sim results, remaining misses and recommended paths are in section 19. Standard Issue, Monochrome and Courier are all simulated; the level-target table (6.1) is the Standard Issue table and each deck scales it with its own level-target percentage. They are still data and still need human playtesting; the one remaining *(legacy)* figure is the opening-hand profile in 4.7, which comes from an earlier prototype and was not re-measured.

> **Public demo build** — Section 18 defines the playable cut, extraction rules, ICE reveals and playtest plan. The full design remains below for reference.

## Table of Contents

1. Pitch and pillars
2. Inspirations and scope
3. Core loop
4. Cards
5. Combinations and scoring
6. Main Server
7. Databases
8. ICE
9. Daemons
10. Levels
11. Shop and economy
12. Meta progression and saves
13. Win and lose conditions
14. UI and UX
15. Art and audio direction
16. Platforms
17. Technical notes (Godot 4.7, 4.8-compatible)
18. MVP vertical slice
19. Balance targets and sim results
20. Open questions
21. Glossary

---

## 1. Pitch and pillars

**Pitch.** You are a hacker (netrunner). The Runner handle is **KESTREL**. Every level is a corporate **Main Server** with a **target score**, like a Balatro blind. You have a deck of playing cards, a hand of 8, and a limited number of **runs** (plays). Each run you pick a target, pick up to 5 cards, and the **poker combination** you form scores: card points are summed, effects are added, and the combination's multiplier is applied. Reach the target score before you run out of runs and the level is cleared.

Around the Main Server sit **Databases** that hold new cards, and **ICE** that guard Databases and sometimes the Main Server. ICE fire **subroutines** (damage to your hand, "End the Run") the moment you commit a run into what they guard; there is no dodging them. After the subroutines have resolved and your hand score is known, you may pay an ICE's **Scrape Cost** out of that score to destroy it, so it stops firing in later runs. Between levels you visit a **shop** and spend your reward on cards and **Daemons** (persistent programs, the equivalent of Balatro's Jokers). A job is a fixed sequence of levels with escalating targets and a final boss server. Lose, and you keep only meta progress.

**One-sentence hook** — Every hand is a hack. Steal a card, burn the ICE or hit the server, then decide how much of your haul to risk.

**Inspirations:** Balatro (blind targets, hand scoring, Jokers, shop, roguelite rhythm), Cyberpunk 2077 (netrunning fiction, aesthetics), Android: Netrunner (ICE, subroutines, servers, run vocabulary).

**Pillars (binding):**

| # | Pillar | Test |
|---|---|---|
| P1 | **Poker hands are the only weapon.** | Every outcome in a level comes from the score of a poker hand. No second minigame, no HP bar, no energy. |
| P2 | **Every run is a three-way choice.** | Each run the player weighs: feed the Main Server, crack a Database (new cards, costs points and a run), or pay Scrape to burn an ICE for the runs that follow. A run that does only one of them must feel like a real trade-off. |
| P3 | **The deck and the Daemons are the build.** | Cards come from Databases and the shop; Daemons come from the shop. A good job is a coherent synergy found by acquiring and thinning, as in Balatro. |
| P4 | **The enemy is readable.** | Online targets, defenses, ICE subroutines and costs are visible before committing. Databases still offline from Probe stay unmapped until a reveal (section 7). The preview shows the exact final score, including subroutine effects. Randomness exists in level generation and drops, never in resolving a committed run (only a few effect-card destruction rolls, shown on the card). |
| P5 | **Pressure comes from scarcity, not meters.** | Limited runs, limited discards, ICE subroutines. There is no detection fail meter or other fail meter. |
| P6 | **Small, finishable, replayable.** | Short levels (3 to 5 minutes), short jobs, deterministic seeds, meta unlocks that widen the pool rather than power the player up. |
| P7 | **Cyberpunk terminal fantasy.** | Retro computers, hacker vocabulary, hostile-system tone. **Demo UI** is the Japan Ramen layout in the flat clean demo at 1280×720, with Space Grotesk and JetBrains Mono (`ui-demo-flat-direction.md`); pixel art / CRT chrome is **parked**. Every mechanic has an in-fiction name. |

---

## 2. Inspirations and scope

This document is the single source of truth for the game. Inspirations: Balatro (scoring, Jokers, shop, roguelite rhythm), Cyberpunk 2077 (netrunning fiction and look) and Android: Netrunner (ICE, subroutines, runs). The first deliverable is the MVP vertical slice (section 18); anything marked post-MVP is design intent only.

---

## 3. Core loop

### 3.1 Job loop (a full attempt)

```text
Pick a starter deck (meta-unlocked) and optionally a seed
  -> Level 1 -> Shop -> Level 2 -> Shop -> Level 3 -> Shop -> ... -> Boss level (final)
  -> Win: job complete, meta currency (Rep) paid, new unlocks possible
  -> Lose (runs exhausted before the target): job over, deck/Daemons/Creds lost, Rep paid for levels cleared
```

### 3.2 Level loop

```text
Generate level from seed: Main Server (target, rule), Databases, ICE
  -> Probe: start_discovered Databases begin online; the rest stay offline
  -> deal hand of 8 from the shuffled deck
  -> repeat: perform a run (the 8-step turn below) or discard (optional, limited)
       until Main Server score >= target  (level cleared, leftover runs pay Creds)
       or runs left == 0 with target not met  (job lost)
```

A **discard** is a free action (it does not use a run): select up to 5 cards from hand, discard them, draw replacements. Limited per level (default 3).

### 3.3 The 8-step turn (a "run")

| # | Step | What happens |
|---|---|---|
| 1 | **Select target** | Pick the Main Server or one online Database. An offline Database cannot be selected. The choice persists across turns until changed. The preview shows the target's ICE and defense. |
| 2 | **Select cards** | Pick 1 to 5 cards from the hand and from the Salvage slots (cards recovered from destroyed ICE). Order matters ("last card" effects): cards play left to right as laid out in the hand; Salvage cards go to the right of the hand cards. |
| 3 | **Commit** | The combination is detected (e.g. Full House). The preview shows its Points and Mult, the **Hand Score after the target's ICE have fired**, and a read-only **pay forecast** (Net Score and Database result for each Scrape option, section 8.4). Pressing RUN locks the cards and the target; nothing is decided about Scrape yet. |
| 4 | **ICE fire** | Every ICE on the target fires **on commit**, front to back, all subroutines top to bottom. This cannot be avoided by paying: payment comes later. Immediate subroutines (SIPHON, DRAIN, LOCKOUT) apply now; scoring subroutines modify step 6. A subroutine that needs the hand's score (SEVER) is evaluated at the end of step 6. |
| 5 | **Resolve Database** | If the target is a Database, its defense is read for this run (after Daemon modifiers such as Backdoor). Nothing else happens yet. |
| 6 | **Resolve the hand** | Compute the Hand Score with the order of operations in 5.3, including Daemon modifiers and the scoring subroutines from step 4. Then SEVER is checked against this Hand Score: if it ends the run, the hand is **cancelled** (no score, **no pay prompt**), the played cards are discarded, the run is spent and the turn jumps to step 8. |
| 7 | **Pay Scrape and score** | The Hand Score is now known and every subroutine has resolved. **If the target still has ICE and the Hand Score covers at least one of their Scrape Costs, a prompt appears**: the player may pay any subset of the ICE (all or nothing each, total at most the Hand Score) or pay nothing. Each paid ICE is destroyed (it will not fire in later runs, and it may drop Salvage); its cost is subtracted from the Hand Score. The remainder is the **Net Score**. Main Server target: add Net Score to the level score. Database target: if Net Score >= defense, the Database is breached (data reward), the Database is consumed together with the ICE still guarding it, and the **overflow** (Net Score minus defense) is added to the Main Server score; otherwise the points are lost and the Database stays. If the level score now equals or exceeds the target, the level is cleared immediately. |
| 8 | **Draw** | Played cards go to the discard pile. Runs left decreases by 1. If the level is cleared, skip the draw. Otherwise draw back up to hand size (8). If runs left is 0 and the target is not met, the job is lost after that draw. |

Preview and resolution use **one code path**: the preview is the exact result of steps 4 to 7 for every possible Scrape choice (fixed property, tested; see 17.6). The only hidden information in a run is what a destroyed ICE drops as Salvage.

---

## 4. Cards

### 4.1 Deck, hand, piles

| Item | Default | Notes |
|---|---|---|
| Starting deck size | **18** (range 15 to 20 across starter decks) | Standard Issue is 18. |
| Hand size | **8** | Modified by level rules and subroutines. |
| Cards per run | **1 to 5** (**fixed**) | Hand cards plus Salvage cards. |
| Discard action | up to 5 cards | 3 per level by default. |
| Minimum deck size | **12** | Purge cannot go below this. |
| Draw pile | Shuffled at level start (seeded). | At level start every card returns to the draw pile. |
| Reshuffle | When the draw pile is empty, the discard pile is shuffled into a new draw pile. | Differs from Balatro on purpose: with a small deck, a run would otherwise starve the hand. Small decks cycle faster, which makes thinning and card quality matter. |

### 4.2 Card data model

Every card, without exception, has a **rank** (2 to 10, J, Q, K, A), a **suit** (Spades, Hearts, Diamonds, Clubs) and **optionally one effect**:

```text
Card = rank + suit + effect (optional)
  regular card  = ♠ 3
  special card  = ♠ 3 + "if this run breaches a Database, reveal 1 extra data card"
```

There are no standalone effect cards. A **special card** is a regular card with an effect added on top, and it behaves exactly like the regular card with the same rank and suit:

- It scores its **rank points** (ranks 2 to 10 are worth their number, J/Q/K are 10, A is 11).
- It forms combinations (Pair, Straight, Flush, ...) and counts as a scoring card or a kicker by the usual rules (section 5.1).
- Its **effect is an add-on**: it triggers only when the card is part of the combination (a scoring card, decided at commit in step 3) and is lost if effects are disabled (PURGE, SUIT LOCK). A kicker contributes neither points nor effect.
- Exception stated by the effect text: Chameleon changes how the card counts for suits (4.4); Recycler works when the card is discarded.

Suits have **no intrinsic effect**: they matter only for Flush-type combinations and for effects and Daemons that mention a suit. The card's printed rank and suit are what subroutines (SUIT LOCK, SCRAMBLE) read.

### 4.3 Regular cards, special cards, rarity

- **Regular card:** rank + suit, no effect (e.g. ♠ 3). No rarity. All 52 rank/suit combinations exist as regular cards. On the demo face, a regular A–K card shows corner rank and suit marks and a blank center.
- **Special card:** rank + suit + one effect, shown with a rarity frame and the effect icon (e.g. ♠ 10 **Breaker**). Center art is reserved for special cards.
- **Special cards are a fixed catalogue.** Each special card is a designed entry with its own **fixed rank and suit** (e.g. Wide Net is always ♠ 3), so every card can be balanced individually: a K with a great effect could otherwise be overpowered. Shops, Databases, Data Packs and Salvage draw from the catalogue; nothing about a catalogue card is randomized (the random part is only *which* entry is offered).
- **Rarity belongs to the effect** (Common, Uncommon, Rare). It drives offer weights and the effect part of the price.
- **Visual tiers.** A card is shown in one of four tiers: **Regular** (no frame, no effect icon), **Common** (2 px sage frame), **Uncommon** (2 px teal frame plus corner studs) and **Rare** (2 px crimson frame, a top notch tab and a glitch animation). A fifth tier, **Legendary** (frost frame with a violet and magenta holo dither), is reserved for post-MVP and has no gameplay meaning yet. Rarity is never shown by color alone (studs, notch and glitch repeat it). Daemons use the same frames (section 9). Details: section 15.
- Two cards with the same rank and suit but different effects (or none) are different cards. A deck mixes both kinds freely; deck size counts every card the same.

### 4.4 MVP special-card catalogue (10)

Effects trigger when the card is scored unless stated. Card Value is explained in 4.5.

| Card | Rank and suit | Rarity | Effect | Rank pts + effect value = Card Value | Unlock |
|---|---|---|---|---|---|
| Bonus Packet | ♥ 9 | Common | +8 Points. | 9 + 8 = 17 | Start |
| Recycler | ♣ Q | Common | When discarded, draw 1 extra card. | 10 + 6 = 16 | Start |
| Lockpick | ♠ 7 | Common | Reduces the total Scrape Cost paid this run by 10 (once per run, min 0). | 7 + 10 = 17 | Start |
| Payload | ♦ 8 | Common | +2 Creds if the run breaches a Database. | 8 + 8 = 16 | Start |
| Shielded Chip | ♥ 8 | Uncommon | Subroutines cannot modify this card (SHRED, SCRAMBLE, SUIT LOCK, PURGE, QUARANTINE ignore it). | 8 + 12 = 20 | 20 Rep |
| Breaker | ♠ 10 | Uncommon | If the combination contains a Pair, the first subroutine that would fire this run is broken (skipped). | 10 + 12 = 22 | Start |
| Wide Net | ♠ 3 | Uncommon | If this run breaches a Database, reveal 1 extra data card. | 3 + 18 = 21 | 20 Rep |
| Surge Chip | ♣ 3 | Uncommon | +1 Mult. | 3 + 20 = 23 | Start |
| Chameleon | ♦ 3 | Rare | Counts as every suit for Flush-type combinations and suit effects (its printed suit is still what subroutines read). | 3 + 24 = 27 | 40 Rep |
| Glass Cannon | ♣ 2 | Rare | x2 Mult; 25% chance the card is destroyed (removed from the deck) after the run. The chance is shown on the card. | 2 + 24 = 26 | 40 Rep |

Unlocking a catalogue card adds that entry to the pool that Databases, Data Packs, the shop and Salvage can offer.

Resolved interactions (binding):
- **Chameleon vs SUIT LOCK:** Chameleon counts as every suit, so a SUIT LOCK on any suit locks it (the lock always wins; Chameleon never gets around a SUIT LOCK). Its printed suit (♦) is still what SCRAMBLE and other subroutines read.
- **Glass Cannon rolls:** one 25% roll per Glass Cannon that was a scoring card, made in play order after the Hand Score is known (from the seeded `effects` stream). A Glass Cannon played from a Salvage slot never rolls (Salvage cards are never in the deck).

"Contains a Pair" means the combination is any of Pair, Two Pair, Three of a Kind, Full House, Four of a Kind, Five of a Kind, Flush House, Flush Five.

### 4.5 Balance rule for special cards (binding for new catalogue entries)

**The stronger the effect, the lower the rank.** A rank is itself value (its points count in every combination it scores in), so a special card's total value must stay in a band for its rarity:

- **Card Value = rank points + effect value.** Effect value is a designer estimate in points-equivalent: +1 Mult is about 20 (at a typical Points 60 x Mult 3, +1 Mult adds about 60 score and +1 Point adds about 3); +8 Points is 8; utility effects (draw, Creds, Scrape discount, subroutine protection) are estimated case by case and checked in the simulator.
- **Bands (tunable):** Common 15 to 18, Uncommon 19 to 24, Rare 25 to 32.
- **Rank rule:** Rare effects only on ranks 2 to 4; Uncommon on ranks 3 to 10 (the stronger the effect, the lower); Common on ranks 7 to A. No Rare effect on J, Q, K or A.
- The content validator (17.4) rejects a catalogue entry that breaks the rank rule and warns when its Card Value is outside its band.

### 4.6 Copies and offers

- **Copies are allowed.** A deck can hold several copies of the same catalogue card (three ♠ 3 Wide Net); each copy is a separate card with its own state (e.g. a destroyed Glass Cannon is only that copy).
- **Shop:** each card slot shows one catalogue card by name with its rank, suit, effect and price (regular cards by rank and suit). Offer weight is halved for each copy of that entry already in the deck (tunable), so duplicates stay possible but rarer.
- **Databases and Data Packs** offer from the same catalogue (regular cards: any of the 52; special cards: unlocked entries by rarity weight, section 7). An offer never shows the same entry twice.
- **Balance note:** effects stack additively (+Points, +Mult), so copies of Surge Chip or Bonus Packet are linear power, limited by the 5-card play and by what is drawn; same-rank copies also form Pairs and Trips, which is intended synergy. The dangerous stackers are multiplicative or protective effects: two Glass Cannons give x4 Mult but each has its own 25% loss. If simulations show a catalogue card in more than 70% of winning decks, first lower its offer weight, then raise its price, and only then cap copies per job at 2.

### 4.7 Starter decks

| Deck | Cards | Rule | Level-target % (6.1) | Unlock |
|---|---|---|---|---|
| **Standard Issue** | 18 ordinary cards, no special effects. Ranks: 2×1, 3×2, 4×1, 5×3, 6×1, 7×2, 8×2, 9×1, 10×3, J×2. Force 5 7 10 J; Ghost 3 5 8 10; Logic 3 4 6 8 10; Cache 2 5 7 9 J. | None. Innate protocol abilities stay on the cards. | **100** | Start |
| **Monochrome** | 16 regular cards: ♠ and ♦, ranks 3 to 10 | Flush-focused; every card is one of two suits. | **175** | 60 Rep |
| **Courier** | 15 cards on its own list: ♠ 7 9 J; ♥ 6 8 10; ♦ 6 9 Q; ♣ 5 8 10 K (13 regular) + ♥ 9 Bonus Packet + ♣ 3 Surge Chip. | Starts the job with +6 Creds (10 in total with the base 4). | **155** | 100 Rep |

The deck lists were left as written after the tuning pass: Monochrome with ranks 2 to 9 or with non-consecutive ranks still won 88 to 90% (competent bot), and Courier without its specials, with only 4 starting Creds, or with its 5 highest cards removed instead of the lowest still won 77 to 95%. No card list moved a deck by more than about 12 points, so the difference between decks is balanced with the level-target percentage instead (6.1).

Opening-hand profile of Standard Issue (best play = the highest printed Points x Mult among the first 8 cards, with no ICE and no Daemons; *(legacy)* estimate from the first prototype, **not re-measured** by the NETRUN sim, which instead checks combination detection and scoring exactly against the worked examples): Pair 43%, Two Pair 22%, Straight 18%, High Card 15%, Flush 1%; mean best-play score 95, median 60. Treat it as informational.

The Courier tie for fifth-lowest card (5♠ and 5♣) is broken in listing order: 5♠ is removed and 5♣ is kept.

### 4.8 Acquiring cards

Databases (section 7), the shop (section 11), Data Packs and Salvage, as regular cards or catalogue special cards (4.3 to 4.6). Copies are allowed. Special cards are never created from regular deck cards in the MVP (an "Install effect" service is post-MVP). **Purge** (shop) removes a card from the deck permanently.

---

## 5. Combinations and scoring

### 5.1 Combination table

Detected from the played cards (1 to 5). Only **scoring cards** (the ones forming the combination) add their rank points and trigger their effect; kickers do not. Special cards are evaluated purely by rank and suit, exactly like regular cards: the effect never changes whether a card forms a combination. Straights use A high or low (A-2-3-4-5), no wrap-around.

| Combination | Base Points | Base Mult | Scoring cards |
|---|---|---|---|
| High Card | 5 | 1 | highest-points card (leftmost on tie) |
| Pair | 10 | 2 | the 2 paired cards |
| Two Pair | 20 | 2 | the 4 paired cards |
| Three of a Kind | 30 | 3 | the 3 cards |
| Straight | 30 | 4 | all 5 |
| Flush | 35 | 4 | all 5 |
| Full House | 40 | 4 | all 5 |
| Four of a Kind | 60 | 7 | the 4 cards |
| Straight Flush | 100 | 8 | all 5 |
| Five of a Kind | 120 | 12 | all 5 (needs duplicate cards) |
| Flush House | 140 | 14 | all 5 (Full House of one suit; needs duplicates) |
| Flush Five | 160 | 16 | all 5 (five identical cards; needs duplicates) |

The last three are implemented in the evaluator but are rare in the MVP (they need duplicate cards). Combination upgrades (levelling a combination's Points/Mult) are post-MVP.

### 5.2 Scoring formula

```text
Hand Score = floor( Points x Mult )
Net Score  = Hand Score - (sum of Scrape Cost of the ICE paid at step 7)
```

### 5.3 Order of operations (binding)

1. **Detect** the combination and its scoring cards.
2. **Card-modifying subroutines** that fired in turn step 4 apply to cards (SHRED, SCRAMBLE, SUIT LOCK, PURGE, QUARANTINE), unless the card is Shielded.
3. **Points** = combination Base Points + sum of the points of every scoring card (after step 2). **Mult** = combination Base Mult. DEGRADE (halves Base Points, round down) applies here.
4. **Card effects**, scoring special cards left to right: each adds +Points and/or +Mult on top of the rank points already counted in step 3.
5. **Daemon additive effects**, installed Daemons left to right: each adds +Points and/or +Mult (conditions are checked against the played hand).
6. **THROTTLE** subroutines: Mult decreases (min 1).
7. **Multiplicative effects**: Daemons left to right, then card effects (x Mult).
8. **Hand Score** = floor(Points x Mult).
9. **FEEDBACK** subroutines: Hand Score reduced by 10% each (floor). A Hand Score never goes below 0.
10. **Scrape floor:** if all subroutine penalties together left the Hand Score below 25% of what it would have been with no ICE (tunable), it is raised to that 25% (SEVER excluded). This keeps every run survivable.
11. **Scrape (turn step 7):** after the Hand Score is final, the player may pay Scrape: Net Score = Hand Score minus the total cost of the paid ICE (only allowed if Hand Score >= total cost; section 8.4). Paying never changes the Hand Score of the run in progress, only what reaches the target.

Summary against the pitch: *card points are summed, card effects are added, the combination multiplier is applied, Daemon modifiers are folded in (additive before the multiplication, multiplicative after it) so a Daemon never needs a special case.*

### 5.4 Worked example (no ICE)

Played left to right: **♥ 9 Bonus Packet** (a special card: it scores 9 like any ♥ 9), **♦ 9**, **♣ 3 Surge Chip**, **♠ 3**, **♥ 4**. Daemons (3 RAM): Cache Line, Overclock, Overdrive, in install order.

| Step | Result |
|---|---|
| 1 | Two Pair. Scoring: ♥ 9, ♦ 9, ♣ 3, ♠ 3. ♥ 4 is a kicker (scores nothing). |
| 3 | Points = 20 + 9 + 9 + 3 + 3 = **44**. Mult = **2**. |
| 4 | Bonus Packet effect +8 Points -> 52 (the 9 rank points are already in the 44). Surge Chip effect +1 Mult -> 3. |
| 5 | Cache Line +20 Points -> 72. Overclock +3 Mult -> 6. |
| 7 | Overdrive x1.75 Mult -> **10.5**. |
| 8 | Hand Score = floor(72 x 10.5) = **756**. |

---

## 6. Main Server

The enemy of the level. It has a **name**, a **target score** (the blind), an optional **level rule**, and optionally **ICE** guarding it.

- **Score:** starts at 0; every Net Score run into the Main Server and every Database overflow adds to it. It never decreases.
- **Cleared:** the moment score >= target (mid-run, immediately; unused runs pay Creds).
- **Public demo names** (Aurum Trust): L1 *Public Gateway*, L2 *Transaction Network*, L3 *Secure Archives*, L4 boss *Central Vault*. Later Jobs may keep other corporation servers.

### 6.1 Target scaling (default table, Standard Issue only)

**This table holds for Standard Issue only** (level-target percentage 100). Other decks scale it, see the rule below.

| Level | Target | Type | Level rule |
|---|---|---|---|
| 1 | **300** *(sim: the competent bot clears 98.8% of the time, the novice bot 91.4%)* | Normal | None. |
| 2 | **520** | Normal | **Rationed Net:** 2 discards instead of 3. The Main Server is guarded by 1 tier I ICE (10.2). |
| 3 | **950** | Normal | **Hardened Perimeter:** the Main Server starts guarded by 1 tier II ICE. |
| 4 | **1,050** | **Boss** (final in the MVP) | **Adaptive:** after a combination has been used once in this level, its Base Mult is reduced by 1 (min 1) for the rest of the level. Guarded by 1 tier II ICE and the boss-only **Black Ice**. |
| 5 | 2,550 | Normal | (post-MVP) |
| 6 | 4,150 | Normal | (post-MVP) |
| 7 | 6,400 | Normal | (post-MVP) |
| 8 | 9,750 | Boss (final in the full game) | (post-MVP, special rule TBD) |

Growth from Public Gateway to Secure Archives is about 1.6x to 1.8x per level (1.73x, 1.83x), assuming the player gains roughly 1 Daemon and several cards per shop. Central Vault is 1,050, about 1.11x Secure Archives, after the Standard Issue deck change and the single Market. Levels 5 to 8 are the original table (3,400 / 5,500 / 8,500 / 13,000) rescaled by 0.75 (rounded to 50) and are **not simulated**. Levels 2 and 3 were reduced by only about 0.87 (see the sim reference below).

**Per-deck level-target percentage (binding rule, added in tuning pass 2).** Every starter deck defines a **level-target percentage** (`target_pct`, data on the deck): the Main Server target of every level of the job is the table value times this percentage, rounded to 5 (halves round up).

| Deck | Level-target % | Targets L1 / L2 / L3 / L4 |
|---|---|---|
| Standard Issue | **100** | 300 / 520 / 950 / 1,050 |
| Monochrome | **175** | 525 / 910 / 1,665 / 1,840 |
| Courier | **155** | 465 / 805 / 1,475 / 1,630 |

Everything defined as a percentage of the target scales with it, so every percentage rule in this document holds on every deck: Database defense (7), ICE Scrape Cost (8.3), the Kill Switch threshold (8.3) and the Scrape ceiling of the generator (10.2). Creds rewards, prices and card or Daemon numbers do **not** scale. All worked examples and number lists in this document that quote a target, a defense or a Scrape Cost (7, 8.3, 8.4, 14.1) are Standard Issue values.

Why a deck-level percentage: with the table above Monochrome (a flush on most hands: L1 Hand Score p10 252 against 96 on Standard Issue) won 88 to 91% of jobs for every card list tried, and Courier (15 cards, almost all seen every level) won 77 to 95%. Sweep on the competent bot: Monochrome 110% gave 89% job win, 125% 83%, 150% 68%, 190% 38.6%, 220% 23.2%; Courier 150% gave 58.4%, 180% 35.2%. 175% and 155% put both decks in the 40 to 60% band (46.9% and 52.5%).

**Sim reference** (NETRUN sim, Standard Issue, all unlocks, seed 100000; full results in section 19.2):
- With the full design (discards, Daemons, shop) the competent bot clears L1 98.8% of the time. The greedy baseline, which never discards, reads no ICE and ignores Databases, clears L1 only 51.1%: the 98% figure needs discards and a competent player, not just the starter deck.
- Levels 2 to 4 were first run at 600 / 1,100 / 2,000: the competent bot then won only 38.9% of jobs (clears 99 / 92 / 88 / 49%), under the 45% floor, with the boss as the bottleneck. They were lowered to 520 / 950 / 1,500, which is **not** a single factor: L2 520 and L3 950 are about 0.87 of the original 600 and 1,100, and only L4 is 0.75 of 2,000. Demo v0.2 milestone 1 then set Central Vault to 1,050 after the Standard Issue deck change: heuristic demo seeds 1–50 won 15/50 at 1,500 and 25/50 at 1,050.

---

## 7. Databases

A **Database** is a node in the level with a **name**, a **defense** value and **data** (new cards to acquire).

| Tier | Defense (% of target) | Data shown | Card quality (regular / special card, rarity of the effect C/U/R) |
|---|---|---|---|
| I | 20% | 3 cards, pick 1 | 75% / 25%, 70/25/5 |
| II | 35% | 3 cards, pick 1 | 50% / 50%, 55/34/11 |
| III | 55% | 4 cards, pick 1 | 25% / 75%, 42/38/20 |

Defense values (rounded to 5, halves round up) scale with the level target of the deck (6.1); for Standard Issue, per level target: L1 (300) 60 / 105 / 165; L2 (520) 105 / 180 / 285; L3 (950) 190 / 335 / 525; L4 (1,050) 210 / 370 / 580.

**Rules:**

- Running into a Database: if the **Net Score >= defense**, the run is a **breach**: the player chooses **1** of the data cards (or skips) and the Database is consumed. Net Score **above** the defense **overflows** to the Main Server score; the part up to the defense is consumed by the Database.
- If Net Score < defense: no data, no overflow, the points are lost, the run is spent, the Database remains (with its ICE as they are now).
- A Database can be guarded by **0 to 2 ICE** (front to back). ICE fire on commit when running into the Database, not when running into other targets. **When the Database is breached, the ICE still guarding it vanish with it and drop no Salvage**; only ICE destroyed by paying Scrape can drop Salvage.
- Daemons and card effects can modify defense (Backdoor), the number of data cards (the ♠ 3 Wide Net special card: "if this run breaches a Database, reveal 1 extra data card") and overflow (Spillway).
- Data cards are drawn from the catalogue (4.6): regular cards (any of the 52) or unlocked special cards by rarity weight (table above). Each shows its rank, suit and effect before the player picks, and an offer never shows the same entry twice.

**Probe (Database discovery, baseline).** All Databases still roll at level start (seed, ICE and defense unchanged). `start_discovered` of them begin **online**, preferring a free tier I Database. The rest start **offline**: they cannot be selected, and the slot reads as unmapped (`???` / OFFLINE). After a run that banks Main Server Net Score greater than 0, or after a Database breach, **one** offline Database is revealed, in generation order. Paying Scrape is not itself a Probe trigger. The public demo replaces Probe with conditional discovery (section 18.1).

**Worked example (Database, overflow and Scrape).** Level 2 (target 520), Database tier II (defense **180**) guarded by **Tripwire** (Scrape Cost 8% of 520 = 41.6, rounded to **40**, subroutine SHRED (5): the last scoring card loses 5 points). The player plays a Flush: 2♥ 3♥ 4♥ 6♥ 9♥ (Points 35 + 2 + 3 + 4 + 6 + 9 = 59, Mult 4).

On commit Tripwire fires whatever the player intends to do: 9♥ scores 4, Points 54. Hand Score: **216** (no Daemons) or **378** (with Overclock, +3 Mult, Mult 7). Then the pay prompt appears:

| Step 7 choice | No Daemons (Hand Score 216) | With Overclock (Hand Score 378) |
|---|---|---|
| **Pay nothing** | Net 216 >= 180: breach, **36** overflows to the Main Server. Database consumed, Tripwire removed with it. | Net 378: breach, **198** overflow. Database consumed, Tripwire removed with it. |
| **Pay 40** | Net 176 < 180: **no breach**, 176 points lost. Tripwire destroyed (it never drops Salvage); a retry of this Database is not hit by SHRED. | Net 338: breach, **158** overflow. Tripwire destroyed (no Salvage), but the Database is consumed anyway, so the 40 only bought nothing. |

Takeaway: paying never saves the current run from the subroutines. At a Database you are about to breach it is almost always wrong (the ICE disappear with it); it is worth considering only when the run will not breach and you plan to retry, or when the ICE may drop Salvage. The strong use of Scrape is on ICE that guard the Main Server (section 8.4 example).

---

## 8. ICE

**ICE** (Intrusion Countermeasures Electronics) guard Databases and sometimes the Main Server. Each ICE has a **name**, **tier**, **Scrape Cost** (percentage of the level target, rounded to 5), an ordered list of **subroutines**, and a **Salvage** rule (a card it may drop when destroyed, section 8.5).

### 8.1 Firing order and persistence

- ICE on a target are ordered **front to back**. Running into the target fires them in that order. Within an ICE, subroutines fire **top to bottom**.
- Every ICE on the target fires **on commit, every run** into that target, and persists until it is destroyed by paying Scrape (step 7) or its Database is breached. ICE do not act on runs into other targets. Paying never prevents the subroutines of the run in which it is paid; it only stops the following runs' firings.
- ICE on the Main Server and on an online Database are visible, with their subroutines and Scrape Cost, plus a yes/no **Salvage hint** (whether the ICE may drop a card; never which card). ICE on an offline Database stay hidden until Probe reveals that Database. Suit parameters (e.g. SUIT LOCK) are chosen by the level seed and shown.
- Subroutines are **deterministic** (no random targets) so the preview is exact.

### 8.2 Subroutine catalog (12)

"Last card" means the last **scoring** card in play order. "Run" is one turn. All subroutines fire at turn step 4 (section 3.3); the **Applies** column says where the effect lands: a step of the order of operations in 5.3, "Immediate", or a turn step.

| ID | Name | Effect | Applies (5.3 step) |
|---|---|---|---|
| SR-01 | SHRED (X) | The last scoring card loses X points (min 0). | Step 2 |
| SR-02 | SCRAMBLE | The highest-points scoring card scores 0 points (leftmost on tie). | Step 2 |
| SR-03 | SUIT LOCK (suit) | Scoring cards of the shown suit score 0 points and trigger no effect. A Chameleon counts as every suit, so it is always locked (4.4). | Step 2 |
| SR-04 | PURGE | Card effects are disabled for this run (special cards keep rank, suit and points and act as regular cards). | Step 2 |
| SR-05 | DEGRADE | The combination's Base Points are halved (round down). | Step 3 |
| SR-06 | THROTTLE | Mult -1 (min 1). | Step 6 |
| SR-07 | FEEDBACK | Hand Score -10%. | Step 9 |
| SR-08 | SIPHON (N) | Lose N Creds (min 0). | Immediate |
| SR-09 | DRAIN | After this run, draw 1 fewer card than usual (one time). | Immediate |
| SR-10 | LOCKOUT | -1 discard remaining this level (min 0). | Immediate |
| SR-11 | SEVER (T) | **End the Run if the Hand Score is below T** (a percentage of the level target; Kill Switch uses 30%). The hand is cancelled: no score, **no pay prompt**, the played cards are discarded and the run is spent. A Hand Score at or above T is unaffected. | Turn step 6, after the Hand Score |
| SR-12 | QUARANTINE | The last scoring card is exiled until the end of the level (not drawn again this level; it returns to the deck afterwards). | Step 2 / Immediate |

A card shielded by **Shielded Chip** ignores SR-01, 02, 03, 04 and 12. Breaker breaks the first subroutine that would fire this run and Ghost Protocol breaks the first three; because subroutines cannot be dodged by paying, they are the only way to cancel one in the run it fires, including SEVER.

**Survivability rules (binding for every subroutine):** because a subroutine cannot be avoided in the run it fires, it must be survivable and readable.
- It is deterministic and shown in the preview, so the player can pick cards that minimise it (e.g. keep ♥ out of the hand against SUIT LOCK ♥).
- It never destroys a card permanently or touches meta progress; QUARANTINE only exiles a card until the end of the level.
- Combined penalties cannot push the Hand Score below the 25% floor of 5.3 step 10.
- **Salvage and QUARANTINE:** a QUARANTINE on a Salvage card applies as written (the card is exiled for the level); a played Salvage card is consumed anyway, so in practice it changes nothing.
- The only effect that cancels a hand is SEVER, and it is conditional: it can be passed with a strong enough hand, and it is limited to Databases whose defense is above its threshold (generator rule, section 10.2).
- Parameters scale by ICE tier (SHRED 5 / 8 / 12 for tiers I / II / III in future ICE), not by level, so higher levels use higher tiers.

### 8.3 MVP ICE roster (9)

Scrape Cost values below are for the Standard Issue level targets 300 / 520 / 950 / 1,050 (other decks scale them with their level-target percentage, 6.1) (rule: percentage of target, rounded to 5; trimmed by about 20% because paying no longer protects the current run). Salvage = chance that destroying the ICE drops a Salvage card, and the pool it is drawn from: a regular card (any suit) from the rank band shown, or a catalogue special card of the rarity shown. The card is decided at level generation but **hidden until the ICE is destroyed**; the Salvage hint (last column) only tells the player whether the ICE may drop something.

| ICE | Tier | Scrape % (L1 / L2 / L3 / L4 cost) | Subroutines | Salvage pool (hidden) | Salvage hint | May guard Main Server |
|---|---|---|---|---|---|---|
| Tripwire | I | 8% (25 / 40 / 75 / 85) | SHRED (5) | none | none | yes |
| Sentry | I | 8% (25 / 40 / 75 / 85) | THROTTLE | 50%: regular card, rank 4 to 8 | may drop | yes |
| Tarpit | I | 10% (30 / 50 / 95 / 105) | LOCKOUT | 100%: regular card, rank 4 to 8 | may drop | yes |
| Barrier | II | 9% (25 / 45 / 85 / 95) | SHRED (8), SUIT LOCK | 50%: regular card, rank 7 to 10 | may drop | yes |
| Scrambler | II | 9% (25 / 45 / 85 / 95) | SCRAMBLE, DRAIN | 50%: catalogue special card (Common) | may drop | yes |
| Leech | II | 8% (25 / 40 / 75 / 85) | SIPHON (3), FEEDBACK | 100%: regular card, rank 7 to 10 | may drop | yes |
| Wraith | III | 22% (65 / 115 / 210 / 230) | PURGE, DEGRADE | 100%: catalogue special card (Uncommon or better) | may drop | no |
| Kill Switch | III | 22% (65 / 115 / 210 / 230) | SEVER (30%) | 100%: catalogue special card (Uncommon or better) | may drop | no |
| Black Ice (boss only) | III | 14% (40 / 75 / 135 / 145) | QUARANTINE, FEEDBACK | none | none | boss only |

Scrape percentages for Barrier, Scrambler, Leech and Black Ice were lowered after the sim (from 14 / 14 / 13 / 24%) because at the original values Scrape was paid in only 24% of level 3 Main Server levels and 6% of boss levels (target 50%). Barrier, Scrambler and Leech brought level 3 to 45 to 50%; Black Ice did not move the boss: boss Scrape payment stays at about 17% (Black Ice at 10% gave 17% as well), see 19.3 (resolved, Q5). Tier I ICE (Tripwire, Sentry, Tarpit) also guard the level 2 Main Server (10.2), so they are paid in practice (Sentry in 29.6% of the runs into it).

Level generation (section 10) picks ICE by tier; the Main Server may only be guarded by ICE marked "yes", so SEVER never sits on the Main Server. Kill Switch has a Hand Score threshold of 30% of the level target (Standard Issue: L1 90, L2 155, L3 285, L4 315, rounded to 5), so it only guards tier II and III Databases, whose defense (35% and 55%) is above the threshold.

### 8.4 Paying Scrape (destroying ICE)

Paying Scrape is an **investment after the fact**, not a way to dodge: the ICE has already fired this run.

- **When:** turn step 7, after every subroutine has resolved and the Hand Score is final. A prompt appears if the run was not cancelled (SEVER cancels the hand and offers **no** payment), the target still has ICE, and the Hand Score covers the cost of at least one of them. Otherwise it is skipped.
- **What:** any subset of the target's ICE, **all or nothing per ICE** (no partial payment), total cost at most the Hand Score. Paying nothing is the default.
- **Effect of paying:** the cost is subtracted from the Hand Score (the remainder is the Net Score that reaches the target), and each paid ICE is **destroyed**: it does not fire in later runs and may drop Salvage (8.5). It does not undo this run's subroutines.
- **The prompt shows:** each ICE's cost, the Net Score and the Database result (breach or not, overflow) for the current selection, the runs left, and the ICE's Salvage hint. The same numbers appear as a read-only **pay forecast** in the preview before RUN, so nothing in the prompt is a surprise.
- **Value of paying:** worth about the penalty the ICE would inflict in the remaining runs. Paying on the last run only buys Salvage. ICE that guard a Database you breach this run vanish with it (section 7), so paying them is almost never worth it.
- **Cost reducers:** Crowbar (Daemon, -40%), the ♠ 7 Lockpick special card.

**Worked example (Main Server).** Level 3 (target 950, rule "Hardened Perimeter"), the Main Server is guarded by **Barrier** (9% of 950 = 85.5, rounded to **85**; SHRED (8), SUIT LOCK ♥). Run 1 of 4: Straight 5♠ 6♥ 7♦ 8♣ 9♠ (Points 30 + 35 = 65, Mult 4, 260 unguarded). Barrier fires on commit: ♠ 9 loses 8 points, ♥ 6 scores 0: Points 65 - 8 - 6 = 51, Hand Score **204** (the ICE cost the run 56). Prompt:

| Choice | Net Score to the Main Server | Later runs |
|---|---|---|
| Pay nothing | 204 | Barrier fires again every run (about -56 each against similar hands) |
| Pay 85 | 119 | Barrier is gone (and may drop Salvage): 3 runs without the -56, about +168 |

Paying on run 1 of 4 is clearly positive (about +83 over the remaining runs) but spends 42% of this run's score, which matters when the target is tight; it is still about +27 on run 2 of 4, and a loss on run 3 or 4 (one run left saves about 56 for a cost of 85). A player who keeps ♥ out of the Straight (a different hand) reduces the penalty and so the value of paying. The design target is that paying early is a good but not free choice; the costs are tunable and were lowered after the sim to reach the payment-rate target (19.1).

### 8.5 Salvage (cards dropped by destroyed ICE)

Salvage is a card left behind by a destroyed ICE (for poker readers it plays like a community card), but it is a **one-use card, not a shared board**.

- When an ICE is destroyed (paid Scrape, step 7) it may drop one **Salvage card**. Whether it drops and which card were decided at level generation from the ICE's pool (8.3); both stay **hidden until the ICE is destroyed**. Nothing about Salvage is visible at level start.
- **Planning hint (tunable):** the ICE info panel shows a yes/no hint, "may drop a card" or "no Salvage", derived from the ICE type; it does not show the chance or the card. Alternatives to try in playtests: show the chance (50% / 100%), or show the card category (regular / special).
- Salvage is a full card (rank, suit, optional effect). It sits in the **Salvage slots** (**3**, tunable; if full, the new card replaces the oldest) and can be included in any run as one of the (max 5) played cards. It scores its rank points, forms combinations and flushes with the hand cards, and its effect (if special) triggers when scored.
- **Play order:** Salvage cards are always placed after the hand cards, so the order of scoring cards (which one is "last" for SHRED and QUARANTINE, and the Glass Cannon roll order) is deterministic.
- It is **used once**: it is consumed when played (even as a kicker), never enters the deck, and vanishes at the end of the level if unused. Effects about the deck (Glass Cannon destruction, Recycler discard draw) do nothing on a Salvage card.
- Because the player cannot see what a drop will be, paying to destroy an ICE is a gamble on top of the saved penalties: a hint of "may drop a card" is an incentive, not a promise.

---

## 9. Daemons

Programs the player acquires that modify hands, like Balatro's Jokers. Daemons are the primary scaling lever.

| Rule | Default |
|---|---|
| RAM | The player has **RAM**; each installed Daemon uses **1 RAM**, so N RAM = N Daemons (3 RAM = 3 Daemons). **MVP: fixed 3 RAM** at job start, shown as a RAM bar. A full RAM bar blocks installing a Daemon until one is sold; selling frees its RAM. |
| Order | Left to right; the player can reorder. Order matters for additive effects only through 5.3 step 5. |
| Rarity | Common, Uncommon, Rare. Shop odds 40% / 40% / 20% (raised from 70 / 25 / 5 so Rare Daemons are offered often enough to be evaluated). |
| Selling | Sell price = half the buy price, rounded down. |
| Look | A Daemon is a 36x36 tile on a violet ground with a 32x32 icon and the rarity frame of 4.3 (Common sage, Uncommon teal, Rare crimson). In the shop it is drawn at 2x (72x72). Daemons use a rounded-square silhouette so they are never mistaken for ICE. |
| Duplicates | A Daemon cannot be installed twice at the same time: the shop never offers a Daemon that is currently installed. A Daemon that was sold may be offered again. |
| Acquisition | The shop (MVP). Databases give cards only. |
| Unlocks | The shop pool contains only unlocked Daemons (section 12). |

### 9.1 MVP Daemons (10)

| Name | Rarity | Price | Effect | Unlock |
|---|---|---|---|---|
| Overclock | Common | 7 | +3 Mult. | Start |
| Cache Line | Common | 6 | +20 Points. | Start |
| Duo | Common | 6 | +5 Mult if the combination contains a Pair. | Start |
| Black Hat | Common | 6 | Each scoring ♠ gives +2 Mult. | Start |
| Crowbar | Uncommon | 9 | Scrape Costs -40% (round down to 5). | Start |
| Backdoor | Uncommon | 9 | Database defense -40% (round to 5). | Start |
| Spillway | Uncommon | 9 | Overflow from a Database run to the Main Server is x2.6. | 30 Rep |
| Laundromat | Uncommon | 9 | +5 Creds at the end of every level. | 30 Rep |
| Overdrive | Rare | 11 | x1.75 Mult. | 60 Rep |
| Ghost Protocol | Rare | 10 | The first 3 subroutines that would fire each run are ignored. | 60 Rep |

Laundromat is marginal by design: bought at the first shop it pays out twice before the last shop (L2 and L3 clears, 10 Creds for a 9 Cred price); a payout at the end of the boss is worth nothing because the job is over.

**Sim status (competent bot, section 19.2):** every Daemon is now in at least 10% of the final loadouts on Standard Issue (Ghost Protocol 10.1%, Laundromat 10.3%, Spillway 10.8%, Backdoor 11.3%, Crowbar 11.7%). Overclock, Cache Line, Duo, Black Hat and Overdrive form the core (44 to 61% of winning jobs each). The utility Daemons (Crowbar, Backdoor, Spillway, Laundromat, Ghost Protocol) are bought for their loadout slot rather than for winning: they are in only 0.4 to 9.7% of winning jobs, which is intended (sidegrades that serve a build, 19.3). Overclock was raised from 6 to 7 Creds because at 6 it was in 89% of winning jobs. Two deck-specific shortfalls remain (Ghost Protocol 6.8% of loadouts on Monochrome, Laundromat 9.8% on Courier, 19.3 #6). The competent bot's Daemon valuation was reworked in pass 2 (the guarded Main Server is weighted by level, Laundromat by useful payouts left), so loadout shares are comparable within pass 2 only.

Post-MVP examples: Straight Line (+40 Points if the combination contains a Straight), suit variants of Black Hat, a Daemon that adds a flat "+N Score" after the multiplication, Daemons that interact with Salvage.

### 9.2 RAM

- **MVP:** RAM is fixed at **3**. It cannot be bought, and there is no boss or meta source in the MVP (the level 4 boss ends the job). With 3 RAM the player holds 3 of the 10 Daemons, so every install is a build decision.
- **Post-MVP (proposed):**
  - **Shop purchase** ("Hardware: RAM +1"), at most one offer per shop from the shop after level 2. Price curve (tunable): 4th RAM **8** Creds, 5th **14**, 6th **22**; maximum 6 RAM.
  - **Boss reward:** beating the level 4 boss in the full game grants +1 RAM (a rare source).
  - **Meta unlock** "RAM Expansion": starting RAM 4, 150 Rep, one purchase.
- Each Daemon costs 1 RAM; variable RAM cost per Daemon is not planned.

### 9.3 Rarity and price balance with limited RAM

Daemon numbers are proposals for 3 RAM; the target is a winning job with 3 Daemons at the boss, usually 1 of them Rare. The reference economy (11.3) buys about 3 Daemons across the 3 shops, so RAM fills around the last shop. Sim: RAM is full at the boss in 95.4% of competent-bot attempts on Standard Issue (Monochrome 90.5%, Courier 99.1%; the novice bot, which spends on cards and Purge as well, was at 46.7% in pass 1 and was not re-measured). The Rare shop odds were already raised from 5% to 20% (section 9, Rarity row). Fallback levers if RAM-full jobs feel weak: lower Daemon prices by 1 Cred or move the boss RAM reward into the MVP. If jobs rarely fill RAM, lower prices are not needed; raise the number of Daemon offers per shop instead.

---

## 10. Levels

### 10.1 Per-level parameters

| Parameter | Default | Notes |
|---|---|---|
| Runs (plays) | **4** | Modifiable by level rule. |
| Discards | **3** | Rationed Net: 2. |
| Hand size | **8** | |
| Reward | base + 2 Creds per unused run | Base: L1 4, L2 5, L3 6, boss 8. |

### 10.2 Level generation (seeded)

| Level | Databases (tier mix) | start_discovered | ICE on Databases | ICE on Main Server | ICE tier mix |
|---|---|---|---|---|---|
| 1 | 2 (I) | 1 | 0 to 1 | 0 | I |
| 2 | 2 (I and II) | 1 | 1 to 2 | 1 (tier I) | I, II |
| 3 | 2 to 3 (I to III) | 1 | 2 to 3 | 1 (tier II) | I, II, III |
| 4 (boss) | 2 to 3 (II and III) | 1 | 2 to 3 | 1 tier II + Black Ice | I, II, III |

The level 2 Main Server ICE was added in tuning pass 2 (it was none): L2 ICE pressure rose from 4.0% to 10.1% with no effect on job win (52.0% against 52.8% at the same seed).

Generator rules: at most 2 ICE per target; Probe starts `start_discovered` Databases online and leaves the rest offline (section 7); L1 and L2 always contain at least one tier I Database with no ICE; the level seed fixes the SUIT LOCK suits and the hidden Salvage cards; no level may place only unpayable ICE on the Main Server (check: the Main Server's ICE Scrape Costs sum <= 60% of the target); Kill Switch only guards tier II and III Databases; survivability check: for the reference hands used by the simulator, the subroutines of all ICE on one target remove at most 50% of the Hand Score (tunable). The reference hands are a fixed set (for example a Flush of 2 to 10 of one suit) **rotated over the 4 suits**, because one fixed suit made every SUIT LOCK layout on that suit fail the check; SEVER is excluded from the loss check (it can cancel a run by design, see 8.2).

### 10.3 Level rules

Each level may add one **rule** (section 6.1). Rules are data (`LevelRule` resources) that hook into hand size, discards, ICE guard, or scoring. Post-MVP rules (examples): Throttled Uplink (hand size 7), Noisy Net (+1 ICE on every Database), Rich Vault (+1 data card, +1 ICE).

---

## 11. Shop and economy

After every cleared level (except the last) the shop opens.

### 11.1 Income

- **Level reward:** base (L1 4, L2 5, L3 6, boss 8) + **2 Creds per unused run**. Unused discards pay nothing.
- Starting Creds: **4** (Courier: 10).
- Effects: Payload (♦ 8 special card, +2), Laundromat (Daemon, +5 per level), Siphon (ICE, loses Creds).
- No interest in the MVP.

### 11.2 Stock

| Slot | Contents | Price |
|---|---|---|
| 2 Daemon slots | Random unlocked Daemons by rarity (40 / 40 / 20, section 9), never one that is installed | Price of the Daemon (9.1): Common 6 (Overclock 7), Uncommon 9, Rare 11 (Ghost Protocol 10) |
| 2 Card slots | One catalogue card each, shown by name with rank, suit, effect and price: a regular card or an unlocked special card, whose rarity is drawn by weight Common / Uncommon / Rare **45 / 35 / 20** (4.6 for duplicates) | Card base 2 + effect price: none 0, Common +2, Uncommon +4, Rare +7. Totals: regular 2; special 4 / 6 / 9. A catalogue entry may override its price in data. |
| 1 Data Pack | Reveal 3 catalogue cards (weights as a tier II Database: 50% regular / 50% special, special rarity 55 / 34 / 11), pick 1 | 5 |
| Service: **Purge** | Remove 1 card from the deck (min deck 12) | 4, +2 per use this job |
| **Reroll** | Re-rolls the Daemon and Card slots (Data Pack stays) | 3, +1 per reroll in this visit |
| *Post-MVP:* **RAM +1** | One offer per shop from the shop after level 2 (9.2) | 8 / 14 / 22 for the 4th / 5th / 6th RAM |

Sale prices: Daemons sell for half (round down). Cards cannot be sold. The effect price is for the effect on top of the card; the card itself always costs the same base.

### 11.3 Reference economy

A typical clear with 1 unused run on L1 pays 4 + 2 = 6 Creds; with the 4 starting Creds that is 10 at the first shop: one Common Daemon (6, or 7 for Overclock) plus a regular card (2), or with a 6-Cred Daemon a Common special card or Purge (4). Over the 3 shops of the MVP a player with 1 unused run per level earns about 25 Creds in total (4 + 6 + 7 + 8): about 3 Daemons, enough to fill the 3 RAM by the last shop, plus a few cards; Creds beyond a full RAM go to cards, Purge and rerolls. The sim shows the real income is higher: the competent bot leaves 2.3 / 1.7 / 1.4 runs unused on L1 / L2 / L3, which pays about 30 Creds over the same shops (4 starting + 8.6 + 8.5 + 8.8; a Laundromat bought at the first shop adds 10 more before the last shop). The extra unused runs are accepted (19.1, unused-runs band) and the economy is priced on this real income. Courier starts with 6 more.

---

## 12. Meta progression and saves

### 12.1 What persists and what is lost

| Persists (profile) | Lost on defeat (job state) |
|---|---|
| **Rep** (meta currency), unlocks (starter decks, catalogue cards, Daemons in the pool), statistics, best result, settings, seen-tutorial flags | Deck, Daemons, Creds, level progress, shop state, Salvage cards |

### 12.2 Rep

- Earned at the end of every job, win or lose: **10 Rep per level cleared**, plus **40 Rep** for beating the final boss. A full MVP win is 80 Rep.
- Spent in the **Hideout** (a simple menu in the MVP) to unlock items in the pool. Unlocks add options; they do not increase raw power by themselves (new Daemons and cards are sidegrades with different synergy; two unlocked decks change the starting build).
- MVP unlock list and cost: Monochrome 60, Courier 100, catalogue cards Shielded Chip 20, Wide Net 20, Chameleon 40, Glass Cannon 40, Spillway 30, Laundromat 30, Overdrive 60, Ghost Protocol 60. Total **460 Rep** (roughly 8 to 12 jobs, since an average job pays 25 to 50 Rep).

### 12.3 Saves

- **Profile save:** Rep, unlocks, stats, settings. Written after every job and every settings change.
- **Job checkpoint:** written at the start of every level and on entering the shop; resuming returns to the last checkpoint. Mid-level resume is post-MVP.
- Format: versioned JSON in `user://`, with a migration table and an integrity checksum. Atomic write (temp file then rename). Saves store the **job seed and the action log** as well as a state snapshot, so a bug report can be replayed.

---

## 13. Win and lose conditions

- **Win a level:** Main Server score >= target.
- **Lose the job:** runs left reaches 0 and the target is not met. A losing run draws back to hand size before the job is lost. There is no other lose condition (no detection meter, no HP).
- **Win the job:** clear the final boss level (Level 4 in the MVP, Level 8 in the full game).
- Quitting mid-level resumes from the last checkpoint (section 12.3). Abandoning a job counts as a loss (Rep paid for levels cleared).
- **Public demo.** A nonfinal clear opens Go Deeper or Jack Out. Central Vault banks automatically. See section 18 for session scoring.

---

## 14. UI and UX

### 14.1 Layout sketch (1280×720 flat demo canvas)

**Demo baseline (Matheus-approved flat UI):** the playable HUD is the Japan Ramen layout in the flat clean demo. Logical canvas is **1280×720**, stretch `canvas_items`, aspect `keep`, scale `fractional`. Type is Space Grotesk and JetBrains Mono. Combat keeps the Japan Ramen composition (Main Server HUD on top, Databases in the middle, bottom-left terminal, split execution buffer + hand, Run/Discard on the right). The HUD names the Runner **KESTREL**. Region tokens live in `CombatLayout` in the repo. Full style tokens: `ui-demo-flat-direction.md`.

**Parked / superseded for demo:** earlier **480×270** and **640×360** pixel canvases, integer-only UI scale, and the pixel chrome in `ui-art-direction.md`. Keep the historical sketch below as parked reference only.

```text
 0              264 300                                              980 1060          1280
 +--------------------------------------------------------------------------------------+ 0
 | MAIN SERVER · name              240 [======bar======] 520              [ MENU ]       | HUD 1280x72
 +--------------------------------------------------------------------------------------+ 72
 [chip][chip][+]         [ DB Archive-7 ]  [ DB Vault-2 ]  [ DB Cache-9 ]                  targets
 RAM 2/3                    DEF 160           DEF 105          DEF 240                     y ~88..268
                         [ ICE costs… ]                    [ ICE costs… ]
 +-------------+              EXECUTION BUFFER 5/5
 |  TERMINAL   |           [96x136] x5                                                     y ~308..456
 |  248x400    |           hand: up to 8 cards, preferred step ~92                         y ~480..640
 +-------------+                                                              [ RUN 3/4 ]
                                                                              [ DISCARD ]
```

Layout rectangles (x, y, w, h) on the **1280×720** canvas (`CombatLayout` flat demo):

| Region | Rect | Content |
|---|---|---|
| Main Server HUD | 0,0,1280,72 | Emblem, MAIN SERVER + name, status, score / target (display prominence), progress bar, active rule, Menu |
| Program slots | 16,88,240,72 | Up to 3 Daemon slots + RAM (`SystemDock`) |
| Target area | 300,88,680,180 | Up to 3 Databases; **DEF and ICE visible on every Database**; gold corner brackets on the selected target |
| Terminal | 16,176,248,400 | Hand evaluation (combo, Points × Mult, output), target analysis (defense, breach forecast, scrape), draw/discard |
| Buffer | 360,308,560,148 | Up to 5 selected cards (flat 96×136 panels), fully visible |
| Hand | 300,480,720,160 | Remaining hand cards; preferred step ~92 at 8 cards (**split buffer + hand**) |
| Actions | 1060,512,200,144 | RUN (primary) and DISCARD (secondary) |

> **Parked pixel sketch (640×360 Variant B, superseded by demo baseline):** HUD 0,0,640,44; programs 8,56,104,46; targets 144,54,352,112; terminal 8,184,116,148; buffer 192,184,256,68 (48×68 cards); hand 135,264,370,68; actions 516,264,116,68. See also parked 480×270 specs in `docs/ui/` audits.

- **Main Server HUD** is the antagonist strip: identity, banked score vs required target, bar, derived status, level rule when active.
- **Databases** use flat / SVG node chrome for the demo. An online Database shows defense and an ICE indicator (count and/or scrape costs). An offline Probe slot shows unmapped chrome and cannot be selected. Selected target uses a **gold** ring/brackets.
- **Terminal** is the diegetic evaluation readout for the current selection (not a second score board).
- Hand and buffer stay **two rows** for now. A single-row hand (lifted selected cards) remains proposed, pending approval.
- After RUN, ICE fire one by one; when they have resolved and the Hand Score has counted up, a floating **PAY SCRAPE?** window appears (InteractionWindow + plain modal scrim). The prompt does not appear if the run was cut by SEVER or no ICE is affordable.
- Between levels: Shop; Data reward; Level-clear and job-end. Hub / reward screens follow the same **1280×720** flat demo canvas.
- **Danger / role colors (demo):** use `DemoPalette` tokens (teal Points, amber scrape/defense, pink modifiers, green success, gold selection). Parked pixel danger-text rules and the 17-colour frost/crimson map live in `ui-art-direction.md` §2 and are not the demo chrome source of truth.

### 14.2 Input

| Action | Mouse | Keyboard | Controller |
|---|---|---|---|
| Select/deselect card | Left click | Left/Right to move focus, Space | D-pad or left stick, A |
| Reorder hand | Drag | Shift + Left/Right | LT + D-pad |
| Select target | Click node | Tab / Shift+Tab, or Up/Down on the node column | LB / RB |
| Pay Scrape prompt: toggle an ICE | Click its checkbox | Left/Right pick the ICE, Space toggles | D-pad Left/Right pick the ICE, A toggles |
| Pay Scrape prompt: confirm / pay nothing | Click PAY & SCORE / PAY NOTHING | Enter / Esc | RT / B |
| RUN | Click RUN | Enter | RT |
| DISCARD | Click | D | B |
| Sort hand | Click | S | X |
| Inspect (tooltip) | Hover | I | Y |
| Pause / settings | Esc | Esc | Start |

All screens are fully navigable by keyboard or controller with consistent focus order; mouse and controller can be mixed. Input actions go through Godot's InputMap and are remappable.

### 14.3 Accessibility (MVP)

- Suits are distinguished by **shape and color**. The default is a **4-color deck** (spades soot, hearts crimson, diamonds violet, clubs lime with an outline and olive rank ink); options are a **Classic** 2-color deck (black and red) and a **High contrast** mode (frost card face, all ink soot, hearts and diamonds drawn hollow). Shape is the primary cue in every mode.
- **Demo baseline:** logical canvas **1280×720** with stretch `canvas_items`, aspect `keep`, scale **`fractional`** (letterboxing via aspect keep; no separate non-integer UI zoom control). **Parked:** integer-only scale of the old 480×270 / 640×360 pixel canvases. Animation speed (1x, 2x, instant) and the juice toggles of 14.4 (card motion, particles, screen shake, count-up, flash, glitch, CRT-style post-process), with the presets **Full**, **Reduced** (no shake, no flash, no glitch, half particles) and **Minimal** (everything off, instant); a reduced flashing mode (`fx_flash` off) removes full-screen flashes and limits luminance changes to 3 per second. Flat demo pass does not add new shaders or animation systems.
- Turn-based, no timed inputs. Tooltips are available on focus for keyboard and controller. Tooltips exist only for cards, Databases, and Daemons. A card tip shows rank, suit and points, plus the effect only for a special card. A Database tip shows defense and any ICE Scrape cost. An offline Database tip says the slot is unmapped until Probe.
- Remappable keys; no hold-only inputs required (hold actions have a toggle alternative).
- Post-MVP: screen reader labels, colorblind palettes beyond the 4-color deck, text-to-speech for tooltips.

### 14.4 Feedback

Score tick animation (Points x Mult counting up) with escalating audio per scoring card, ICE fire animation per subroutine (shown in order, skippable, before the Hand Score counts up), the penalties shown as negative numbers, the pay prompt after the Hand Score settles, the paid cost shown as a negative number and the destroyed ICE (with a Salvage reveal if it drops), breach and level-clear sequence. A "run cut" banner explains a SEVER cancellation and why there was no prompt. Everything can be sped up or skipped: any key or click advances to the end state of the current sequence.

The juice is Balatro-level (card tilt and bounce, escalating score count-up, screen shake, pixel particles) and **every effect is toggleable**. Toggles: `fx_card_motion` (tilt, bounce, squash), `fx_particles`, `fx_shake`, `fx_countup` (off = final numbers appear at once, event order kept), `fx_flash` (reduced flashing), `fx_glitch` (glitch on Rare cards, SEVER and defeat) and `fx_crt` (the palette-pure post-process of section 15). Presets: Full, Reduced, Minimal (14.3). Timings below are at animation speed 1x (2x halves them, "instant" skips them). Card tilt is a pixel-snapped shear, not a rotation, so sprites keep a single pixel size. Score shake scales with the Hand Score over the remaining target: under 25% none, 25 to 50% 1 px, 50 to 100% 2 px, 100% or more 3 px plus particles.

| Event | Animation | Sound cue | Duration | Toggle |
|---|---|---|---|---|
| Card hover or focus | lift 2 px, pixel-shear tilt toward the cursor, frost 1px edge | `ui_tick_soft` | 80 ms | `fx_card_motion` |
| Select card | rise 8 px with 2 px overshoot bounce, squash 1 px, step index appears | `card_select` (pitch +1 semitone per card already selected) | 120 ms | `fx_card_motion` |
| Deselect card | drop 8 px, settle | `card_deselect` | 90 ms | `fx_card_motion` |
| Deal and draw | cards slide from the draw pile into the fan, staggered, flip from back | `card_deal` per card | 140 ms each, 40 ms stagger | `fx_card_motion` |
| Sort and reorder | slide to the new slots with a tiny bounce | `card_shuffle_short` | 120 ms | `fx_card_motion` |
| Discard | selected cards fly to the discard pile, squash, dither fade | `card_discard` | 180 ms | `fx_card_motion` |
| Select target | gold ring snaps and pulses; node bobs 1 px | `target_lock` | 150 ms | `fx_card_motion` |
| RUN pressed | button squash 2 px; chosen cards lift into the play zone, cluster | `run_commit` (short modem chirp) | 200 ms | `fx_card_motion` |
| ICE fires (per subroutine) | ICE shakes 4 px, 1 frame frost flash (palette flash), subroutine icon pops 1.5x, "-N" (crimson icon plus frost number) floats up, glitch strip across the affected card | `ice_zap` (distinct per subroutine family) | 280 to 320 ms each, skippable | `fx_shake`, `fx_flash`, `fx_glitch` |
| Scoring card tick | each scoring card pops up 4 px, its rank points float up in teal | `score_tick` (pitch rises one semitone per scoring card, up to +12) | 110 ms each | `fx_countup`, `fx_card_motion` |
| Combination name reveal | "FLUSH" stamps in frost slam-size text with a 2 px shake and a gold underline | `combo_stamp` | 220 ms | `fx_shake` |
| Points x Mult count-up | Points (teal box) and Mult (crimson box) tick up as effects apply; each add bumps the box 2 px; the product is slammed in gold slam-size text | `count_loop` (pitch escalates), `product_slam` | 0.4 to 1.6 s (log of score over target) | `fx_countup` |
| Score shake tier | by Hand Score over remaining target: under 25% none; 25 to 50% 1 px; 50 to 100% 2 px; at least 100% 3 px plus particles | `impact_s`, `impact_m`, `impact_l` | 150 to 350 ms | `fx_shake`, `fx_particles` |
| Card effect triggers | effect icon pulses, a chip "+8" or "+1 Mult" pops over the card | `fx_pop` | 160 ms | `fx_card_motion` |
| Daemon triggers | tile jiggles 1 px, glint sweep, small "+3 Mult" chip | `daemon_blip` | 140 ms | `fx_card_motion` |
| Hand Score settles | gold slam-size number, ring pulse around the node | `cha_ching` | 200 ms | `fx_countup` |
| Pay prompt opens | panel drops 12 px with overshoot | `ui_panel_open` | 160 ms | `fx_card_motion` |
| Toggle an ICE in the prompt | checkbox pops, Net Score and result digits roll | `ui_check` | 120 ms | `fx_countup` |
| Pay Scrape | cost floats out as a crimson icon plus frost number, coin particles fly to the bar, ICE shatters (palette shards), Salvage crate pops | `scrape_pay`, `ice_shatter` | 360 ms | `fx_particles` |
| Salvage reveal | crate opens, card flips from back, slides to a slot | `salvage_open` | 300 ms | `fx_card_motion` |
| Database breach | node flashes lime 3 frames, cracks, the data cards fan out | `breach_ok` | 300 ms | `fx_flash`, `fx_particles` |
| Database held | node shakes 2 px, "DEFENSE HELD" stamp, crimson icon | `breach_fail` | 240 ms | `fx_shake` |
| Overflow to Main Server | pixel stream flies along a line to the score bar, the bar fills in stepped 8 px ticks | `overflow_stream` | 400 ms | `fx_particles` |
| Score bar fill | stepped fill, 1 frame gold flash at the end | `bar_tick` | 120 ms per step | `fx_countup` |
| Run cut (SEVER) | full-width crimson "RUN CUT" banner slam with an explanation line, glitch for 300 ms, cards discarded | `sever_hit` | 600 ms total | `fx_shake`, `fx_glitch`, `fx_flash` |
| Level clear | bar flash gold, pixel confetti, "ACCESS GRANTED" stamp, leftover runs convert to Creds one by one | `level_clear`, `coin_tick` each | 1.2 s plus 120 ms per run | `fx_particles`, `fx_countup` |
| Job lost | "CONNECTION LOST" glitch collapse, screen shuts down to a horizontal frost line then black | `defeat_drop` | 800 ms | `fx_glitch`, `fx_crt` |
| Shop buy | card or Daemon flies to the deck pile or RAM, price tag pops, Creds roll down | `buy` | 200 ms | `fx_card_motion`, `fx_countup` |
| Daemon install | tile flash with the shade LUT up one step, RAM pip fills lime | `daemon_install` | 220 ms | `fx_flash` |
| Purge and destroy (Glass Cannon) | card dissolves by a dither threshold over its pixels | `card_dissolve` | 400 ms | `fx_particles` |
| Button press | squash 2 px, 1 frame frost edge | `ui_click` | 60 ms | `fx_card_motion` |
| Rare card idle | 1 frame glitch every 2 to 4 s | none | 80 ms | `fx_glitch` |

Sound cue names are placeholders for the audio pass (section 15). Details and implementation notes: `ui-art-direction.md`, section 6.

---

## 15. Art and audio direction

- **Demo UI style (current baseline):** flat, clean, minimal; dark navy; **1 px** borders; corner radius **2–4** (`StyleBoxFlat`); smooth text; no pixel fonts, dither chrome, pixel-snap UI, or new shaders/animation for the demo pass. Hostile-system tone with Balatro-like hierarchy and predictable info placement. Full roster and tokens: `ui-demo-flat-direction.md`. Reference still: `media/hybrid-ui/flat-ui-target-composition.jpg`.
- **Demo fonts:** **Space Grotesk** for Display / Body / Caption; **JetBrains Mono** for terminal readout and numeric columns. Nothing essential below **12 px** on the 720 logical canvas. **Parked as primary UI fonts:** Galmuri / m5x7 / m6x11plus (see parked pixel notes below).
- **Demo palette:** `DemoPalette` tokens (navy 0/1/2, cream, ink, text / text_dim, teal, green, amber, pink, gold, border) mapped into the Theme. The **17-colour lock for UI chrome is PARKED**.
- **Demo cards / nodes:** flat cream card panels with Space Grotesk ranks and SVG suit glyphs; regular A–K cards keep corner rank and suit marks with blank centers; center art is only for special cards. Databases as flat / SVG targets; Main Server as the top HUD strip. Card logical size on the demo canvas is **96×136** (`CombatLayout.CARD`).
- **Parked pixel art direction (superseded for demo UI):** pixel art, retro computers, arcade-neon with a Balatro-like tone; chunky shapes; thick 1 px dark outlines; dithered halos; **strictly 17 colors** (table below). Full production plan remains in `ui-art-direction.md` (bannered PARKED). Do not treat it as the active demo chrome source of truth.

  | Name | Hex | Name | Hex |
  |---|---|---|---|
  | frost | `cbd8f6` | umber | `271c15` |
  | bone | `cfc9b3` | soot | `140e0b` |
  | lime | `8cc54f` | black | `000000` |
  | sage | `a3b49e` | crimson | `ba2f4a` |
  | gold | `caa857` | rose | `ab555c` |
  | teal | `64a6ae` | violet | `66348f` |
  | amber | `be8833` | magenta | `831961` |
  | slate | `65708d` | olive | `343624` |
  | navy | `252246` | | |

  *(Parked roles.)* frost primary text, sage secondary, slate disabled; soot/umber wells; navy board; gold money/Creds/Hand Score; teal Points; crimson Mult/danger; lime success/Databases; amber warning/Salvage/DISCARD; ICE magenta/violet/rose; Daemons on violet. Contrast table: `ui-art-direction.md` §2.4.
- **Parked pixel cards / nodes / fonts / post-process / art production:** 48×68 and 32×45 pixel cards; m5x7 / Galmuri design-size bitmap fonts; palette-pure CRT post-process and Sprite Fusion staged pipeline — all documented in `ui-art-direction.md` and **parked** for the flat demo. Re-open only if pixel direction is un-parked.
- **Audio:** dark synthwave/ambient chiptune loop per act; keystroke and modem SFX; scoring escalates in pitch; distinct sounds for paid ICE, ICE fire, breach, level clear and defeat. Buses: Master, Music, SFX, UI.

---

## 16. Platforms

| Item | Target |
|---|---|
| Primary | **Steam** (Windows, Linux; macOS if cheap), **Itch.io** (same builds). |
| Others | Single-threaded Web demo for itch.io. Consoles and mobile remain out of scope. |
| Resolution | **Demo baseline:** **1280×720** logical canvas, stretch `canvas_items`, aspect `keep`, scale **`fractional`**. **Parked:** 480×270 / 640×360 pixel canvases with integer-only scale. |
| Steam Deck | Target "Playable"/"Verified": 60 fps, controller-first (section 14.2), readable text at 800p. |
| Achievements, cloud saves | **Post-MVP.** Behind a `PlatformService` interface (null implementation for itch builds); Steam via GodotSteam later. |
| Distribution | Settings, saves and profile stored in `user://`; no online requirement. |

---

## 17. Technical notes (Godot 4.7, 4.8-compatible)

### 17.1 Engine and version

**Recommendation: develop the MVP on Godot 4.7.2 (GDScript, static typing), keep the project 4.8-compatible, and upgrade to 4.8.x once the conditions below are met.** Checked on 15 December 2026 against godotengine.org (download archive and release notes), the official 4.7 to 4.8 upgrade guide, and the GdUnit4 and GUT repositories:

| Fact | Status |
|---|---|
| Godot 4.8 | Stable since 10 December 2026 (five days ago); no 4.8.x patch release yet. |
| Godot 4.7 | 4.7.2-stable (18 August 2026) is the latest 4.7 patch; the installed editor is a 4.7.x build. |
| GdUnit4 | v6.2.3 (1 November 2026) lists Godot 4.7 and 4.7.1 as supported (4.7.2 is a patch of the same line, to be confirmed at setup). v7.0.0, which targets 4.7 to 4.8, is not released yet. |
| GUT | v9.7.1 (`godot_4_7` branch) targets 4.7.x. No GUT release lists 4.8 yet. |
| 4.7 to 4.8 migration | Official guide: "relatively safe for most games". The GDScript-incompatible API changes it lists concern language-server stubs, `Image.compress` ASTC parameters and the editor script panel, none of which a pure 2D card game uses. |

**Why 4.7.2 now:** the installed editor and MCP workflow are 4.7.x; 4.8 is days old with no patch release; both test frameworks only have released versions for 4.7; and the 4.8 headline features (Trail3D, XR, Android SDK manager) do not matter for a 2D pixel-art card game (UI sound themes for Control nodes are the only relevant one, and can wait).

**Pin:** `4.7.2-stable` for editor, export templates and CI. GdUnit4 6.2.3 (GUT 9.7.1 as the fallback).

**Keep it 4.8-compatible (migration risks to avoid or neutralize):**
- Set `gui/common/auto_focus_strategy` explicitly in the project settings. 4.8 makes a new "Balloon" strategy the default for new projects, which would change controller navigation if left implicit.
- 4.8 adds a built-in fullscreen toggle (Alt+Enter, action `ui_toggle_fullscreen`). Use that action for the fullscreen option instead of a custom key, or disable `display/window/size/enable_toggle_fullscreen_shortcut`.
- Set `input_devices/joypads/ignore_joypad_on_unfocused_application` explicitly (new projects ignore gamepad input on unfocused windows in 4.8).
- Do not make a script inherit from its own inner class (an error in 4.8); use inheritance by path.
- Do not call `ClassDB.can_instantiate` on global class names (use `ProjectSettings.get_global_class_list`).

**Upgrade to 4.8.x when:** (1) a 4.8 patch release (4.8.1) is out, (2) GdUnit4 7.0 (or a GUT release with 4.8 support) is released, (3) the editor MCP tooling is confirmed on 4.8, and (4) the unit tests, property test and golden replays pass on 4.8 in CI. Until then CI runs on 4.7.2 only. GDExtensions (Steam) are post-MVP and must be rebuilt for the engine version in use.

### 17.2 Architecture outline

```text
res://
  core/            pure logic (extends RefCounted, no Node, no Input, no Time, no Control)
    model/         JobState, LevelState, Deck, Hand, SalvageSlots, Target (MainServer/Database), IceInstance, DaemonInstance
    rules/         CombinationEvaluator, ScoringPipeline, PreviewBuilder, ScrapeRules, LevelGenerator, ShopGenerator
    commands/      Command classes (SelectTarget, ToggleCard, Run, PayScrape, Discard, Buy, Sell, Reroll, Purge, PickData, ...)
    events/        Event records emitted by the engine (CardsDrawn, SubroutineFired, IceDestroyed, ScoreTicked, ...)
    rng/           seeded RNG streams
    content/       Registry that loads and validates the data
  content/         data-driven resources (.tres)
    cards/ ice/ daemons/ subroutines/ levels/ servers/ decks/ shop/
  game/            thin Node glue: GameController, scene flow, autoloads (kept minimal)
  ui/              scenes and views (Control), theme, tooltips, focus navigation
  platform/        PlatformService (null, steam)
  save/            ProfileStore, JobCheckpoint, migrations
  tools/           headless balance simulator, content validator
  tests/
```

### 17.3 Command and event pattern

- The UI never mutates state. It sends **Commands** to the engine: `engine.apply(command) -> Array[Event]`. The engine validates, mutates the model, and returns an ordered list of **Events** that the UI animates.
- `PreviewBuilder.build(state, draft)` is a pure function that returns, for the draft selection (target and cards): the Hand Score after the target's ICE have fired, whether SEVER would cancel the run, and for every possible Scrape subset the Net Score and Database result. The run resolver and the preview call the same functions.
- A run is two commands. `Run(target, cards)` returns the events `RunCommitted`, `SubroutineFired` (one per subroutine, in order), `HandScored`, then either `RunCancelled` (SEVER; the turn goes straight to the draw) or `PaymentOffered` (or no event if nothing is payable). The engine then waits in the phase `AWAITING_PAYMENT`. `PayScrape(ice_ids)` (an empty list pays nothing) returns `IceDestroyed`, `SalvageDropped`, `ScoreApplied`, `DatabaseBreached`/`DatabaseDiscovered`/`LevelCleared` as applicable. A cleared level skips `CardsDrawn`. Otherwise `CardsDrawn` follows, including on a losing run, before `JobLost` if runs left is 0 and the target is not met. The phase is transient: checkpoints are never written in it (12.3), and both commands go into the action log.
- The command log plus the job seed reproduces a job (replays, bug reports, tests).

### 17.4 Data-driven content

`CardData` (rank, suit, `effect_id`; an empty `effect_id` is a regular card), `CardCatalogue` (the fixed list of special cards: id, name, rank, suit, `effect_id`, rarity, optional price override, unlock; plus the 52 regular cards), `EffectDef` (id, rarity, effect price, hook ids, params, text), `IceDef`, `SubroutineDef`, `DaemonDef`, `DatabaseDef`, `ServerDef`, `LevelRule`, `StarterDeckDef` are `Resource` types. A runtime `CardInstance` wraps a `CardData` with a unique id. Rank and suit are required fields: the validator rejects any card without both, so no effect-only card can exist. Effects reference small stateless GDScript hook classes by id with parameters: `modify_points`, `modify_mult`, `on_scored`, `on_fire`, `on_destroyed`, `on_level_end`. A content validator (run in CI) checks ids, references, rarity weights, numeric ranges and the catalogue rules of 4.5 (rank rule as an error, Card Value band as a warning).

### 17.5 Seeded RNG

Every random decision uses a named stream derived from the job seed: `level_gen`, `shuffle`, `data`, `shop`, `salvage`, `effects`. Use an in-house PRNG (e.g. PCG32 in GDScript) rather than relying on the engine's generator, so seeds and replays stay stable across engine updates. State is serialized in checkpoints.

### 17.6 Tests

- Unit tests (GdUnit4 or GUT, headless in CI): combination detection (all 12), scoring order of operations (section 5.3 examples as fixtures), each subroutine (firing on commit, regardless of payment), the pay prompt after subroutines (paid ICE still fires in the run it is paid in and not in later runs), SEVER cancellation with no prompt, ICE of a breached Database vanishing, Scrape payment rules, overflow, Salvage rolls and hidden-until-destroyed reveal, RAM limit on Daemons, catalogue validation, level generation constraints, shop pricing, saves round trip and migration.
- **Property test:** for 200 seeded states, `preview == resolved result` for every legal draft and every Scrape subset (Hand Score, Net Score, Database result).
- Golden replays: recorded command logs must reproduce the same events and final state.
- Balance simulator: headless CLI (`tools/run_sim.sh`; `BOT=heuristic|novice|greedy JOBS=N SEED=n`) that plays N seeded jobs and prints win rate per level, runs used, score distribution, Daemon and card usage and Scrape statistics (results in section 19). Bots: **greedy** (always the highest Hand Score into the Main Server; no discards, no Scrape, ignores Databases; a floor), **heuristic / competent** (reads ICE through the preview code path, discards by Monte Carlo over the draw pile, cracks Databases when the defense is covered, pays Scrape by marginal value, shops by a Daemon valuator) and **novice** (plays by the printed combination, misses the best play 15% of the time, never reads ICE or effects). `tools/sweep.sh` evaluates a data variant without editing files, and the tests pin the GDD tables and worked examples. Rejected commands: 0 in every final run.
- Content validation test over every `.tres`.

### 17.7 Performance and rendering

**Demo baseline:** window **1280×720**, stretch **`canvas_items`**, aspect **`keep`**, scale **`fractional`** (as configured in `project.godot` for the flat demo). Smooth UI text (Space Grotesk / JetBrains Mono); no requirement to snap UI transforms to a pixel grid for chrome. Demo chrome colors come from **`DemoPalette`** / Theme — the 17-colour UI lock is **parked**.

**Parked pixel-art settings (superseded for demo):** nearest filtering (`default_texture_filter=0`), integer scaling, `canvas_items` + `scale_mode=integer` on a 480×270 or 640×360 base; snap 2D transforms/vertices to pixels; palette-snap pass and `Palette` literals only; `viewport` stretch proposed for palette-pure shaders. See parked `ui-art-direction.md`.

60 fps on Steam Deck. No threads required; the pure core is cheap (the evaluator checks C(8,5) subsets at most for hints).

---

## 18. MVP vertical slice

A playable slice where most elements can be experienced, with limited content, before adding more.

### 18.1 Public demo • Kestrel's first contract

**Player terminology**

| Term | Meaning in the demo |
|---|---|
| Job · Server · Run | A Job is the whole attempt. Each Server is a stage. One Run plays a Script against a target. |
| Hand · Script | Your hand holds the available cards. The pattern you play is a Script. |
| Power · Power remaining | Power is the result before Scrape. Spend Power to remove ICE. The rest goes to your target. |
| Corporation · ICE | The Corporation protects individual targets with ICE. Each > marker shows one effect. |
| Security | A penalty on Run 3 that applies whichever target you choose. Interrupts and Scrape cannot stop it. |
| ICE-Breaker · Interrupt · Scrape | An ICE-Breaker grants an Interrupt when selected. Each Interrupt stops one ICE effect this Run. Scrape removes the guard for later Runs. |
| Creds · Refresh | Spend Creds at the market. Refresh replaces the offers. |
| Daemon · Hardware | A Daemon uses RAM and applies its effect automatically. Hardware occupies a rig slot. |
| Jack Out · Payout · Traced | Jack Out secures your Payout. At 100 Trace you are Traced and the Job ends. |

Use these terms in the demo, including previews and logs. Keep the preview focused on strength. Show exact Power at the slam.

**What players see**

- Keep the ICE name. Describe each effect directly and fill in its actual values. Cross out interrupted effects in green and label them Interrupted. Show actual losses in Run History.
- A hidden Database stays invisible, including its cable and hit area, until its discovery condition is met. Once online, show **Database**, Defense and ICE. Keep rewards hidden until the breach.
- Show the Run number and Security penalty without a code name. Public Gateway has no Security warning.
- Say **Remove until the next Server** for temporary removal, **Remove from deck** for permanent removal and **Disable card effects this Run** for temporary suppression.

**Store pitch**

Compile a five-card Pipeline to crack a corporate server, or split it into smaller Scripts to interrupt a guard. Steal a card from a Database or spend Power to tear down ICE. Jack out with the Payout or take your rig one server deeper.

**Player promise.** In the first minute you can execute a Script and see what it buys. By the second server, a Daemon you chose and a countermeasure you just discovered should change which Script you want. Aim for 12–20 minutes to finish all four servers. This is a playtest target.

| Beat | What the player sees | Decision |
|---|---|---|
| Public Gateway · 300 | Kestrel vs Aurum Trust, 18 Standard Issue cards, 8 in hand, 6 runs, 3 discards, one accessible Database | Chase an early clear for +2 Creds per unused run or breach for a card and send overflow to Main |
| After Public Gateway | Reward, cumulative Payout, next layer | **Go Deeper** (Payout stays at risk) or **Jack Out** (secure Payout and end the Job) |
| Transaction Network · 520 | One tier I Main ICE, two discards | Build around the penalty or pay Scrape before another run |
| Market | One guaranteed Market, halfway through the Job | Spend Creds, then continue to Secure Archives |
| Secure Archives · 950 | Tier II ICE with two ordered ICE effects | Check which cards still score. A different target may preserve the hand's value |
| Central Vault · 1,050 | Tier II guard followed by Black Ice. A repeated Script loses 1 base Mult, minimum 1 | Plan for temporary card removal, reduced Power and the adaptive penalty. Winning secures the Payout automatically |

**The surprise happens when the connection opens.** Connecting reveals the seeded Main guard's name, ordered ICE effects, protocol or threshold, Scrape cost and a hint about recovering a card. The first selection of each guarded Database also opens a report. Inspect ICE reopens the report on the current guarded target. No draw, roll or run occurs during inspection. The signal updates with known ICE effects and interruptions before you commit. Reselecting a target cannot reroll its ICE.

#### Go Deeper or Jack Out

The player starts at Public Gateway. Each of the first three clears opens the results screen with **Jack Out** and **Go Deeper**. Go Deeper continues to the next Aurum Trust layer and leaves the Payout at risk. Jack Out secures the Payout and ends the Job. After Transaction Network, Go Deeper opens the one guaranteed Market. After Public Gateway and Secure Archives, Go Deeper starts the next layer with no Market. The fourth clear secures the Payout immediately. Plot Route is not in the demo.

#### Market progression

| Visit | Hardware available | Daemon offers | Card offers |
|---|---|---:|---:|
| After Transaction Network | Signal Filter, then Packet Buffer and RAM Board as stock allows | 2 | 1 |

Owned Hardware is listed separately. Two installed pieces fill the rig. Refresh replaces the current visit’s Daemons and cards at the same offer counts. Cooling is optional and available once per visit with positive Trace. No prices change. Version 3 keeps the same seeded draws and limits stock after generation. Older replays keep the full Market.

The briefing shows the target, upcoming Security and each guard’s effects and Scrape cost. Open **How do I stop ICE?** for the longer instructions.

#### Discovery and risk

F5 launches the live contract with `rig`, `protocols` and `routes` enabled. All 14 patterns work immediately. During selection, the current Script is recognized for this session. A resolved Run records the Script, increments its play count and updates its best rolled power before Scrape. A first execution shows a three-second notice without stopping input. Discards and canceled warnings never count. A plus sign marks recent discoveries when the Library opens.

The Script Library groups patterns into Attack, Intrusion, Exploitation and Overload. These categories organize the reference and grant no bonuses. Hover or focus a tile to see a clue or an example. All patterns reveals recipes without awarding discoveries. Base scoring shows the starting points and Mult only. The board offers one contextual hint at a time. Hints can be disabled or reset independently of records.

The game keeps plays, bests, encountered ICE, protocol effects, market sightings and preferences locally in `user://script_library_v1.cfg`. New jobs retain this knowledge. The engine, random number streams and replays never read the profile.

Trace carries between servers. Base Trace per Run is 4, 5, 7 and 9 in Server order. Add 1 per ICE effect that fires and 3 when Security triggers. Signal Filter saves 1 per Run. Interrupts prevent the corresponding ICE effect cost. The forecast distinguishes interrupted ICE effects from those that fire. At 100 Trace the job ends even if the same hand cleared Main. A lethal Run or discard opens a warning with Cancel focused. Returning to the hand costs nothing. Cooling at market costs 4 Creds and removes up to 15 Trace once at each relay.

#### How a Script works

Select one to five of eight cards in any order. Run spends one of six attempts. A discard adds 1 Trace and replaces selected cards without advancing the Run count. Open Script Library to check a pattern without losing the selection. Each protocol has a distinct glyph and printed name.

| Protocol | Trigger | Benefit |
|---|---|---|
| Force · bolt | Each unlocked scoring card | +3 points before multiplication |
| Ghost · ring | At least two selected | Interrupt one ICE effect |
| Logic · chevrons | At least two unlocked scoring cards | +1 Mult |
| Cache · bars | At least two unlocked scoring cards | Earn 1 Cred |

Selection and scoring differ. A spare Ghost can complete a defense even if only an Echo scores. An extra Cache card outside that Echo earns nothing. All four printed protocols in one play grant another interrupt.

| Script | Pattern | Base × Mult |
|---|---|---|
| Ping | Highest card | 5 × 1 |
| Echo | Pair | 10 × 2 |
| Double Echo | Two pairs | 20 × 2 |
| Fork | Three equal | 30 × 3 |
| Chain | Exactly three consecutive ranks, ace high | 10 × 2 |
| Stream | Exactly four of one protocol, excluding four equal | 18 × 3 |
| Pipeline | Five consecutive | 30 × 4 |
| Bandwidth | Five of one protocol | 35 × 4 |
| Trinity | Triple and pair | 40 × 4 |
| Swarm | Four equal | 60 × 7 |
| Singularity | Pipeline of one protocol | 100 × 8 |
| Cascade | Five equal | 120 × 12 |
| Nexus | Trinity of one protocol | 140 × 14 |
| Supernova | Cascade of one protocol | 160 × 16 |

Chain and Stream each interrupt one ICE effect. Standard Issue is ordinary cards only. Two selected Ghost cards interrupt one ICE effect. All four printed protocols in one play grant another interrupt. Interrupts stack and stop ICE effects in order across guards on this target for this run only. Spare interrupts expire. Pay Scrape after execution to remove a guard for subsequent runs.

**Example** · Secure Archives reveals two ICE effects. Two Ghost cards plus a Chain interrupt can stop both effects. On run three, Security still reduces the refill.

#### Corporate security

The server order fixes the security schedule. The revealed ICE varies by seed. The market announces the next Security penalty and the board flags it when due. It affects any target on the third Run and bypasses every breaker.

| Corporation | Server | Security |
|---|---|---|
| Aurum Trust | Public Gateway | No warning |
| Aurum Trust | Transaction Network | Lose 1 discard |
| Aurum Trust | Secure Archives | Draw 1 fewer card |
| Aurum Trust | Central Vault | Lose up to 3 Creds |

#### Reading Power

The engine adds scoring ranks and effects to the Script base, applies Mult and resolves the remaining defenses. For example, Force 4, Ghost 5 and Logic 6 earn (10 + 15 + 3) × 2 = 56 on an open node. The interface withholds the exact total until the slam. Before commit the board shows Script identity, known threats, Trace cost and a qualitative strength read against the selected objective. Weak is below 25%, Stable starts at 25%, Strong at 60%, Critical at 100% and Overkill at 150%. Unread ICE or a conditional cut makes that read uncertain, and the board says so. A Critical Database hit can still fall short of Main. After commit, `+` and `×` play in order with running Points and Mult. `×` reads louder than `+`. The product appears only at the slam, then the hit lands on the target. Ordinary Runs stay short. Skip and reduced motion remain. After the hit, Run History is the optional breakdown of the resolved scoring events. Generated Power, Scrape spend and actual target damage stay distinct.

**What you keep.** Payout is the sum of LevelCleared rewards, including unused-run bonuses. It is a session score, independent of the spendable wallet. Starting Creds, sales and card income do not add Payout. Spending never reduces it. Jacking out at a relay ends the attempt with a partial extraction. Losing forfeits the unsecured Payout. Clearing Central Vault is the only full win. Best secured Payout lasts for this session. The Library has its own persistent records. Extraction is a presentation-layer end to the session's active job. Core command replays reproduce gameplay up to that boundary, not the session record.

**Scope compared with the larger pitch**

| Idea | Demo decision | Reason |
|---|---|---|
| Numbered protocols and custom Scripts | Four protocols and 14 Scripts | Short patterns trade peak Power for protection |
| Detection meter and scanning currency | Six Runs per server, global Trace and free inspection | Preview and inspection are safe ways to experiment |
| Branching map | Go Deeper or Jack Out after each of the first three layers, with one Market halfway | Keep the demo short and make extraction a real choice |
| Software and hardware | Three starting RAM slots, two Hardware slots, Daemon trading, cards and stock refresh | Each purchase affects the next board. The starting unlock pool stays intact |
| Rare loot | Teal, a recovered card joins the hand for one use. It cannot be discarded and expires at level end | Paying Scrape can change the next play |
| CRT desktop and apartment | Preserve the flat 1280 × 720 HUD, use full-screen relay and ICE reports | Keep the board legible inside a browser embed |

The demo excludes progression saves, packs, purging, manual Daemon reordering, other starter decks and online scores. The broader MVP table below describes future scope. Sections 3, 11–13 and 16 describe the larger game wherever they extend this demo.

#### Score playback and Run History

Selection shows Script identity, known threats, Trace cost and a qualitative strength estimate. It does not show Points, Mult, Power, or protocol Point and Mult bonuses. Committing the Script plays `+` and `×` in resolver order and updates running Points and Mult. The product stays hidden until the slam. Space skips playback. Reduced motion skips it automatically. Any Scrape decision still requires player input. After the hit, the board offers Run History as the optional scoring breakdown. Run History is available on the board and results screen until the next job, including Trace changes and the actual Main gain after settlement. Reading history does not execute another command.

#### Onboarding, failure and extraction summaries

The first Job opens with short Runs and Trace lines, before other contextual tips. The live board keeps the numeric Trace indicator hidden during normal play; the Trace meter, warning colour and lethal confirmation remain. A lost Job says whether Trace reached 100 or the Server ran out of Runs, how many Servers were breached, and that the Payout was lost. Jack Out and a full win say the Payout was secured. Clearing a Server without extracting leaves the Payout unsecured. These summaries add no meta-economy.

#### Live network board

The central crystal represents Main. Its shape changes by server. The crystal and the keyboard-accessible header select the same target. Routes connect discovered Databases only. Trace has a dedicated meter on the runner terminal, without a numeric readout during normal play. At a projected 75 Trace the network picks up the warning colour, and a lethal action still has a written warning and confirmation. Each Protocol keeps its glyph and name alongside colour. Selection uses a thicker, brighter edge. Reduced motion holds the network still.

#### Demo simulation and regression checks

The banner and signal use the same selected objective, including Database defense. Strong begins at exactly 60%. The demo Job is Aurum Trust in gold on every layer. The board keeps the corporation name visible and identifies an upcoming Security penalty in text. The market forecasts the third Run before purchases and flags full RAM.

#### Hidden Databases

Each demo layer starts with one accessible Database. Public Gateway and Transaction Network hide two more. Secure Archives and Central Vault hide three. Offline Databases stay invisible, including cables and interaction areas. Each hidden Database draws a discovery condition from objectives the current layer can meet: execute an Echo, deal 100+ damage in one Run, execute a Stream, interrupt an ICE subroutine, execute a Full House, or reach high Trace (40). Interrupt is offered only when that layer has ICE. Meeting a condition lights the cable, glitches the node, boots the Database, and shows a temporary notice that names the condition. Main damage or a breach alone does not reveal a hidden Database.

Run the simulation with `godot --headless -s res://src/tools/sim/sim_cli.gd -- --mode demo --bot heuristic --jobs 50 --seed 1`. Demo mode fixes Standard Issue and starting unlocks. Omitting the mode preserves historical rules. Keep demo and legacy output separate. The demo bot always Goes Deeper. The JSON includes route counts, Script counts and pulses that fired.

#### Route tuning pass (version 2, before Market progression)

Use `--policy safe` for Black Market / Ghost Relay / Ghost Relay, `--policy cache` for Cache / Cache / Ghost Relay or `--policy profit` for Black Market / Ghost Relay / Black Market. A lethal cache falls back to the first affordable route. Add `--balance original` to reproduce the first map rules. Older replay configs without a route version retain the original rules.

All three passes used seeds 1–50 for greedy and novice and 1–20 for heuristic. Each cell gives wins / Trace losses. Each bot continues at every fork. The intermediate pass only changed the route values. The last pass also raised Helix and AEGIS base Trace by 1 and 2 respectively.

| Bot | Policy | Original | Routes only | New |
|---|---|---|---|---|
| greedy | safe | 15 / 0 | 16 / 0 | 16 / 5 |
| greedy | cache | 7 / 1 | 13 / 1 | 13 / 12 |
| greedy | profit | 13 / 0 | 16 / 0 | 14 / 11 |
| novice | safe | 32 / 0 | 20 / 0 | 19 / 10 |
| novice | cache | 10 / 0 | 15 / 0 | 14 / 17 |
| novice | profit | 33 / 1 | 21 / 1 | 19 / 14 |
| heuristic | safe | 20 / 0 | 20 / 0 | 20 / 0 |
| heuristic | cache | 19 / 0 | 19 / 0 | 19 / 1 |
| heuristic | profit | 20 / 0 | 20 / 0 | 20 / 0 |

Across 1,080 simulated jobs the engine rejected zero commands. In the novice sample the safe versus cache win gap fell from 22 to 5 jobs. The strongest bot still won 59 of 60 jobs under the new rules. Test extraction before changing targets. The bots cannot measure willingness to bank or player frustration.

#### Historical benchmark

With the original three forks enabled, the same 50 seeds per bot produced these results. All 150 jobs completed with zero rejected commands. The heuristic bot breached 179 Databases. These bots always continue and never take the cache. Playtest whether the extra wallet and free cooling leave enough pressure to consider extraction, especially before AEGIS-9.

| Bot, seeds 1–50 with map | Reached AEGIS-9 | Won | Chain plays | Stream plays |
|---|---:|---:|---:|---:|
| Greedy | 30 | 15 | 212 | 133 |
| Novice | 44 | 32 | 220 | 161 |
| Heuristic | 50 | 49 | 32 | 77 |

The following benchmark predates the map.

| Bot, seeds 1–50 | Reached AEGIS-9 | Won | Chain plays | Stream plays |
|---|---:|---:|---:|---:|
| Greedy | 19 | 2 | 138 | 93 |
| Novice | 28 | 14 | 138 | 124 |
| Heuristic | 47 | 45 | 14 | 56 |

All 150 jobs completed without rejected commands. The heuristic model samples redraws and evaluates shop purchases. It took 146 Database breaches across 50 jobs. The greedy model always attacks Main and never discards. These policies differ in several ways, so the results cannot isolate the value of one mechanic. Test whether new players discover redraws and Database rewards before tuning targets. Bots always continue at relays and cannot measure voluntary extraction or session length.

Seed 10 exercises the six-Run Aurum Trust contract with Hardware and Trace. The scene test always Goes Deeper, visits the Market after Transaction Network, and checks the replay digest. The following older check uses the four-Run configuration with rig disabled. Seed 34 is a repeatable scene check on that older configuration.

### 18.2 First playtest

Check whether players can distinguish an ICE interrupt from a pulse and predict a breach from the signal alone. Recruit five players who know poker hands and five who rarely play deckbuilders. Let them play without coaching. Record the seed from Menu, time to first run, first Database attempt, first paid Scrape, first purchase, extraction depth and whether they start again. Ask what the last ICE did and when the payment took effect.

- If three players think Scrape cancels the current hit, show “Fired already · remove for later” on the payment buttons before adding more ICE.
- If most players never touch a Database, show the next card reward alongside the overflow preview. Do not inflate its score first.
- If nobody extracts, test a best-haul comparison at the relay. If everyone leaves after L1, show one market offer before the choice.
- If the opening feels too easy, measure second-server losses before raising 300. Section 19's bot runs are historical balance evidence and do not model voluntary extraction.
- Release gate for public promotion: complete a real boss attempt in an itch embed, check keyboard-only Scrape and replay after loss, verify audio credits and validate resizing in Firefox and Chromium.

### 18.3 Wider MVP backlog

| Area | In the MVP | Out (later) |
|---|---|---|
| Structure | 4 levels (3 normal + final boss), shop after levels 1 to 3, win/lose, meta Hideout | Levels 5 to 8, mid-bosses, endless mode, daily seed |
| Core | Full 8-step turn, 12 combinations, scoring pipeline, discards, Salvage, per-deck level-target percentage (6.1) | Combination upgrades |
| Tools | Headless balance simulator with 3 bots, content validator, golden replays (17.6) | Human-playtest telemetry |
| Cards | 52 regular cards, 10 catalogue special cards with fixed rank and suit, 3 starter decks | More catalogue cards, card editions, ways to add an effect to an existing card |
| Databases | 3 tiers, pick 1 of 3 or 4, Probe discovery (section 7) | Special Databases that give Daemons |
| ICE | 9 ICE types, 12 subroutines firing on commit, Scrape payment after subroutines, hidden Salvage cards | More ICE and subroutines |
| Daemons | 10, fixed 3 RAM | More Daemons, synergy sets, RAM purchase, boss and meta RAM (9.2) |
| Shop | Daemons, cards, Data Pack, Purge, Reroll | Hardware upgrades (RAM +1, +1 run, +1 discard, +1 hand size), interest |
| Meta | Rep currency, 10 unlocks, profile and checkpoint saves | Large unlock tree, stakes/difficulty |
| UI | Mouse, keyboard, controller; accessibility MVP list (4-color suits by default, juice toggles and presets); tutorial overlay in L1 | Rebind UI polish, screen reader |
| Art/Audio | **Demo:** flat 1280×720 UI chrome (`DemoPalette`, Space Grotesk + JetBrains Mono). **Parked:** staged pixel art in the 17-color palette / palette-pure post-process (`ui-art-direction.md`). One music track per act (2) | Display-resolution CRT (curvature, scanlines), generated key art and animated ICE idles, full soundtrack, animated cutscenes; un-parking pixel art direction |
| Platforms | Windows and Linux builds, Itch.io page | Steam page, achievements, cloud saves, macOS, web |

**Success criteria:**

1. A new player finishes Level 1 with no help in under 5 minutes and states the goal (reach the target) after one level.
2. A complete job (4 levels) takes 10 to 15 minutes.
3. In a 10-player playtest, at least 70% use all three actions (Main Server, Database, pay Scrape at the prompt) in their first job without being told to.
4. A competent player (5+ jobs) wins 45 to 60% of jobs (section 19; the competent sim bot wins 52.0% on Standard Issue, 46.9% on Monochrome and 52.5% on Courier, whose competent range is 40 to 60%).
5. Zero blockers: no softlock, deterministic replay of 100 seeded jobs, 60 fps on Steam Deck.

---

## 19. Balance targets and sim results

Results of the NETRUN headless simulator (17.6) after tuning pass 2 on the numbers in this document: seed 100000, all unlocks, 5,000 jobs per bot and deck (greedy bot 3,000 jobs, Standard Issue only), 0 rejected commands. "Competent" below means the heuristic bot; per-level clear rates are among jobs that reached the level. Standard Issue is the reference deck; Monochrome and Courier use their level-target percentage (6.1). Probe (section 7) and Level 1 always having 2 Databases shipped after this pass; the tables below are still the pass-2 record.

### 19.1 Targets and results

Standard Issue unless a deck is named.

| Metric | Target | Result | Status |
|---|---|---|---|
| Level 1 clear rate (new player) | 85 to 95% | 91.4% (novice) | pass |
| Job win rate, new player (first 3 jobs) | 15 to 25% (any deck: 10 to 30%) | Standard 18.1% (+-1.1); Monochrome 19.7%, Courier 16.0% | pass |
| Job win rate, competent player (10+ jobs) | **45 to 60%** for the 4-level MVP (binding; any deck: 40 to 60%) | Standard 52.0% (+-1.4); Monochrome 46.9%, Courier 52.5% | pass (Monochrome and Courier need their level-target percentage, 6.1) |
| Per-level clear rate (competent), guides | L1 95%, L2 90%, L3 80%, boss 65% | 98.8 / 85.1 / 84.2 / 73.4% (product 52.0%) | pass as guides: L2 5 points low, boss 8 high |
| Level length | 3 to 5 minutes. Job length: MVP 10 to 15 minutes; full game 25 to 35 minutes. | not measured (needs human playtests) | open |
| Unused runs on a cleared level | **Competent:** L1 and L2 up to 2.5, L3 and boss 0.5 to 1.5. **Novice guide:** boss 0.5 to 1. | Competent 2.32 / 1.73 / 1.38 / 1.06; novice boss 0.70 (novice 1.64 / 1.25 / 1.05 / 0.70) | pass |
| RAM full (3/3) at the boss | at least 80% of boss attempts | 95.4% (Monochrome 90.5%, Courier 99.1%) | pass |
| Every Daemon in final loadouts | at least 10% of final loadouts | Standard min 10.1% (Ghost Protocol); Monochrome Ghost Protocol 6.8%; Courier Laundromat 9.8% | pass on Standard Issue, **miss on two decks** (19.3 #3) |
| Daemon dominance | no Daemon in more than 70% of winning jobs | Standard max 61.3% (Overclock), Courier 65.7% (Overclock), **Monochrome Black Hat 75.6%** | pass on 2 of 3 decks (19.3 #2) |
| Special card dominance | no special card in more than 70% of winning decks | Standard max 45.5% (Bonus Packet); Courier's two starting specials are in 100% of its decks by construction | pass for catalogue picks |
| Rare special cards | at least one in about 20% of winning decks (30% needs new Rare catalogue cards, not in the MVP) | 24.8% (Monochrome 18.8%, Courier 26.0%) | pass (Monochrome 1 point under, accepted) |
| Scrape payment, Main Server ICE | paid at least once in levels with Main Server ICE: L3 about 50%, boss at least 15% | L3 45.3%, L4 17.0% (Monochrome 47.4% / 13.6%, Courier 37.4% / 14.0%) | pass (L3 within noise of 50%; Monochrome and Courier boss about 1 point under, accepted) |
| Scrape on the last run | fewer than 10% of payments | 0.0% (novice 11.8%) | pass (competent) |
| Cheapest ICE paid more than tier III | yes | Sentry (tier I) paid in 29.6% of the runs into it, tier II 13.8 to 23.4%, Black Ice 0.1% | pass |
| Subroutine pressure | ICE remove 15 to 35% of the Hand Score per run (L2: 5 to 15%, L3: 10 to 35%) | L2 10.1%, L3 12.3%, L4 18.3% | pass (L2 and L3 use their own bands) |
| 25% floor | triggers in under 5% of runs | at most 0.2% (Monochrome up to 0.6%, novice up to 1.3%) | pass |
| Database use | at least 1 Database breached in 70% of **reached levels** (L1 at least 55%) | Standard L1 59.9%, L2 85.3%, L3 84.6%, L4 72.9%; Courier 70.5 to 91.0%; **Monochrome 51.3 / 58.7 / 52.1% (L2 to L4)** | pass on Standard Issue and Courier, **miss on Monochrome** (19.3 #1) |
| Score distribution | highest Hand Score of a winning job at least 2x the median Hand Score (3x once post-MVP scaling content exists) | Standard 2.2x (p10 1.5x); Monochrome 2.7x, Courier 2.6x | pass |

Reading rules fixed by the sim: the job win range is binding and the per-level numbers are guides (95 x 90 x 80 x 65 is only 44.5%, below the 45% floor of the same table); the Database target is read per reached level, not per whole job; the 98% L1 reference of the first prototype needs discards (6.1).

### 19.2 Final stats

**Job win and per-level clear rate by deck and bot** (tuning pass 2; pass 1 was 48.8% competent and 19.2% novice on Standard Issue):

| Deck (level-target %) | Bot | Job win | L1 | L2 | L3 | L4 (boss) |
|---|---|---|---|---|---|---|
| Standard Issue (100) | competent | **52.0%** | 98.8% | 85.1% | 84.2% | 73.4% |
| Standard Issue (100) | novice | **18.1%** | 91.4% | 65.7% | 65.9% | 45.8% |
| Standard Issue (100) | greedy | 0.4% | 51.1% | 30.5% | 24.6% | 9.6% |
| Monochrome (175) | competent | **46.9%** | 100.0% | 96.2% | 81.2% | 60.0% |
| Monochrome (175) | novice | **19.7%** | 99.7% | 74.2% | 67.4% | 39.6% |
| Courier (155) | competent | **52.5%** | 99.0% | 92.1% | 85.5% | 67.4% |
| Courier (155) | novice | **16.0%** | 96.7% | 72.4% | 66.0% | 34.6% |

The greedy bot is a floor (no discards, no ICE reading, no shop skill).

**Unused runs on a cleared level** (L1 / L2 / L3 / L4):

| Deck | Competent | Novice | Greedy |
|---|---|---|---|
| Standard Issue | 2.32 / 1.73 / 1.38 / 1.06 | 1.64 / 1.25 / 1.05 / 0.70 | 1.48 / 1.11 / 0.87 / 0.27 |
| Monochrome | 1.56 / 1.41 / 1.08 / 0.76 | 1.53 / 1.41 / 0.96 / 0.68 | n/a |
| Courier | 1.90 / 1.68 / 1.35 / 0.97 | 1.59 / 1.12 / 0.84 / 0.42 | n/a |

The Courier novice boss figure (0.42) is just under the 0.5 novice guide: a new player clearing the Courier boss does it on the last run, which is on the tight side of the guide. The score-to-target and Hand Score percentile tables of pass 1 were not re-reported for pass 2; re-run the sim to regenerate them.

**Daemons, competent bot** (share of all final loadouts / share of winning jobs, %):

| Daemon | Standard Issue | Monochrome | Courier |
|---|---|---|---|
| Overclock | 43.1 / 61.3 | 43.5 / 58.5 | 48.9 / 65.7 |
| Cache Line | 44.4 / 58.7 | 43.4 / 53.0 | 45.1 / 50.5 |
| Duo | 42.3 / 59.5 | 29.8 / 29.1 | 46.1 / 61.1 |
| Black Hat | 33.4 / 43.6 | 50.0 / **75.6** | 31.0 / 34.1 |
| Overdrive | 33.3 / 47.0 | 26.8 / 43.3 | 40.3 / 60.1 |
| Crowbar | 11.7 / 4.7 | 18.1 / 9.4 | 15.9 / 4.2 |
| Backdoor | 11.3 / 5.7 | 17.7 / 8.9 | 15.1 / 5.3 |
| Spillway | 10.8 / 7.7 | 17.4 / 11.7 | 14.4 / 8.3 |
| Laundromat | 10.3 / 0.4 | 10.6 / 1.7 | **9.8** / 0.0 |
| Ghost Protocol | 10.1 / 9.7 | **6.8** / 5.3 | 12.9 / 10.5 |

**Other metrics by deck, competent bot:**

| Metric | Standard Issue | Monochrome | Courier |
|---|---|---|---|
| RAM full at the boss | 95.4% | 90.5% | 99.1% |
| Rare special in winning decks | 24.8% | 18.8% | 26.0% |
| Peak / median Hand Score | 2.2x (p10 1.5x) | 2.7x | 2.6x |
| ICE pressure L2 / L3 / L4 | 10.1 / 12.3 / 18.3% | 5.7 / 11.6 / 18.2% | 7.5 / 10.0 / 17.7% |
| Levels with at least 1 breach | L1 59.9, L2 85.3, L3 84.6, L4 72.9% | L2 51.3, L3 58.7, L4 52.1% | L2 91.0, L3 80.6, L4 70.5% |
| Main Server ICE levels with Scrape paid (L3 / L4) | 45.3 / 17.0% | 47.4 / 13.6% | 37.4 / 14.0% |
| 25% floor (share of runs) | 0.0 / 0.1 / 0.2% (L2 / L3 / L4) | up to 0.6% | not reported |

- **Special cards in winning decks (Standard Issue):** Bonus Packet 45.5%, Surge Chip 30.6%, Recycler 30.5%, Breaker 28.9%, Payload 27.9%, Lockpick 27.7%, Shielded Chip 17.9%, Glass Cannon 13.4%, Chameleon 13.0%, Wide Net 11.4%.
- **ICE and Scrape (Standard Issue):** Scrape payments as a share of the runs into the ICE: Sentry 29.6%, Barrier 23.4%, Leech 14.0%, Scrambler 13.8%, Tripwire 3.5%, Black Ice 0.1%. Payments on the last run: 0.0% (novice 11.8%).
- **Win rate when owned** (a pass 1 statistic, biased because struggling builds buy the weak Daemons) is no longer tracked; loadout and winning-job shares are used instead.

### 19.3 Tuning decisions and remaining misses

**Resolved by the tuning passes** (the former backlog items and the former open questions Q1 to Q3 and Q5 to Q7):

| Former item | Decision taken | Result |
|---|---|---|
| Unused runs 2.32 / 1.81 / 1.35 / 1.04 vs 0.5 to 1 (Q1) | **Adjust the target:** competent L1 and L2 up to 2.5, L3 and boss 0.5 to 1.5; novice boss guide 0.5 to 1. No target was moved for it: the unused runs follow from clearing L1 in 1.7 of 4 runs. | pass (19.1) |
| Peak / median Hand Score 2.2x vs 3x (Q2) | **MVP target is 2x**; 3x returns once scaling content exists (x Mult Daemons and cards, combination upgrades, Straight Line from post-MVP). 3x was not chased. | pass at 2.2x |
| Dead Daemons (Q3) | Laundromat +5, Ghost Protocol first 3 subroutines at price 10, Crowbar and Backdoor -40%, Spillway x2.6 (19.4); target is every Daemon in at least 10% of final loadouts. These are the smallest values that put all ten at 10% or more on Standard Issue. | pass on Standard Issue |
| Low L2 ICE pressure (L2 3.9%) | L2 Main Server now carries 1 tier I ICE (10.2); the L2 band is 5 to 15% (the fallback recommended earlier). | 10.1%, pass |
| L1 Database use 59.9% vs 70% | **Accepted:** the 70% rule applies to L2 to L4, L1 needs at least 55%. | pass |
| Monochrome and Courier not balanced (Q4, first part) | Per-deck level-target percentage 175 / 155 (6.1). | Both decks inside the 40 to 60% competent band |
| Boss Scrape payment L4 17.0% vs 50% (Q5) | **Keep the design, lower the target:** the boss target is "Scrape paid at least once in at least 15% of boss levels with Main Server ICE" (L3 stays about 50%, its 45.3% is within noise). Black Ice at 10% instead of 14% gave 17% as well, an L4 target of 1,550 changed nothing, and no boss redesign is made. Re-check in human playtests. | 17.0%, pass (Monochrome 13.6% and Courier 14.0% are about 1 point under, accepted) |
| L3 ICE pressure 12.3% vs 15 to 35% (Q6) | **Accept a 10 to 35% band for L3** (L2 has its own 5 to 15% band). No new L3 Main Server ICE; shifting the L3 ICE mix toward tier II did not change the pressure anyway. | 12.3%, pass |
| Rare card share 24.8% vs about 30% (Q7) | **No new Rare catalogue cards in the MVP** (the catalogue stays at 10); target lowered to about 20% of winning decks. The 30% share and the 3x peak target wait for post-MVP content (more Rare and x Mult cards). | 24.8% (Courier 26.0%, Monochrome 18.8% about 1 point under, accepted), pass |

**Remaining misses** (three deck-specific items, all part of open question Q4). None blocks the MVP slice (every job win target passes on every deck). They are the first items for human playtests. All changes are data (19.5).

| # | Miss | Cause | Recommended path |
|---|---|---|---|
| 1 | **Monochrome Database use** 51 to 59% vs 70% | A flush deck scores enough on most hands that cracking a Database is rarely needed; Databases are for thinning and finding cards. | **Accept as deck identity** and set the Database use target per deck: 70% on Standard Issue and Courier, 50% on Monochrome. |
| 2 | **Black Hat in 75.6% of winning Monochrome jobs** (cap 70%) | Monochrome is 50% Spades, so Black Hat (+2 Mult per scoring ♠) is its best Daemon. It holds on Standard Issue (max 61.3% for Overclock) and Courier (65.7%). | **Accept for the MVP** (a deck-defining Daemon in a deck built around it) and add the already planned suit variants of Black Hat after the MVP (9.1, post-MVP), starting with ♦, which gives Monochrome two choices and dilutes Black Hat. Do not nerf Black Hat numbers: it is 43.6% of winning jobs on Standard Issue. |
| 3 | **Ghost Protocol 6.8% of Monochrome loadouts, Laundromat 9.8% of Courier loadouts** (target 10%) | Monochrome plays little ICE (L2 pressure 5.7%), so ignoring subroutines is worth little; Courier starts with 10 Creds, so income matters less. Both are within 1 to 3 points. | **Accept; the 10% rule applies to Standard Issue**, 5% on the other decks. Do not add per-deck Daemon numbers. |

### 19.4 Numbers changed after the first sim

Everything not listed here is as first specified. Original values and pass 1 values are kept for traceability.

| Item | First value | After pass 1 | Now (pass 2) | Reason |
|---|---|---|---|---|
| L2 / L3 / L4 target | 600 / 1,100 / 2,000 | 520 / 950 / 1,500 | unchanged | Competent job win was 38.9% (boss clear 49%). Not a single factor: L2 and L3 are about 0.87 of the original, only L4 is 0.75. |
| Level-target % (Standard Issue / Monochrome / Courier) | n/a | n/a | 100 / 175 / 155 | Monochrome won 88 to 91% and Courier 77 to 95% at 100%, whatever the card list. New rule, 6.1. |
| Level 2 Main Server ICE | none | none | 1 tier I | L2 ICE pressure 4.0% to 10.1%. |
| DB tier II rarity weights C/U/R | 60/32/8 | 55/34/11 | unchanged | Make a breach worth more. |
| DB tier III rarity weights | 50/35/15 | 42/38/20 | unchanged | Same, and Rare card share. |
| Barrier / Scrambler / Leech Scrape % | 14 / 14 / 13 | 9 / 9 / 8 | unchanged | Scrape paid in 24% of L3 Main Server ICE levels; now 45 to 50%. |
| Black Ice Scrape % | 24 | 14 | unchanged | Paid in 6% of boss levels; now about 17%, still low (10% gave the same). |
| Overclock price | 6 | 7 | unchanged | In 89% of winning jobs (Cache Line 94%); now 61.3%. |
| Crowbar Scrape discount | -25% | -35% | **-40%** | Dead, then under 10% of loadouts once Laundromat and Ghost Protocol were bought; now 11.7%. |
| Backdoor defense discount | -20% | -30% | **-40%** | Same; now 11.3%. |
| Spillway overflow | x1.5 | x2 | **x2.6** | Same; now 10.8%. |
| Laundromat Creds per level | +3 | +4 | **+5** | Was in 2.1% of final loadouts; now 10.3% (still marginal by design). |
| Overdrive price / multiplier | 13 / x1.5 | 11 / x1.75 | unchanged | Dead at the first values; now in 47.0% of winning jobs. |
| Ghost Protocol price / effect | 13 / first 1 subroutine | 11 / first 2 subroutines | **10 / first 3 subroutines** | Three subroutines alone did not move its loadout share (3 to 5%); with one Cred off the price and the improved bot valuation it is 10.1%. |
| Daemon shop rarity C/U/R | 70/25/5 | 40/40/20 | unchanged | At 5% Rare Daemons were almost never offered. |
| Shop card rarity C/U/R | 60/32/8 | 45/35/20 | unchanged | Same, for Rare special cards. |
| Level 5 to 8 targets | 3,400 / 5,500 / 8,500 / 13,000 | 2,550 / 4,150 / 6,400 / 9,750 | unchanged | Rescaled by 0.75, not simulated. |

Tried and not kept: Black Ice Scrape 14 to 10% (boss payment 17% either way), shifting the L3 ICE mix toward tier II (no change in L3 pressure), L4 target 1,550 (no change). Sim-side only (not rules): the competent bot's Daemon valuation was reworked (guarded Main Server weighted by level, Laundromat valued by useful payouts left), which is why loadout shares are comparable within pass 2 only.

### 19.5 Tuning knobs and process

**Tuning knobs (all data):** combination table, level target table and the per-deck level-target percentage, runs/discards/hand size, DB defense percentages, ICE Scrape percentages and subroutine numbers, Daemon numbers, catalogue card ranks, suits and effect numbers, RAM amount, Salvage chances and hint level, shop prices and income, Rep rewards and unlock costs, rarity weights.

**Process:** the headless simulator (17.6) gives repeatable first-pass numbers (`tools/sweep.sh` evaluates a variant without editing files); real calibration needs human playtests. Known limits: the bots are not humans (the competent bot plays around ICE and values Daemons by sampled hands; the novice bot is a rough model of a new player), every unlock is on in the final runs, and the level-target percentages of Monochrome and Courier are fitted to a competent-bot win rate of 40 to 60%, which is a first estimate until human playtests exist.

---

## 20. Open questions

The art direction questions (palette, 4-color suits, CRT out of the MVP, 2x cards on Shop and Reward, fonts, generator budget and key handling) are all resolved and live in section 15 and `ui-art-direction.md`. One open item remains, the residue of the former Q4. Everything else is resolved: the former Q1 to Q3 (unused-runs target, scaling content, dead Daemons) and Q5 to Q7 (boss Scrape target of 15% with no boss redesign, L3 ICE pressure band of 10 to 35%, no new Rare catalogue cards in the MVP) by the decisions in 19.3, and the first part of Q4 (balancing Monochrome and Courier) by the level-target percentage (6.1).

| ID | Question | Recommended default |
|---|---|---|
| Q4 | Are the three deck-specific misses (Monochrome: Black Hat 75.6% of winning jobs, Database use 51 to 59%, Ghost Protocol 6.8% of loadouts; Courier: Laundromat 9.8%, 19.3 #1 to #3) accepted as deck identity, or fixed with deck-specific numbers? | Accept them for the MVP, use per-deck targets (Database use 50% on Monochrome, Daemon loadout share 5% off Standard Issue), add the Black Hat suit variants after the MVP, and re-check in human playtests. |

---

## 21. Glossary

| Term | Meaning |
|---|---|
| **Job** | A full attempt: a sequence of levels from the first level to the final boss. |
| **Level** | One Main Server with a target score, Databases and ICE. |
| **Run** | One play: a hand committed against a target. Also the verb "to run into" a target. A level allows a limited number of runs. |
| **Main Server** | The enemy of the level; has the target score (Balatro's blind). |
| **Target score** | The score needed on the Main Server to clear the level. |
| **Level-target percentage** | A per-deck number (Standard Issue 100, Monochrome 175, Courier 155) that scales every level target of the job, and with it Database defense, ICE Scrape Cost and the Kill Switch threshold (6.1). The target table in 6.1 is the Standard Issue table. |
| **Database (DB)** | A node with a defense value and data (new cards). It may start offline until Probe reveals it. |
| **Probe** | Database discovery: Databases beyond `start_discovered` start offline; one reveals after a Main Server Net Score greater than 0 or a breach. |
| **KESTREL** | The Runner handle used in the demo fiction and HUD. |
| **Defense** | The Net Score needed to breach a Database. |
| **Data** | The cards revealed when a Database is breached; pick 1. |
| **Overflow** | Net Score above a Database's defense; added to the Main Server score. |
| **ICE** | Intrusion Countermeasures Electronics: guard a target and fire subroutines. |
| **Subroutine** | An effect an ICE fires on commit, every run into its target, before the hand resolves (e.g. SHRED, SEVER). It cannot be avoided by paying. |
| **Scrape Cost** | The score paid, after the subroutines have resolved and the Hand Score is known, to destroy an ICE so it stops firing in later runs. Subtracted from the Hand Score; optional, all or nothing per ICE. |
| **Pay prompt** | The step 7 choice of which ICE to pay; skipped when a subroutine cancels the run. |
| **Salvage** | A card (rank, suit, maybe an effect) dropped by a destroyed ICE, hidden until then; usable in one hand, then it vanishes. |
| **Card** | A playing card: rank + suit, optionally with one effect. Every card has a rank and a suit. |
| **Special card** | A regular card plus an effect on top, with a fixed rank and suit per catalogue entry; it scores and combines exactly like the regular card with the same rank and suit. |
| **Catalogue** | The fixed list of cards (52 regular cards and the designed special cards) that shops, Databases, Data Packs and Salvage draw from. |
| **Effect** | An add-on carried by a card (e.g. "reveal 1 extra data card"); has a rarity and a price. |
| **Regular card** | A card with a rank and suit and no effect. |
| **Points / Mult** | The two numbers of a combination; Hand Score = Points x Mult. |
| **Hand Score** | Points x Mult after all modifiers. |
| **Net Score** | Hand Score minus paid Scrape Cost; what reaches the target. |
| **Daemon** | A persistent program (power-up) like a Balatro Joker. Uses 1 RAM while installed. |
| **RAM** | The player's Daemon capacity: N RAM = N installed Daemons (3 in the MVP). |
| **Hand** | The 8 cards in the player's hand. |
| **Discard** | A free action that swaps up to 5 hand cards; limited per level. |
| **Creds** | In-job currency, lost on defeat. |
| **Rep** | Meta currency, kept across jobs; unlocks pool items. |
| **Shop** | The screen between levels where Creds buy Daemons, cards, packs, Purge. |
| **Purge** | A shop service that removes a card from the deck. |
| **Checkpoint** | A save written at the start of every level and on entering the shop. |
| **Sim / competent bot** | The headless NETRUN simulator (17.6) and its heuristic bot, the reference for the competent-player targets; the novice bot stands in for a new player and the greedy bot is a floor. |
| **Reference hands** | The fixed hands (a Flush of 2 to 10, rotated over the 4 suits) used by the level generator to check that an ICE layout is survivable (10.2). |
| **Seed** | The integer that determines level generation, shuffles and drops; same seed and inputs reproduce a job. |
