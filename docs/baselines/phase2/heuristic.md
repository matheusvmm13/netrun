
### Bot `heuristic`: 500 jobs

- Job win rate: **91.2%** (95% CI +-2.5)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 2.03 | 3.97 | 1.05 - 1.26 - 1.74 | 132 / 324 / 545 / 890 |
| L2 | 100.0% | 99.4% (497/500) | 2.89 | 3.11 | 1.03 - 1.18 - 1.54 | 132 / 352 / 702 / 3043 |
| L3 | 99.4% | 97.4% (484/497) | 3.06 | 2.94 | 1.02 - 1.16 - 1.60 | 240 / 588 / 1260 / 5913 |
| L4 | 96.8% | 94.2% (456/484) | 2.97 | 3.03 | 1.01 - 1.17 - 1.91 | 280 / 679 / 1485 / 5771 |

Cumulative job win from per-level rates: 91.2%

**Extraction** (Payout = Creds from cleared Servers, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **91.2 ±2.5%** of Jobs (won 91.2 ±2.5%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 4.4 ±1.8%, out of Runs 4.4 ±1.8%, other 0.0 ±0.0%
- Average Payout secured: **31.13 ±0.90** over all Jobs, 34.13 over Jobs that secured one

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **10.2** over all Jobs, 10.3 over Jobs that reached the vault (99.8% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **87.4%** of Jobs
- Held a special card or Daemon when the Market opened: **100.0%** of Jobs that reached it
- Offers taken: jack_in 100.0% of 500, clear 100.0% of 1481, database 100.0% of 1840
- Databases breached per Job: visible 3.61, encrypted 0.03, hidden 0.03

**Trace and Interrupts**

- Trace from Runs: L1 4.0 per Run, 8.1 per Server, L2 5.8 per Run, 17.0 per Server, L3 5.9 per Run, 18.4 per Server, L4 7.9 per Run, 24.5 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +0.2, Black Ice +0.4, Kill Switch +0.0, Leech +0.1, Scrambler +0.6, Security +5.6, Sentry +0.6, Server +65.4, Signal Filter -6.1, Tarpit +0.1, Tripwire +0.1, Wraith +0.1
- Interrupts per Job: 8.3 granted, 3.0 used on an ICE effect, 0.01 suppressed by ICE
- ICE destroyed with Scrape per Job: 2.94

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 43.8% | 47.4% | 98.6% |
| cache_line | 37.2% | 36.0% | 88.2% |
| duo | 43.0% | 46.3% | 98.1% |
| black_hat | 42.2% | 44.3% | 95.7% |
| crowbar | 37.2% | 35.7% | 87.6% |
| backdoor | 40.0% | 38.2% | 87.0% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 0.0% | 0.0% | n/a |
| ghost_protocol | 0.0% | 0.0% | n/a |

RAM at the boss (installed Daemons when L4 starts): 1x: 1.0%, 2x: 53.9%, 3x: 45.0%  -> RAM full (3/3) in **45.0%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 70.0% | 92.5% |
| recycler | 11.0% | 83.3% |
| lockpick | 47.8% | 93.6% |
| payload | 20.2% | 87.6% |
| shielded_chip | 0.0% | n/a |
| breaker | 85.7% | 94.7% |
| wide_net | 0.0% | n/a |
| surge_chip | 90.6% | 91.0% |
| chameleon | 0.0% | n/a |
| glass_cannon | 0.0% | n/a |

Winning decks with a Rare special card: 0.0%. Winning jobs: avg final deck size 24.8.
Highest Hand Score / median Hand Score in winning jobs: median 2.5x, p10 1.7x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 203 | 75 | 36.9% | 169 (99.4%) | 446 (97.1%) |
| sentry | 1 | 122 | 142 | 116.4% | 165 (99.4%) | 394 (98.0%) |
| tarpit | 1 | 290 | 47 | 16.2% | 166 (99.4%) | 428 (98.1%) |
| barrier | 2 | 118 | 297 | 251.7% | 328 (95.7%) | 443 (96.8%) |
| scrambler | 2 | 289 | 260 | 90.0% | 344 (95.1%) | 436 (97.7%) |
| leech | 2 | 81 | 288 | 355.6% | 309 (96.8%) | 443 (96.4%) |
| wraith | 3 | 64 | 0 | 0.0% | 0 (n/a) | 552 (95.8%) |
| kill_switch | 3 | 34 | 0 | 0.0% | 0 (n/a) | 306 (94.8%) |
| black_ice | 3 | 258 | 361 | 139.9% | 484 (94.2%) | 0 (n/a) |

Subroutines fired: DEGRADE 64 (14 broken), DRAIN 289 (52 broken), FEEDBACK 339 (184 broken), HUNT 122 (32 broken), LOCKOUT 290 (216 broken), PURGE 64 (41 broken), QUARANTINE 258 (190 broken), SCRAMBLE 289 (250 broken), SEVER 34 (17 broken), SHRED 321 (269 broken), SIPHON 81 (62 broken), SUIT_LOCK 118 (54 broken), THROTTLE 122 (111 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 579 / 437 | 87.4% | n/a | n/a | n/a |
| L2 | 968 / 484 | 96.8% | 0.3% | 0.0% | 52.8% |
| L3 | 1079 / 480 | 94.0% | 4.4% | 0.0% | 81.1% |
| L4 | 1042 / 460 | 93.4% | 4.9% | 0.0% | 96.7% |

Scrape payments: 1470 total (1467 on the Main Server, 3 on Databases); **0.3% on the last run**. Salvage: 675 drops, 291 played.
Rejected commands (must be 0): 0
