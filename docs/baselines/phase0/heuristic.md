Made by `tools/baseline.sh`: `MODE=demo BOT=heuristic JACK_OUT=never JOBS=500 SEED=100000 tools/run_sim.sh`.


### Bot `heuristic`: 500 jobs

- Job win rate: **81.0%** (95% CI +-3.4)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 1.70 | 4.30 | 1.05 - 1.28 - 1.59 | 102 / 304 / 385 / 721 |
| L2 | 100.0% | 100.0% (500/500) | 2.75 | 3.25 | 1.03 - 1.18 - 1.48 | 120 / 312 / 395 / 824 |
| L3 | 100.0% | 97.6% (488/500) | 3.03 | 2.97 | 1.01 - 1.14 - 1.47 | 147 / 400 / 798 / 2685 |
| L4 | 97.6% | 83.0% (405/488) | 3.12 | 2.88 | 0.95 - 1.11 - 1.40 | 140 / 392 / 864 / 3580 |

Cumulative job win from per-level rates: 81.0%

**Extraction** (Payout = Creds from cleared Servers, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **81.0 ±3.4%** of Jobs (won 81.0 ±3.4%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 15.2 ±3.1%, out of Runs 3.8 ±1.7%, other 0.0 ±0.0%
- Average Payout secured: **28.24 ±1.22** over all Jobs, 34.86 over Jobs that secured one

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 26.0% | 31.9% | 99.2% |
| cache_line | 21.6% | 24.0% | 89.8% |
| duo | 26.4% | 32.6% | 100.0% |
| black_hat | 24.2% | 28.6% | 95.9% |
| crowbar | 27.6% | 22.5% | 65.9% |
| backdoor | 29.6% | 25.7% | 70.3% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 0.0% | 0.0% | n/a |
| ghost_protocol | 0.0% | 0.0% | n/a |

RAM at the boss (installed Daemons when L4 starts): 0x: 1.0%, 1x: 41.4%, 2x: 57.6%  -> RAM full (3/3) in **0.0%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 33.3% | 77.1% |
| recycler | 14.3% | 76.3% |
| lockpick | 26.4% | 81.7% |
| payload | 19.3% | 76.5% |
| shielded_chip | 0.0% | n/a |
| breaker | 34.1% | 83.1% |
| wide_net | 0.0% | n/a |
| surge_chip | 42.5% | 83.5% |
| chameleon | 0.0% | n/a |
| glass_cannon | 0.0% | n/a |

Winning decks with a Rare special card: 0.0%. Winning jobs: avg final deck size 21.6.
Highest Hand Score / median Hand Score in winning jobs: median 2.3x, p10 1.5x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 202 | 71 | 35.1% | 169 (100.0%) | 444 (95.5%) |
| sentry | 1 | 174 | 83 | 47.7% | 165 (100.0%) | 395 (94.4%) |
| tarpit | 1 | 262 | 53 | 20.2% | 166 (100.0%) | 432 (96.3%) |
| barrier | 2 | 109 | 311 | 285.3% | 328 (92.4%) | 442 (93.4%) |
| scrambler | 2 | 347 | 272 | 78.4% | 349 (86.5%) | 443 (93.9%) |
| leech | 2 | 70 | 298 | 425.7% | 311 (92.6%) | 447 (90.4%) |
| wraith | 3 | 69 | 1 | 1.4% | 0 (n/a) | 560 (91.2%) |
| kill_switch | 3 | 40 | 0 | 0.0% | 0 (n/a) | 307 (89.9%) |
| black_ice | 3 | 216 | 412 | 190.7% | 488 (83.0%) | 0 (n/a) |

Subroutines fired: DEGRADE 69 (11 broken), DRAIN 347 (48 broken), FEEDBACK 286 (92 broken), LOCKOUT 262 (192 broken), PURGE 69 (43 broken), QUARANTINE 216 (125 broken), SCRAMBLE 347 (320 broken), SEVER 40 (26 broken), SHRED 311 (270 broken), SIPHON 70 (45 broken), SUIT_LOCK 109 (27 broken), THROTTLE 174 (159 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 506 / 342 | 68.4% | n/a | n/a | n/a |
| L2 | 879 / 496 | 99.2% | 0.0% | 0.0% | 41.0% |
| L3 | 1084 / 467 | 91.2% | 4.8% | 0.0% | 87.6% |
| L4 | 1212 / 460 | 92.2% | 6.3% | 0.0% | 95.9% |

Scrape payments: 1501 total (1496 on the Main Server, 5 on Databases); **0.7% on the last run**. Salvage: 679 drops, 334 played.
Rejected commands (must be 0): 0
