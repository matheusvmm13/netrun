
### Bot `novice`: 500 jobs

- Job win rate: **17.4%** (95% CI +-3.3)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 2.16 | 3.84 | 1.06 - 1.41 - 2.07 | 88 / 330 / 660 / 1072 |
| L2 | 100.0% | 93.8% (469/500) | 3.91 | 2.09 | 1.01 - 1.17 - 1.51 | 112 / 351 / 832 / 1575 |
| L3 | 93.8% | 71.6% (336/469) | 4.40 | 1.60 | 0.75 - 1.08 - 1.38 | 133 / 431 / 1282 / 3488 |
| L4 | 67.2% | 25.9% (87/336) | 4.43 | 1.57 | 0.38 - 0.81 - 1.16 | 172 / 504 / 1752 / 12960 |

Cumulative job win from per-level rates: 17.4%

**Extraction** (Payout = rewards from cleared Servers plus unspent Creds, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **17.4 ±3.3%** of Jobs (won 17.4 ±3.3%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 41.6 ±4.3%, out of Runs 41.0 ±4.3%, other 0.0 ±0.0%
- Average Payout secured: **12.51 ±2.40** over all Jobs, 71.91 over Jobs that secured one
- Creds per Job: 16.9 earned before the Market, 13.1 after it, 0.0 from selling Daemons, 16.8 spent; 30.8 unspent in a secured Payout
- Cleared L2 after going deeper, by Trace at the hub: 0-14 94.6% of 448, 15-29 86.5% of 52
- Cleared L3 after going deeper, by Trace at the hub: 0-14 87.5% of 16, 15-29 76.4% of 191, 30-44 66.2% of 210, 45-59 74.0% of 50, 60+ 0.0% of 2
- Cleared L4 after going deeper, by Trace at the hub: 15-29 75.0% of 12, 30-44 41.2% of 85, 45-59 25.9% of 158, 60+ 2.5% of 81

**Growth**

- Best Hand Score on the Main Server (median): L1 416, L2 630, L3 1032, L4 1395, so L4 is **3.4x** L1
- Jobs with a hand of: 500+ in 96.8%, 1000+ in 68.2%, 2000+ in 24.6%
- Clears that took one Run: L1 25.4%, L2 2.8%, L3 0.9%, L4 0.0%
- Power a Main Server hand would lose without them: L1 11.4% Daemons, 0.0% upgrades (a protocol ran in 83.8% of hands, at x3 or more in 45.7%; a build of 2+ pieces behind 0.0%); L2 14.0% Daemons, 13.3% upgrades (a protocol ran in 86.5% of hands, at x3 or more in 45.4%; a build of 2+ pieces behind 8.7%); L3 36.0% Daemons, 21.1% upgrades (a protocol ran in 84.4% of hands, at x3 or more in 52.6%; a build of 2+ pieces behind 39.5%); L4 42.4% Daemons, 32.3% upgrades (a protocol ran in 85.8% of hands, at x3 or more in 55.5%; a build of 2+ pieces behind 72.2%)
- Script upgrades per Job: **1.74**. Winning Jobs that upgraded: Echo 0.0%, Double Echo 3.4%, Fork 6.9%, Pipeline 69.0%, Bandwidth 2.3%, Trinity 39.1%, Swarm 1.1%, Chain 16.1%, Stream 10.3%

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **7.6** over all Jobs, 8.4 over Jobs that reached the vault (77.7% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **60.2%** of Jobs
- Cards Purged at the Market: **0.00** per Job that reached it
- Held a special card or Daemon when the Market opened: **99.4%** of Jobs that reached it
- Offers taken: jack_in 80.8% of 500, clear 79.2% of 1305, database 80.8% of 817
- Databases breached per Job: visible 1.36, encrypted 0.11, hidden 0.18

**Trace and Interrupts**

- Trace from Runs: L1 3.9 per Run, 8.5 per Server, L2 5.9 per Run, 23.7 per Server, L3 6.0 per Run, 29.4 per Server, L4 9.4 per Run, 46.5 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +1.8, Black Ice +4.8, Ghost -5.4, Leech +1.6, Red timing +3.2, Scrambler +1.9, Security +5.9, Sentry +1.9, Server +82.7, Signal Filter -7.9, Tarpit +0.2, Tripwire +0.2, Kill Switch +0.0, Wraith +0.0
- Interrupts per Job: 10.9 granted, 5.5 used on an ICE effect, 0.14 suppressed by ICE
- Security: L2 fired 53.4%, cancelled 37.6%, over before Run 3 9.0%; L3 fired 85.1%, cancelled 8.5%, over before Run 3 6.4%; L4 fired 94.6%, cancelled 3.6%, over before Run 3 1.8%
- ICE destroyed with Scrape per Job: 1.76

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 60.2% | 63.2% | 18.3% |
| cache_line | 4.2% | 1.1% | 4.8% |
| duo | 56.2% | 51.7% | 16.0% |
| black_hat | 4.8% | 3.4% | 12.5% |
| crowbar | 0.6% | 0.0% | 0.0% |
| backdoor | 1.0% | 0.0% | 0.0% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 61.0% | 87.4% | 24.9% |
| ghost_protocol | 0.2% | 0.0% | 0.0% |
| packet_train | 18.8% | 24.1% | 22.3% |
| splitter | 37.8% | 58.6% | 27.0% |

RAM at the boss (installed Daemons when L4 starts): 1x: 3.9%, 2x: 25.0%, 3x: 71.1%  -> RAM full (3/3) in **71.1%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 39.1% | 21.8% |
| recycler | 9.2% | 19.5% |
| lockpick | 14.9% | 19.4% |
| payload | 37.9% | 21.2% |
| shielded_chip | 12.6% | 25.0% |
| breaker | 19.5% | 23.6% |
| wide_net | 2.3% | 33.3% |
| surge_chip | 0.0% | 0.0% |
| chameleon | 1.1% | 12.5% |
| glass_cannon | 0.0% | 0.0% |

Winning decks with a Rare special card: 1.1%. Winning jobs: avg final deck size 19.8.
Highest Hand Score / median Hand Score in winning jobs: median 4.3x, p10 2.7x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 321 | 91 | 28.3% | 169 (94.1%) | 406 (78.8%) |
| sentry | 1 | 315 | 103 | 32.7% | 165 (91.5%) | 370 (78.9%) |
| tarpit | 1 | 273 | 102 | 37.4% | 166 (95.8%) | 389 (78.4%) |
| barrier | 2 | 679 | 175 | 25.8% | 261 (52.5%) | 384 (64.8%) |
| scrambler | 2 | 764 | 174 | 22.8% | 283 (48.8%) | 379 (67.8%) |
| leech | 2 | 679 | 176 | 25.9% | 261 (56.7%) | 390 (64.6%) |
| wraith | 3 | 1 | 0 | 0.0% | 0 (n/a) | 447 (51.5%) |
| kill_switch | 3 | 5 | 1 | 20.0% | 0 (n/a) | 253 (48.2%) |
| black_ice | 3 | 1467 | 58 | 4.0% | 336 (25.9%) | 0 (n/a) |

Subroutines fired: DRAIN 764 (58 broken), FEEDBACK 2146 (138 broken), HUNT 315 (20 broken), LOCKOUT 273 (188 broken), QUARANTINE 1467 (442 broken), SCRAMBLE 764 (517 broken), SHRED 1000 (621 broken), SIPHON 679 (485 broken), SUIT_LOCK 679 (67 broken), THROTTLE 315 (226 broken), SEVER 5 (5 broken), DEGRADE 1 (0 broken), PURGE 1 (0 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 714 / 367 | 63.4% | n/a | n/a | n/a |
| L2 | 1671 / 347 | 63.2% | -2.7% | 0.0% | 59.0% |
| L3 | 2194 / 83 | 17.1% | 6.0% | 0.9% | 63.3% |
| L4 | 1608 / 52 | 8.0% | 10.3% | 0.7% | 67.6% |

Scrape payments: 880 total (876 on the Main Server, 4 on Databases); **4.9% on the last run**. Salvage: 511 drops, 344 played.
Rejected commands (must be 0): 0
