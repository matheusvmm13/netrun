
### Bot `heuristic`: 500 jobs

- Job win rate: **79.8%** (95% CI +-3.5)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 1.70 | 4.30 | 1.05 - 1.28 - 1.59 | 102 / 304 / 385 / 721 |
| L2 | 100.0% | 100.0% (500/500) | 2.73 | 3.27 | 1.03 - 1.17 - 1.48 | 120 / 312 / 390 / 824 |
| L3 | 100.0% | 97.6% (488/500) | 3.01 | 2.99 | 1.01 - 1.13 - 1.46 | 134 / 396 / 790 / 2685 |
| L4 | 97.6% | 81.8% (399/488) | 3.09 | 2.91 | 0.92 - 1.10 - 1.41 | 132 / 395 / 864 / 3580 |

Cumulative job win from per-level rates: 79.8%

**Extraction** (Payout = Creds from cleared Servers, kept by Jacking Out or winning)

- Secured a Payout: **79.8%** of Jobs (won 79.8%, Jacked Out 0.0%)
- Jack Out layer: after L1 0.0%, after L2 0.0%, after L3 0.0%
- Lost the Payout: to Trace 16.6%, out of Runs 3.6%, other 0.0%
- Average Payout secured: **27.95** over all Jobs, 35.03 over Jobs that secured one

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 26.2% | 32.3% | 98.5% |
| cache_line | 21.6% | 23.6% | 87.0% |
| duo | 26.4% | 32.8% | 99.2% |
| black_hat | 24.2% | 29.3% | 96.7% |
| crowbar | 27.6% | 23.8% | 68.8% |
| backdoor | 29.8% | 24.6% | 65.8% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 0.0% | 0.0% | n/a |
| ghost_protocol | 0.0% | 0.0% | n/a |

RAM at the boss (installed Daemons when L4 starts): 0x: 1.0%, 1x: 41.2%, 2x: 57.8%  -> RAM full (3/3) in **0.0%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 33.1% | 75.4% |
| recycler | 13.8% | 73.3% |
| lockpick | 27.3% | 83.8% |
| payload | 20.1% | 76.9% |
| shielded_chip | 0.0% | n/a |
| breaker | 34.1% | 80.5% |
| wide_net | 0.0% | n/a |
| surge_chip | 43.6% | 82.5% |
| chameleon | 0.0% | n/a |
| glass_cannon | 0.0% | n/a |

Winning decks with a Rare special card: 0.0%. Winning jobs: avg final deck size 21.6.
Highest Hand Score / median Hand Score in winning jobs: median 2.3x, p10 1.5x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 228 | 58 | 25.4% | 169 (100.0%) | 443 (95.7%) |
| sentry | 1 | 219 | 55 | 25.1% | 165 (100.0%) | 395 (94.4%) |
| tarpit | 1 | 262 | 53 | 20.2% | 166 (100.0%) | 432 (96.1%) |
| barrier | 2 | 160 | 296 | 185.0% | 328 (91.8%) | 441 (94.3%) |
| scrambler | 2 | 426 | 254 | 59.6% | 348 (85.6%) | 443 (92.8%) |
| leech | 2 | 78 | 288 | 369.2% | 312 (92.3%) | 449 (89.3%) |
| wraith | 3 | 51 | 0 | 0.0% | 0 (n/a) | 560 (90.4%) |
| kill_switch | 3 | 34 | 0 | 0.0% | 0 (n/a) | 308 (88.3%) |
| black_ice | 3 | 274 | 386 | 140.9% | 488 (81.8%) | 0 (n/a) |

Subroutines fired: DEGRADE 51 (14 broken), DRAIN 426 (51 broken), FEEDBACK 352 (141 broken), LOCKOUT 262 (193 broken), PURGE 51 (34 broken), QUARANTINE 274 (159 broken), SCRAMBLE 426 (401 broken), SEVER 34 (22 broken), SHRED 388 (351 broken), SIPHON 78 (59 broken), SUIT_LOCK 160 (59 broken), THROTTLE 219 (212 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 506 / 342 | 68.4% | n/a | n/a | n/a |
| L2 | 871 / 496 | 99.2% | 0.0% | 0.0% | 33.2% |
| L3 | 1087 / 455 | 91.0% | 2.8% | 0.0% | 82.8% |
| L4 | 1199 / 460 | 94.3% | 4.9% | 0.0% | 94.3% |

Scrape payments: 1390 total (1390 on the Main Server, 0 on Databases); **0.9% on the last run**. Salvage: 637 drops, 292 played.
Rejected commands (must be 0): 0
