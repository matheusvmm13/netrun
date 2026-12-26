Made by `tools/baseline.sh`: `MODE=demo BOT=heuristic JACK_OUT=never JOBS=500 SEED=100000 tools/run_sim.sh`.


### Bot `heuristic`: 500 jobs

- Job win rate: **87.0%** (95% CI +-2.9)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 1.78 | 4.22 | 1.08 - 1.40 - 2.00 | 160 / 372 / 728 / 858 |
| L2 | 100.0% | 100.0% (500/500) | 2.71 | 3.29 | 1.03 - 1.16 - 1.52 | 265 / 594 / 1071 / 2030 |
| L3 | 100.0% | 98.2% (491/500) | 2.64 | 3.36 | 1.02 - 1.16 - 1.65 | 350 / 1232 / 2476 / 12960 |
| L4 | 98.2% | 88.6% (435/491) | 3.17 | 2.83 | 1.00 - 1.12 - 1.54 | 370 / 1561 / 3456 / 28260 |

Cumulative job win from per-level rates: 87.0%

**Extraction** (Payout = rewards from cleared Servers plus unspent Creds, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **87.0 ±2.9%** of Jobs (won 87.0 ±2.9%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 1.8 ±1.2%, out of Runs 11.2 ±2.8%, other 0.0 ±0.0%
- Average Payout secured: **68.86 ±2.39** over all Jobs, 79.15 over Jobs that secured one
- Creds per Job: 18.3 earned before the Market, 30.2 after it, 0.2 from selling Daemons, 21.2 spent; 33.6 unspent in a secured Payout
- Cleared L2 after going deeper, by Trace at the hub: 0-14 100.0% of 499, 15-29 100.0% of 1
- Cleared L3 after going deeper, by Trace at the hub: 0-14 100.0% of 29, 15-29 98.1% of 416, 30-44 100.0% of 54, 45-59 0.0% of 1
- Cleared L4 after going deeper, by Trace at the hub: 15-29 93.5% of 123, 30-44 89.3% of 309, 45-59 75.0% of 56, 60+ 66.7% of 3

**Growth**

- Best Hand Score on the Main Server (median): L1 512, L2 850, L3 1890, L4 2640, so L4 is **5.2x** L1
- Jobs with a hand of: 500+ in 100.0%, 1000+ in 99.6%, 2000+ in 85.4%
- Clears that took one Run: L1 23.4%, L2 5.8%, L3 17.1%, L4 8.0%
- Power a Main Server hand would lose without them: L1 23.5% Daemons, 0.0% upgrades (a protocol ran in 94.9% of hands, at x3 or more in 43.4%; a build of 2+ pieces behind 0.0%); L2 20.5% Daemons, 19.8% upgrades (a protocol ran in 90.9% of hands, at x3 or more in 44.8%; a build of 2+ pieces behind 32.9%); L3 40.3% Daemons, 43.5% upgrades (a protocol ran in 92.3% of hands, at x3 or more in 51.4%; a build of 2+ pieces behind 85.6%); L4 40.8% Daemons, 52.1% upgrades (a protocol ran in 91.1% of hands, at x3 or more in 50.3%; a build of 2+ pieces behind 94.9%)
- Script upgrades per Job: **3.12**. Winning Jobs that upgraded: Double Echo 17.7%, Fork 3.2%, Pipeline 53.3%, Bandwidth 11.3%, Trinity 30.3%, Swarm 2.1%, Chain 2.5%, Stream 12.6%

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **10.8** over all Jobs, 10.8 over Jobs that reached the vault (100.0% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **76.6%** of Jobs
- Cards Purged at the Market: **0.11** per Job that reached it
- Held a special card or Daemon when the Market opened: **100.0%** of Jobs that reached it
- Offers taken: jack_in 100.0% of 500, clear 100.0% of 1491, database 100.0% of 1600
- Databases breached per Job: visible 3.07, encrypted 0.04, hidden 0.08

**Trace and Interrupts**

- Trace from Runs: L1 3.8 per Run, 6.8 per Server, L2 5.0 per Run, 13.6 per Server, L3 4.8 per Run, 13.0 per Server, L4 7.3 per Run, 25.3 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +0.3, Black Ice +1.0, Ghost -3.8, Kill Switch +0.0, Leech +0.3, Scrambler +0.7, Security +0.6, Sentry +0.5, Server +64.2, Signal Filter -6.1, Tarpit +0.2, Tripwire +0.1, Wraith +0.2
- Interrupts per Job: 7.2 granted, 2.7 used on an ICE effect, 0.02 suppressed by ICE
- Security: L2 fired 0.6%, cancelled 92.4%, over before Run 3 7.0%; L3 fired 4.6%, cancelled 70.0%, over before Run 3 25.4%; L4 fired 16.3%, cancelled 69.5%, over before Run 3 14.3%
- ICE destroyed with Scrape per Job: 3.09

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 38.0% | 39.8% | 91.1% |
| cache_line | 10.6% | 10.6% | 86.8% |
| duo | 64.2% | 63.7% | 86.3% |
| black_hat | 23.2% | 22.3% | 83.6% |
| crowbar | 14.6% | 13.3% | 79.5% |
| backdoor | 13.0% | 12.2% | 81.5% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 56.0% | 60.7% | 94.3% |
| ghost_protocol | 3.4% | 2.8% | 70.6% |
| packet_train | 43.0% | 42.3% | 85.6% |
| splitter | 25.2% | 24.4% | 84.1% |

RAM at the boss (installed Daemons when L4 starts): 2x: 10.2%, 3x: 89.8%  -> RAM full (3/3) in **89.8%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 74.7% | 86.7% |
| recycler | 0.9% | 66.7% |
| lockpick | 35.6% | 90.6% |
| payload | 12.2% | 88.3% |
| shielded_chip | 8.0% | 89.7% |
| breaker | 40.9% | 87.3% |
| wide_net | 2.1% | 75.0% |
| surge_chip | 47.8% | 86.3% |
| chameleon | 14.9% | 84.4% |
| glass_cannon | 13.6% | 93.7% |

Winning decks with a Rare special card: 26.9%. Winning jobs: avg final deck size 21.5.
Highest Hand Score / median Hand Score in winning jobs: median 3.3x, p10 1.7x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 173 | 100 | 57.8% | 169 (100.0%) | 445 (97.3%) |
| sentry | 1 | 96 | 138 | 143.8% | 165 (100.0%) | 397 (97.0%) |
| tarpit | 1 | 224 | 57 | 25.4% | 166 (100.0%) | 429 (96.7%) |
| barrier | 2 | 177 | 287 | 162.1% | 326 (94.5%) | 445 (96.0%) |
| scrambler | 2 | 314 | 279 | 88.9% | 349 (92.6%) | 443 (93.9%) |
| leech | 2 | 156 | 291 | 186.5% | 316 (93.4%) | 444 (95.0%) |
| wraith | 3 | 62 | 3 | 4.8% | 0 (n/a) | 563 (93.4%) |
| kill_switch | 3 | 24 | 0 | 0.0% | 0 (n/a) | 310 (93.2%) |
| black_ice | 3 | 391 | 392 | 100.3% | 491 (88.6%) | 0 (n/a) |

Subroutines fired: DEGRADE 62 (7 broken), DRAIN 314 (56 broken), FEEDBACK 547 (166 broken), HUNT 96 (10 broken), LOCKOUT 224 (116 broken), PURGE 62 (27 broken), QUARANTINE 391 (194 broken), SCRAMBLE 314 (247 broken), SEVER 24 (9 broken), SHRED 350 (277 broken), SIPHON 156 (113 broken), SUIT_LOCK 177 (59 broken), THROTTLE 96 (85 broken); SEVER cancellations: 1

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 505 / 383 | 76.6% | n/a | n/a | n/a |
| L2 | 893 / 464 | 92.8% | 0.3% | 0.0% | 59.0% |
| L3 | 978 / 370 | 71.6% | 5.3% | 0.3% | 84.6% |
| L4 | 1304 / 406 | 80.4% | 8.7% | 0.0% | 93.5% |

Scrape payments: 1547 total (1539 on the Main Server, 8 on Databases); **1.4% on the last run**. Salvage: 695 drops, 240 played.
Rejected commands (must be 0): 0
