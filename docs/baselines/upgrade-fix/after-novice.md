
### Bot `novice`: 500 jobs

- Job win rate: **15.0%** (95% CI +-3.1)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 2.16 | 3.84 | 1.06 - 1.41 - 2.07 | 88 / 330 / 660 / 1072 |
| L2 | 100.0% | 93.8% (469/500) | 3.91 | 2.09 | 1.01 - 1.17 - 1.51 | 112 / 351 / 832 / 1575 |
| L3 | 93.8% | 71.2% (334/469) | 4.42 | 1.58 | 0.75 - 1.08 - 1.37 | 133 / 429 / 1267 / 3488 |
| L4 | 66.8% | 22.5% (75/334) | 4.39 | 1.61 | 0.37 - 0.76 - 1.15 | 168 / 489 / 1640 / 12960 |

Cumulative job win from per-level rates: 15.0%

**Extraction** (Payout = rewards from cleared Servers plus unspent Creds, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **15.0 ±3.1%** of Jobs (won 15.0 ±3.1%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 42.8 ±4.3%, out of Runs 42.2 ±4.3%, other 0.0 ±0.0%
- Average Payout secured: **10.81 ±2.27** over all Jobs, 72.08 over Jobs that secured one
- Creds per Job: 16.9 earned before the Market, 12.7 after it, 0.0 from selling Daemons, 16.8 spent; 30.8 unspent in a secured Payout
- Cleared L2 after going deeper, by Trace at the hub: 0-14 94.6% of 448, 15-29 86.5% of 52
- Cleared L3 after going deeper, by Trace at the hub: 0-14 87.5% of 16, 15-29 75.9% of 191, 30-44 66.2% of 210, 45-59 72.0% of 50, 60+ 0.0% of 2
- Cleared L4 after going deeper, by Trace at the hub: 15-29 72.7% of 11, 30-44 40.0% of 85, 45-59 20.4% of 157, 60+ 1.2% of 81

**Growth**

- Best Hand Score on the Main Server (median): L1 416, L2 630, L3 1029, L4 1360, so L4 is **3.3x** L1
- Jobs with a hand of: 500+ in 96.8%, 1000+ in 67.6%, 2000+ in 22.6%
- Clears that took one Run: L1 25.4%, L2 2.8%, L3 0.9%, L4 0.0%
- Power a Main Server hand would lose without them: L1 11.4% Daemons, 0.0% upgrades (a protocol ran in 83.8% of hands, at x3 or more in 45.7%; a build of 2+ pieces behind 0.0%); L2 14.0% Daemons, 13.3% upgrades (a protocol ran in 86.5% of hands, at x3 or more in 45.4%; a build of 2+ pieces behind 8.7%); L3 35.9% Daemons, 20.8% upgrades (a protocol ran in 84.3% of hands, at x3 or more in 52.6%; a build of 2+ pieces behind 39.8%); L4 42.4% Daemons, 31.3% upgrades (a protocol ran in 86.2% of hands, at x3 or more in 56.0%; a build of 2+ pieces behind 71.8%)
- Script upgrades per Job: **1.64**. Winning Jobs that upgraded: Echo 0.0%, Double Echo 1.3%, Fork 8.0%, Pipeline 66.7%, Bandwidth 2.7%, Trinity 45.3%, Swarm 1.3%, Chain 4.0%, Stream 12.0%

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **7.6** over all Jobs, 8.4 over Jobs that reached the vault (76.9% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **60.2%** of Jobs
- Cards Purged at the Market: **0.00** per Job that reached it
- Held a special card or Daemon when the Market opened: **99.4%** of Jobs that reached it
- Offers taken: jack_in 80.8% of 500, clear 79.4% of 1303, database 80.7% of 814
- Databases breached per Job: visible 1.36, encrypted 0.11, hidden 0.18

**Trace and Interrupts**

- Trace from Runs: L1 3.9 per Run, 8.5 per Server, L2 5.9 per Run, 23.7 per Server, L3 6.0 per Run, 29.4 per Server, L4 9.4 per Run, 46.9 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +1.8, Black Ice +4.9, Ghost -5.4, Leech +1.6, Red timing +3.2, Scrambler +1.9, Security +5.9, Sentry +1.9, Server +82.8, Signal Filter -7.9, Tarpit +0.2, Tripwire +0.2, Wraith +0.0, Kill Switch +0.0
- Interrupts per Job: 10.9 granted, 5.5 used on an ICE effect, 0.15 suppressed by ICE
- Security: L2 fired 53.4%, cancelled 37.6%, over before Run 3 9.0%; L3 fired 85.3%, cancelled 8.5%, over before Run 3 6.2%; L4 fired 95.2%, cancelled 3.3%, over before Run 3 1.5%
- ICE destroyed with Scrape per Job: 1.74

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 60.2% | 66.7% | 16.6% |
| cache_line | 4.2% | 1.3% | 4.8% |
| duo | 56.2% | 52.0% | 13.9% |
| black_hat | 4.8% | 5.3% | 16.7% |
| crowbar | 0.6% | 0.0% | 0.0% |
| backdoor | 1.0% | 0.0% | 0.0% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 61.0% | 86.7% | 21.3% |
| ghost_protocol | 0.2% | 0.0% | 0.0% |
| packet_train | 18.8% | 21.3% | 17.0% |
| splitter | 37.8% | 60.0% | 23.8% |

RAM at the boss (installed Daemons when L4 starts): 1x: 3.6%, 2x: 24.9%, 3x: 71.6%  -> RAM full (3/3) in **71.6%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 34.7% | 16.8% |
| recycler | 6.7% | 12.5% |
| lockpick | 14.7% | 16.9% |
| payload | 40.0% | 19.2% |
| shielded_chip | 13.3% | 23.3% |
| breaker | 21.3% | 22.2% |
| wide_net | 1.3% | 20.0% |
| surge_chip | 0.0% | 0.0% |
| chameleon | 1.3% | 14.3% |
| glass_cannon | 0.0% | 0.0% |

Winning decks with a Rare special card: 1.3%. Winning jobs: avg final deck size 19.7.
Highest Hand Score / median Hand Score in winning jobs: median 4.1x, p10 2.7x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 322 | 91 | 28.3% | 169 (94.1%) | 405 (78.5%) |
| sentry | 1 | 315 | 103 | 32.7% | 165 (91.5%) | 370 (78.4%) |
| tarpit | 1 | 273 | 102 | 37.4% | 166 (95.8%) | 388 (78.1%) |
| barrier | 2 | 674 | 173 | 25.7% | 259 (51.7%) | 382 (63.9%) |
| scrambler | 2 | 778 | 170 | 21.9% | 283 (47.3%) | 379 (67.0%) |
| leech | 2 | 687 | 173 | 25.2% | 261 (54.0%) | 389 (63.0%) |
| wraith | 3 | 2 | 0 | 0.0% | 0 (n/a) | 446 (49.6%) |
| kill_switch | 3 | 6 | 1 | 16.7% | 0 (n/a) | 253 (46.2%) |
| black_ice | 3 | 1467 | 55 | 3.7% | 334 (22.5%) | 0 (n/a) |

Subroutines fired: DEGRADE 2 (1 broken), DRAIN 778 (59 broken), FEEDBACK 2154 (138 broken), HUNT 315 (20 broken), LOCKOUT 273 (188 broken), PURGE 2 (1 broken), QUARANTINE 1467 (434 broken), SCRAMBLE 778 (525 broken), SHRED 996 (614 broken), SIPHON 687 (489 broken), SUIT_LOCK 674 (66 broken), THROTTLE 315 (226 broken), SEVER 6 (6 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 714 / 367 | 63.4% | n/a | n/a | n/a |
| L2 | 1671 / 347 | 63.2% | -2.7% | 0.0% | 59.0% |
| L3 | 2204 / 82 | 16.8% | 6.0% | 0.9% | 63.3% |
| L4 | 1604 / 56 | 7.8% | 10.4% | 0.7% | 65.3% |

Scrape payments: 868 total (864 on the Main Server, 4 on Databases); **4.6% on the last run**. Salvage: 505 drops, 340 played.
Rejected commands (must be 0): 0
