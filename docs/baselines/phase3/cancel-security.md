
### Bot `heuristic`: 500 jobs

- Job win rate: **89.8%** (95% CI +-2.7)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 2.03 | 3.97 | 1.05 - 1.26 - 1.74 | 132 / 324 / 545 / 890 |
| L2 | 100.0% | 99.4% (497/500) | 3.06 | 2.94 | 1.03 - 1.18 - 1.52 | 132 / 352 / 696 / 3043 |
| L3 | 99.4% | 97.4% (484/497) | 2.96 | 3.04 | 1.02 - 1.15 - 1.74 | 258 / 621 / 1290 / 5913 |
| L4 | 96.8% | 92.8% (449/484) | 3.17 | 2.83 | 1.01 - 1.16 - 1.73 | 245 / 624 / 1431 / 5913 |

Cumulative job win from per-level rates: 89.8%

**Extraction** (Payout = Creds from cleared Servers, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **89.8 ±2.7%** of Jobs (won 89.8 ±2.7%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 2.8 ±1.4%, out of Runs 7.4 ±2.3%, other 0.0 ±0.0%
- Average Payout secured: **30.56 ±0.96** over all Jobs, 34.03 over Jobs that secured one

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **10.0** over all Jobs, 10.1 over Jobs that reached the vault (99.6% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **87.4%** of Jobs
- Held a special card or Daemon when the Market opened: **100.0%** of Jobs that reached it
- Offers taken: jack_in 100.0% of 500, clear 100.0% of 1481, database 100.0% of 1737
- Databases breached per Job: visible 3.41, encrypted 0.02, hidden 0.05

**Trace and Interrupts**

- Trace from Runs: L1 4.0 per Run, 8.1 per Server, L2 5.2 per Run, 16.0 per Server, L3 5.3 per Run, 16.0 per Server, L4 7.4 per Run, 24.8 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +0.2, Black Ice +0.5, Kill Switch +0.0, Leech +0.1, Scrambler +0.6, Security +0.5, Sentry +0.5, Server +67.6, Signal Filter -6.3, Tarpit +0.2, Tripwire +0.1, Wraith +0.1
- Interrupts per Job: 8.5 granted, 3.1 used on an ICE effect, 0.02 suppressed by ICE
- Security: L2 fired 0.6%, cancelled 96.0%, over before Run 3 3.4%; L3 fired 6.8%, cancelled 79.5%, over before Run 3 13.7%; L4 fired 7.9%, cancelled 80.6%, over before Run 3 11.6%
- ICE destroyed with Scrape per Job: 2.99

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 43.8% | 47.4% | 97.3% |
| cache_line | 37.2% | 37.6% | 90.9% |
| duo | 42.8% | 46.1% | 96.7% |
| black_hat | 41.8% | 43.4% | 93.3% |
| crowbar | 36.2% | 35.2% | 87.3% |
| backdoor | 39.2% | 36.7% | 84.2% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 0.0% | 0.0% | n/a |
| ghost_protocol | 0.0% | 0.0% | n/a |

RAM at the boss (installed Daemons when L4 starts): 1x: 1.2%, 2x: 54.8%, 3x: 44.0%  -> RAM full (3/3) in **44.0%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 67.7% | 88.6% |
| recycler | 10.9% | 83.1% |
| lockpick | 47.7% | 91.5% |
| payload | 19.8% | 86.4% |
| shielded_chip | 0.0% | n/a |
| breaker | 84.9% | 92.5% |
| wide_net | 0.0% | n/a |
| surge_chip | 89.3% | 89.9% |
| chameleon | 0.0% | n/a |
| glass_cannon | 0.0% | n/a |

Winning decks with a Rare special card: 0.0%. Winning jobs: avg final deck size 24.6.
Highest Hand Score / median Hand Score in winning jobs: median 2.7x, p10 1.7x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 219 | 78 | 35.6% | 169 (98.8%) | 443 (97.5%) |
| sentry | 1 | 120 | 138 | 115.0% | 165 (100.0%) | 392 (98.2%) |
| tarpit | 1 | 320 | 46 | 14.4% | 166 (99.4%) | 427 (98.6%) |
| barrier | 2 | 105 | 291 | 277.1% | 321 (96.9%) | 444 (97.1%) |
| scrambler | 2 | 294 | 284 | 96.6% | 347 (91.6%) | 440 (95.5%) |
| leech | 2 | 85 | 292 | 343.5% | 313 (97.1%) | 444 (95.9%) |
| wraith | 3 | 60 | 1 | 1.7% | 0 (n/a) | 553 (94.4%) |
| kill_switch | 3 | 27 | 0 | 0.0% | 0 (n/a) | 308 (93.2%) |
| black_ice | 3 | 306 | 366 | 119.6% | 484 (92.8%) | 0 (n/a) |

Subroutines fired: DEGRADE 60 (15 broken), DRAIN 294 (54 broken), FEEDBACK 391 (189 broken), HUNT 120 (34 broken), LOCKOUT 320 (229 broken), PURGE 60 (39 broken), QUARANTINE 306 (205 broken), SCRAMBLE 294 (258 broken), SEVER 27 (14 broken), SHRED 324 (270 broken), SIPHON 85 (66 broken), SUIT_LOCK 105 (44 broken), THROTTLE 120 (115 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 579 / 437 | 87.4% | n/a | n/a | n/a |
| L2 | 1060 / 481 | 96.2% | 0.2% | 0.0% | 52.4% |
| L3 | 1078 / 432 | 83.1% | 3.9% | 0.0% | 83.1% |
| L4 | 1203 / 421 | 83.9% | 5.3% | 0.2% | 97.5% |

Scrape payments: 1496 total (1491 on the Main Server, 5 on Databases); **0.7% on the last run**. Salvage: 691 drops, 322 played.
Rejected commands (must be 0): 0
