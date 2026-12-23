
### Bot `heuristic`: 500 jobs

- Job win rate: **85.4%** (95% CI +-3.1)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 2.02 | 3.98 | 1.04 - 1.30 - 1.76 | 132 / 330 / 560 / 890 |
| L2 | 100.0% | 99.6% (498/500) | 2.88 | 3.12 | 1.03 - 1.20 - 1.58 | 138 / 354 / 712 / 3043 |
| L3 | 99.6% | 97.6% (486/498) | 3.03 | 2.97 | 1.01 - 1.14 - 1.55 | 245 / 588 / 1236 / 4117 |
| L4 | 97.2% | 87.9% (427/486) | 2.78 | 3.22 | 1.00 - 1.15 - 1.93 | 294 / 672 / 1536 / 5684 |

Cumulative job win from per-level rates: 85.4%

**Extraction** (Payout = Creds from cleared Servers, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **85.4 ±3.1%** of Jobs (won 85.4 ±3.1%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 11.2 ±2.8%, out of Runs 3.4 ±1.6%, other 0.0 ±0.0%
- Average Payout secured: **29.65 ±1.11** over all Jobs, 34.72 over Jobs that secured one

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **10.2** over all Jobs, 10.3 over Jobs that reached the vault (100.0% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **87.4%** of Jobs
- Held a special card or Daemon when the Market opened: **100.0%** of Jobs that reached it
- Offers taken: jack_in 100.0% of 500, clear 100.0% of 1484, database 100.0% of 1838
- Databases breached per Job: visible 3.62, encrypted 0.02, hidden 0.04

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 43.6% | 47.5% | 93.1% |
| cache_line | 37.4% | 37.0% | 84.5% |
| duo | 44.0% | 49.4% | 95.9% |
| black_hat | 41.6% | 43.8% | 89.9% |
| crowbar | 38.0% | 35.6% | 80.0% |
| backdoor | 40.0% | 37.7% | 80.5% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 0.0% | 0.0% | n/a |
| ghost_protocol | 0.0% | 0.0% | n/a |

RAM at the boss (installed Daemons when L4 starts): 1x: 0.6%, 2x: 53.7%, 3x: 45.7%  -> RAM full (3/3) in **45.7%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 68.4% | 84.6% |
| recycler | 9.4% | 70.2% |
| lockpick | 48.7% | 88.9% |
| payload | 19.4% | 76.9% |
| shielded_chip | 0.0% | n/a |
| breaker | 85.9% | 88.9% |
| wide_net | 0.0% | n/a |
| surge_chip | 89.9% | 84.2% |
| chameleon | 0.0% | n/a |
| glass_cannon | 0.0% | n/a |

Winning decks with a Rare special card: 0.0%. Winning jobs: avg final deck size 24.8.
Highest Hand Score / median Hand Score in winning jobs: median 2.6x, p10 1.7x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 241 | 55 | 22.8% | 169 (100.0%) | 446 (97.1%) |
| sentry | 1 | 220 | 70 | 31.8% | 165 (98.8%) | 396 (97.7%) |
| tarpit | 1 | 310 | 33 | 10.6% | 166 (100.0%) | 433 (98.4%) |
| barrier | 2 | 145 | 285 | 196.6% | 326 (93.6%) | 442 (95.9%) |
| scrambler | 2 | 332 | 246 | 74.1% | 344 (89.8%) | 439 (95.2%) |
| leech | 2 | 98 | 285 | 290.8% | 314 (95.2%) | 440 (93.9%) |
| wraith | 3 | 59 | 0 | 0.0% | 0 (n/a) | 556 (91.2%) |
| kill_switch | 3 | 35 | 0 | 0.0% | 0 (n/a) | 308 (88.6%) |
| black_ice | 3 | 275 | 333 | 121.1% | 486 (87.9%) | 0 (n/a) |

Subroutines fired: DEGRADE 59 (17 broken), DRAIN 332 (78 broken), FEEDBACK 373 (244 broken), LOCKOUT 310 (250 broken), PURGE 59 (44 broken), QUARANTINE 275 (216 broken), SCRAMBLE 332 (314 broken), SEVER 35 (26 broken), SHRED 386 (352 broken), SIPHON 98 (84 broken), SUIT_LOCK 145 (75 broken), THROTTLE 220 (211 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 575 / 437 | 87.4% | n/a | n/a | n/a |
| L2 | 961 / 484 | 96.8% | 0.1% | 0.0% | 31.6% |
| L3 | 1069 / 476 | 94.0% | 3.1% | 0.0% | 76.1% |
| L4 | 1012 / 455 | 92.4% | 3.7% | 0.0% | 97.1% |

Scrape payments: 1307 total (1306 on the Main Server, 1 on Databases); **0.2% on the last run**. Salvage: 616 drops, 263 played.
Rejected commands (must be 0): 0
