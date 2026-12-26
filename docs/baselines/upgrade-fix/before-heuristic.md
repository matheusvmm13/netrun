
### Bot `heuristic`: 500 jobs

- Job win rate: **88.8%** (95% CI +-2.8)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 1.76 | 4.24 | 1.18 - 1.56 - 2.29 | 186 / 418 / 808 / 1072 |
| L2 | 100.0% | 100.0% (500/500) | 2.55 | 3.45 | 1.05 - 1.22 - 1.59 | 315 / 675 / 1237 / 2233 |
| L3 | 100.0% | 98.6% (493/500) | 2.53 | 3.47 | 1.04 - 1.21 - 1.70 | 402 / 1356 / 2857 / 16200 |
| L4 | 98.6% | 90.1% (444/493) | 3.03 | 2.97 | 1.00 - 1.16 - 1.60 | 396 / 1831 / 3933 / 23287 |

Cumulative job win from per-level rates: 88.8%

**Extraction** (Payout = rewards from cleared Servers plus unspent Creds, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **88.8 ±2.8%** of Jobs (won 88.8 ±2.8%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 2.0 ±1.2%, out of Runs 9.2 ±2.5%, other 0.0 ±0.0%
- Average Payout secured: **70.72 ±2.27** over all Jobs, 79.64 over Jobs that secured one
- Creds per Job: 18.5 earned before the Market, 30.7 after it, 0.3 from selling Daemons, 21.4 spent; 33.7 unspent in a secured Payout
- Cleared L2 after going deeper, by Trace at the hub: 0-14 100.0% of 499, 15-29 100.0% of 1
- Cleared L3 after going deeper, by Trace at the hub: 0-14 100.0% of 32, 15-29 98.4% of 428, 30-44 100.0% of 39, 45-59 100.0% of 1
- Cleared L4 after going deeper, by Trace at the hub: 15-29 89.6% of 134, 30-44 92.8% of 290, 45-59 78.5% of 65, 60+ 100.0% of 4

**Growth**

- Best Hand Score on the Main Server (median): L1 567, L2 910, L3 1995, L4 2800, so L4 is **4.9x** L1
- Jobs with a hand of: 500+ in 100.0%, 1000+ in 99.8%, 2000+ in 93.6%
- Clears that took one Run: L1 24.2%, L2 4.4%, L3 16.6%, L4 9.5%
- Power a Main Server hand would lose without them: L1 23.9% Daemons, 0.0% upgrades (a protocol ran in 92.4% of hands, at x3 or more in 42.1%; a build of 2+ pieces behind 0.0%); L2 20.5% Daemons, 19.8% upgrades (a protocol ran in 89.9% of hands, at x3 or more in 44.1%; a build of 2+ pieces behind 33.8%); L3 40.6% Daemons, 41.6% upgrades (a protocol ran in 91.3% of hands, at x3 or more in 51.3%; a build of 2+ pieces behind 85.4%); L4 40.6% Daemons, 51.9% upgrades (a protocol ran in 90.3% of hands, at x3 or more in 51.1%; a build of 2+ pieces behind 95.7%)
- Script upgrades per Job: **3.14**. Winning Jobs that upgraded: Echo 0.2%, Double Echo 16.9%, Fork 3.8%, Pipeline 53.4%, Bandwidth 11.5%, Trinity 30.2%, Swarm 2.3%, Chain 2.9%, Stream 13.3%

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **10.9** over all Jobs, 10.9 over Jobs that reached the vault (100.0% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **76.6%** of Jobs
- Cards Purged at the Market: **0.12** per Job that reached it
- Held a special card or Daemon when the Market opened: **100.0%** of Jobs that reached it
- Offers taken: jack_in 100.0% of 500, clear 100.0% of 1493, database 100.0% of 1637
- Databases breached per Job: visible 3.16, encrypted 0.04, hidden 0.08

**Trace and Interrupts**

- Trace from Runs: L1 3.9 per Run, 6.8 per Server, L2 5.1 per Run, 12.9 per Server, L3 5.0 per Run, 12.8 per Server, L4 7.4 per Run, 24.6 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +0.3, Black Ice +1.2, Ghost -3.5, Kill Switch +0.0, Leech +0.3, Red timing +0.6, Scrambler +0.8, Security +0.6, Sentry +0.5, Server +61.5, Signal Filter -5.9, Tarpit +0.2, Tripwire +0.1, Wraith +0.2
- Interrupts per Job: 6.8 granted, 2.7 used on an ICE effect, 0.02 suppressed by ICE
- Security: L2 fired 0.6%, cancelled 95.0%, over before Run 3 4.4%; L3 fired 4.8%, cancelled 73.6%, over before Run 3 21.6%; L4 fired 14.8%, cancelled 71.0%, over before Run 3 14.2%
- ICE destroyed with Scrape per Job: 2.95

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 37.8% | 39.2% | 92.1% |
| cache_line | 10.6% | 10.6% | 88.7% |
| duo | 63.6% | 64.4% | 89.9% |
| black_hat | 22.8% | 22.5% | 87.7% |
| crowbar | 15.6% | 15.1% | 85.9% |
| backdoor | 13.8% | 11.9% | 76.8% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 55.8% | 57.4% | 91.4% |
| ghost_protocol | 3.8% | 3.4% | 78.9% |
| packet_train | 43.6% | 43.5% | 88.5% |
| splitter | 25.2% | 24.8% | 87.3% |

RAM at the boss (installed Daemons when L4 starts): 2x: 8.3%, 3x: 91.7%  -> RAM full (3/3) in **91.7%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 76.8% | 89.0% |
| recycler | 1.4% | 85.7% |
| lockpick | 35.8% | 90.9% |
| payload | 11.9% | 88.3% |
| shielded_chip | 8.1% | 92.3% |
| breaker | 41.0% | 89.7% |
| wide_net | 2.7% | 70.6% |
| surge_chip | 47.3% | 87.9% |
| chameleon | 16.2% | 91.1% |
| glass_cannon | 11.7% | 91.2% |

Winning decks with a Rare special card: 26.4%. Winning jobs: avg final deck size 21.6.
Highest Hand Score / median Hand Score in winning jobs: median 3.3x, p10 1.7x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 161 | 99 | 61.5% | 169 (100.0%) | 445 (98.0%) |
| sentry | 1 | 92 | 139 | 151.1% | 165 (100.0%) | 397 (98.7%) |
| tarpit | 1 | 207 | 49 | 23.7% | 166 (100.0%) | 431 (98.4%) |
| barrier | 2 | 165 | 277 | 167.9% | 327 (96.3%) | 446 (96.9%) |
| scrambler | 2 | 365 | 251 | 68.8% | 351 (92.0%) | 443 (95.3%) |
| leech | 2 | 169 | 278 | 164.5% | 315 (94.9%) | 446 (94.6%) |
| wraith | 3 | 62 | 3 | 4.8% | 0 (n/a) | 563 (93.6%) |
| kill_switch | 3 | 27 | 0 | 0.0% | 0 (n/a) | 310 (93.5%) |
| black_ice | 3 | 428 | 377 | 88.1% | 493 (90.1%) | 0 (n/a) |

Subroutines fired: DEGRADE 62 (9 broken), DRAIN 365 (69 broken), FEEDBACK 597 (153 broken), HUNT 92 (7 broken), LOCKOUT 207 (110 broken), PURGE 62 (31 broken), QUARANTINE 428 (179 broken), SCRAMBLE 365 (280 broken), SEVER 27 (9 broken), SHRED 326 (257 broken), SIPHON 169 (122 broken), SUIT_LOCK 165 (53 broken), THROTTLE 92 (80 broken); SEVER cancellations: 1

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 497 / 383 | 76.6% | n/a | n/a | n/a |
| L2 | 796 / 477 | 95.4% | -14.2% | 0.0% | 57.4% |
| L3 | 907 / 383 | 75.2% | -8.4% | 0.6% | 79.8% |
| L4 | 1223 / 416 | 81.3% | -2.8% | 0.0% | 88.2% |

Scrape payments: 1473 total (1467 on the Main Server, 6 on Databases); **0.7% on the last run**. Salvage: 651 drops, 207 played.
Rejected commands (must be 0): 0
