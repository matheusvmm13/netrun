
### Bot `heuristic`: 500 jobs

- Job win rate: **89.2%** (95% CI +-2.7)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 1.76 | 4.24 | 1.18 - 1.56 - 2.29 | 186 / 418 / 808 / 1072 |
| L2 | 100.0% | 100.0% (500/500) | 2.55 | 3.45 | 1.05 - 1.22 - 1.59 | 315 / 675 / 1237 / 2233 |
| L3 | 100.0% | 98.8% (494/500) | 2.57 | 3.43 | 1.04 - 1.21 - 1.64 | 412 / 1327 / 2756 / 16200 |
| L4 | 98.8% | 90.3% (446/494) | 3.13 | 2.87 | 1.00 - 1.15 - 1.54 | 396 / 1782 / 3834 / 23287 |

Cumulative job win from per-level rates: 89.2%

**Extraction** (Payout = rewards from cleared Servers plus unspent Creds, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **89.2 ±2.7%** of Jobs (won 89.2 ±2.7%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 1.6 ±1.1%, out of Runs 9.2 ±2.5%, other 0.0 ±0.0%
- Average Payout secured: **70.70 ±2.22** over all Jobs, 79.26 over Jobs that secured one
- Creds per Job: 18.5 earned before the Market, 30.6 after it, 0.3 from selling Daemons, 21.4 spent; 33.5 unspent in a secured Payout
- Cleared L2 after going deeper, by Trace at the hub: 0-14 100.0% of 499, 15-29 100.0% of 1
- Cleared L3 after going deeper, by Trace at the hub: 0-14 100.0% of 32, 15-29 98.6% of 428, 30-44 100.0% of 39, 45-59 100.0% of 1
- Cleared L4 after going deeper, by Trace at the hub: 15-29 90.2% of 133, 30-44 92.0% of 288, 45-59 82.6% of 69, 60+ 100.0% of 4

**Growth**

- Best Hand Score on the Main Server (median): L1 567, L2 910, L3 1953, L4 2673, so L4 is **4.7x** L1
- Jobs with a hand of: 500+ in 100.0%, 1000+ in 99.8%, 2000+ in 92.8%
- Clears that took one Run: L1 24.2%, L2 4.4%, L3 15.2%, L4 8.5%
- Power a Main Server hand would lose without them: L1 23.9% Daemons, 0.0% upgrades (a protocol ran in 92.4% of hands, at x3 or more in 42.1%; a build of 2+ pieces behind 0.0%); L2 20.5% Daemons, 19.8% upgrades (a protocol ran in 89.9% of hands, at x3 or more in 44.1%; a build of 2+ pieces behind 33.8%); L3 40.7% Daemons, 41.3% upgrades (a protocol ran in 91.7% of hands, at x3 or more in 51.4%; a build of 2+ pieces behind 85.6%); L4 41.1% Daemons, 51.2% upgrades (a protocol ran in 89.8% of hands, at x3 or more in 51.3%; a build of 2+ pieces behind 96.0%)
- Script upgrades per Job: **2.99**. Winning Jobs that upgraded: Echo 0.2%, Double Echo 17.7%, Fork 3.8%, Pipeline 53.4%, Bandwidth 11.4%, Trinity 30.9%, Swarm 2.2%, Cascade 0.2%, Chain 3.1%, Stream 13.2%

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **10.9** over all Jobs, 10.9 over Jobs that reached the vault (100.0% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **76.6%** of Jobs
- Cards Purged at the Market: **0.12** per Job that reached it
- Held a special card or Daemon when the Market opened: **100.0%** of Jobs that reached it
- Offers taken: jack_in 100.0% of 500, clear 100.0% of 1494, database 100.0% of 1643
- Databases breached per Job: visible 3.16, encrypted 0.05, hidden 0.08

**Trace and Interrupts**

- Trace from Runs: L1 3.9 per Run, 6.8 per Server, L2 5.1 per Run, 12.9 per Server, L3 5.0 per Run, 13.0 per Server, L4 7.4 per Run, 25.1 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +0.3, Black Ice +1.1, Ghost -3.6, Kill Switch +0.0, Leech +0.3, Red timing +0.6, Scrambler +0.8, Security +0.7, Sentry +0.5, Server +62.4, Signal Filter -6.0, Tarpit +0.2, Tripwire +0.1, Wraith +0.2
- Interrupts per Job: 6.9 granted, 2.7 used on an ICE effect, 0.02 suppressed by ICE
- Security: L2 fired 0.6%, cancelled 95.0%, over before Run 3 4.4%; L3 fired 5.6%, cancelled 73.8%, over before Run 3 20.6%; L4 fired 16.4%, cancelled 71.1%, over before Run 3 12.6%
- ICE destroyed with Scrape per Job: 2.95

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 38.0% | 39.7% | 93.2% |
| cache_line | 10.6% | 10.5% | 88.7% |
| duo | 63.6% | 63.9% | 89.6% |
| black_hat | 22.8% | 22.6% | 88.6% |
| crowbar | 15.4% | 14.8% | 85.7% |
| backdoor | 13.8% | 11.4% | 73.9% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 55.6% | 57.6% | 92.4% |
| ghost_protocol | 3.6% | 2.9% | 72.2% |
| packet_train | 43.6% | 43.7% | 89.4% |
| splitter | 25.6% | 25.3% | 88.3% |

RAM at the boss (installed Daemons when L4 starts): 2x: 8.3%, 3x: 91.7%  -> RAM full (3/3) in **91.7%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 76.5% | 89.5% |
| recycler | 1.6% | 87.5% |
| lockpick | 35.0% | 90.7% |
| payload | 11.9% | 89.8% |
| shielded_chip | 8.1% | 92.3% |
| breaker | 40.8% | 89.7% |
| wide_net | 2.9% | 76.5% |
| surge_chip | 46.4% | 88.1% |
| chameleon | 15.9% | 91.0% |
| glass_cannon | 11.2% | 92.6% |

Winning decks with a Rare special card: 26.0%. Winning jobs: avg final deck size 21.5.
Highest Hand Score / median Hand Score in winning jobs: median 3.2x, p10 1.7x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 160 | 99 | 61.9% | 169 (100.0%) | 445 (98.0%) |
| sentry | 1 | 92 | 139 | 151.1% | 165 (100.0%) | 397 (98.5%) |
| tarpit | 1 | 206 | 49 | 23.8% | 166 (100.0%) | 431 (98.8%) |
| barrier | 2 | 166 | 281 | 169.3% | 328 (96.6%) | 446 (97.1%) |
| scrambler | 2 | 363 | 250 | 68.9% | 351 (92.6%) | 444 (95.5%) |
| leech | 2 | 174 | 276 | 158.6% | 315 (94.6%) | 447 (94.9%) |
| wraith | 3 | 65 | 2 | 3.1% | 0 (n/a) | 564 (93.6%) |
| kill_switch | 3 | 26 | 0 | 0.0% | 0 (n/a) | 310 (93.5%) |
| black_ice | 3 | 419 | 381 | 90.9% | 494 (90.3%) | 0 (n/a) |

Subroutines fired: DEGRADE 65 (10 broken), DRAIN 363 (71 broken), FEEDBACK 593 (158 broken), HUNT 92 (7 broken), LOCKOUT 206 (109 broken), PURGE 65 (32 broken), QUARANTINE 419 (180 broken), SCRAMBLE 363 (279 broken), SEVER 26 (9 broken), SHRED 326 (261 broken), SIPHON 174 (127 broken), SUIT_LOCK 166 (50 broken), THROTTLE 92 (81 broken); SEVER cancellations: 1

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 497 / 383 | 76.6% | n/a | n/a | n/a |
| L2 | 796 / 477 | 95.4% | -14.2% | 0.0% | 57.4% |
| L3 | 923 / 384 | 75.6% | -8.6% | 0.6% | 79.8% |
| L4 | 1260 / 422 | 82.0% | -2.8% | 0.0% | 88.7% |

Scrape payments: 1477 total (1472 on the Main Server, 5 on Databases); **0.7% on the last run**. Salvage: 645 drops, 214 played.
Rejected commands (must be 0): 0
