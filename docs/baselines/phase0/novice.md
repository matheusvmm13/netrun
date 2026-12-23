Made by `tools/baseline.sh`: `MODE=demo BOT=novice JACK_OUT=never JOBS=500 SEED=100000 tools/run_sim.sh`.


### Bot `novice`: 500 jobs

- Job win rate: **29.4%** (95% CI +-4.0)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 2.11 | 3.89 | 1.05 - 1.31 - 1.89 | 75 / 189 / 365 / 445 |
| L2 | 100.0% | 98.0% (490/500) | 3.60 | 2.40 | 1.02 - 1.17 - 1.45 | 75 / 177 / 355 / 742 |
| L3 | 98.0% | 81.6% (400/490) | 4.17 | 1.83 | 0.84 - 1.09 - 1.39 | 75 / 231 / 518 / 1339 |
| L4 | 80.0% | 36.8% (147/400) | 3.69 | 2.31 | 0.45 - 0.99 - 1.26 | 75 / 238 / 546 / 1288 |

Cumulative job win from per-level rates: 29.4%

**Extraction** (Payout = Creds from cleared Servers, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **29.4 ±4.0%** of Jobs (won 29.4 ±4.0%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 50.0 ±4.4%, out of Runs 20.6 ±3.5%, other 0.0 ±0.0%
- Average Payout secured: **9.28 ±1.27** over all Jobs, 31.56 over Jobs that secured one

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 21.4% | 55.1% | 75.7% |
| cache_line | 16.6% | 17.0% | 30.1% |
| duo | 18.4% | 21.1% | 33.7% |
| black_hat | 16.4% | 26.5% | 47.6% |
| crowbar | 0.0% | 0.0% | n/a |
| backdoor | 0.0% | 0.0% | n/a |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 0.0% | 0.0% | n/a |
| ghost_protocol | 0.0% | 0.0% | n/a |

RAM at the boss (installed Daemons when L4 starts): 0x: 23.2%, 1x: 66.0%, 2x: 10.8%  -> RAM full (3/3) in **0.0%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 18.4% | 27.3% |
| recycler | 20.4% | 26.3% |
| lockpick | 17.0% | 32.1% |
| payload | 15.0% | 26.8% |
| shielded_chip | 0.0% | n/a |
| breaker | 25.2% | 37.4% |
| wide_net | 0.0% | n/a |
| surge_chip | 15.0% | 39.3% |
| chameleon | 0.0% | n/a |
| glass_cannon | 0.0% | n/a |

Winning decks with a Rare special card: 0.0%. Winning jobs: avg final deck size 20.2.
Highest Hand Score / median Hand Score in winning jobs: median 2.3x, p10 1.7x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 279 | 81 | 29.0% | 169 (98.2%) | 423 (83.2%) |
| sentry | 1 | 248 | 88 | 35.5% | 165 (98.2%) | 380 (80.0%) |
| tarpit | 1 | 263 | 83 | 31.6% | 166 (97.6%) | 407 (82.8%) |
| barrier | 2 | 591 | 185 | 31.3% | 291 (58.8%) | 416 (75.2%) |
| scrambler | 2 | 705 | 184 | 26.1% | 309 (60.2%) | 412 (76.9%) |
| leech | 2 | 535 | 185 | 34.6% | 290 (65.5%) | 420 (67.4%) |
| wraith | 3 | 1 | 0 | 0.0% | 0 (n/a) | 498 (61.8%) |
| kill_switch | 3 | 0 | 0 | n/a | 0 (n/a) | 275 (55.6%) |
| black_ice | 3 | 1279 | 91 | 7.1% | 400 (36.8%) | 0 (n/a) |

Subroutines fired: DRAIN 705 (68 broken), FEEDBACK 1814 (127 broken), LOCKOUT 263 (211 broken), QUARANTINE 1279 (438 broken), SCRAMBLE 705 (557 broken), SHRED 870 (686 broken), SIPHON 535 (432 broken), SUIT_LOCK 591 (72 broken), THROTTLE 248 (190 broken), DEGRADE 1 (0 broken), PURGE 1 (1 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 653 / 403 | 68.6% | n/a | n/a | n/a |
| L2 | 1360 / 464 | 83.4% | 2.4% | 0.0% | 50.4% |
| L3 | 1991 / 215 | 42.0% | 9.3% | 0.1% | 61.4% |
| L4 | 1474 / 184 | 40.2% | 14.1% | 0.1% | 63.2% |

Scrape payments: 897 total (896 on the Main Server, 1 on Databases); **2.3% on the last run**. Salvage: 497 drops, 362 played.
Rejected commands (must be 0): 0
