Made by `tools/baseline.sh`: `MODE=demo BOT=heuristic JACK_OUT=never JOBS=500 SEED=100000 tools/run_sim.sh`.


### Bot `heuristic`: 500 jobs

- Job win rate: **99.4%** (95% CI +-0.7)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 1.71 | 4.29 | 1.07 - 1.40 - 1.92 | 168 / 350 / 612 / 1298 |
| L2 | 100.0% | 100.0% (500/500) | 2.23 | 3.77 | 1.03 - 1.22 - 1.64 | 272 / 621 / 1090 / 1559 |
| L3 | 100.0% | 99.8% (499/500) | 1.86 | 4.14 | 1.04 - 1.36 - 1.94 | 619 / 1505 / 2913 / 5964 |
| L4 | 99.8% | 99.6% (497/499) | 1.98 | 4.02 | 1.03 - 1.23 - 1.68 | 712 / 2226 / 4160 / 15904 |

Cumulative job win from per-level rates: 99.4%

**Extraction** (Payout = rewards from cleared Servers plus unspent Creds, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **99.4 ±0.7%** of Jobs (won 99.4 ±0.7%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 0.0 ±0.0%, out of Runs 0.6 ±0.7%, other 0.0 ±0.0%
- Average Payout secured: **84.19 ±0.81** over all Jobs, 84.70 over Jobs that secured one
- Creds per Job: 18.1 earned before the Market, 33.2 after it, 0.2 from selling Daemons, 20.6 spent; 35.1 unspent in a secured Payout
- Cleared L2 after going deeper, by Trace at the hub: 0-14 100.0% of 498, 15-29 100.0% of 2
- Cleared L3 after going deeper, by Trace at the hub: 0-14 100.0% of 76, 15-29 99.7% of 394, 30-44 100.0% of 29, 45-59 100.0% of 1
- Cleared L4 after going deeper, by Trace at the hub: 0-14 100.0% of 1, 15-29 99.6% of 248, 30-44 99.6% of 236, 45-59 100.0% of 13, 60+ 100.0% of 1

**Growth**

- Best Hand Score on the Main Server (median): L1 462, L2 858, L3 2088, L4 3248, so L4 is **7.0x** L1
- Jobs with a hand of: 500+ in 100.0%, 1000+ in 100.0%, 2000+ in 92.8%
- Clears that took one Run: L1 30.4%, L2 19.0%, L3 36.1%, L4 36.0%
- Script upgrades per Job: **3.00**. Winning Jobs that upgraded: Double Echo 27.8%, Fork 6.0%, Pipeline 47.1%, Bandwidth 2.6%, Trinity 24.9%, Swarm 1.0%, Chain 0.2%, Stream 7.8%

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **10.1** over all Jobs, 10.1 over Jobs that reached the vault (99.6% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **69.6%** of Jobs
- Cards Purged at the Market: **0.22** per Job that reached it
- Held a special card or Daemon when the Market opened: **100.0%** of Jobs that reached it
- Offers taken: jack_in 100.0% of 500, clear 100.0% of 1499, database 100.0% of 1284
- Databases breached per Job: visible 2.52, encrypted 0.01, hidden 0.03

**Trace and Interrupts**

- Trace from Runs: L1 4.0 per Run, 6.8 per Server, L2 5.2 per Run, 11.6 per Server, L3 5.2 per Run, 9.7 per Server, L4 7.3 per Run, 14.5 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +0.1, Black Ice +0.2, Kill Switch +0.0, Leech +0.1, Scrambler +0.2, Security +0.2, Sentry +0.3, Server +45.0, Signal Filter -3.9, Tarpit +0.1, Tripwire +0.0, Wraith +0.1
- Interrupts per Job: 4.9 granted, 1.5 used on an ICE effect, 0.02 suppressed by ICE
- Security: L2 fired 1.6%, cancelled 77.8%, over before Run 3 20.6%; L3 fired 1.6%, cancelled 54.0%, over before Run 3 44.4%; L4 fired 3.0%, cancelled 50.7%, over before Run 3 46.3%
- ICE destroyed with Scrape per Job: 3.28

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 59.6% | 59.8% | 99.7% |
| cache_line | 38.8% | 39.0% | 100.0% |
| duo | 59.4% | 59.2% | 99.0% |
| black_hat | 44.0% | 43.9% | 99.1% |
| crowbar | 16.6% | 16.3% | 97.6% |
| backdoor | 15.0% | 15.1% | 100.0% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 58.0% | 58.1% | 99.7% |
| ghost_protocol | 2.2% | 2.2% | 100.0% |

RAM at the boss (installed Daemons when L4 starts): 2x: 6.8%, 3x: 93.2%  -> RAM full (3/3) in **93.2%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 57.5% | 99.7% |
| recycler | 3.0% | 100.0% |
| lockpick | 29.4% | 100.0% |
| payload | 8.9% | 100.0% |
| shielded_chip | 5.8% | 100.0% |
| breaker | 33.8% | 99.4% |
| wide_net | 1.6% | 100.0% |
| surge_chip | 42.7% | 98.6% |
| chameleon | 12.5% | 100.0% |
| glass_cannon | 10.5% | 100.0% |

Winning decks with a Rare special card: 22.7%. Winning jobs: avg final deck size 20.6.
Highest Hand Score / median Hand Score in winning jobs: median 3.6x, p10 1.7x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 145 | 69 | 47.6% | 169 (100.0%) | 446 (99.8%) |
| sentry | 1 | 62 | 142 | 229.0% | 165 (100.0%) | 396 (100.0%) |
| tarpit | 1 | 180 | 73 | 40.6% | 166 (100.0%) | 433 (100.0%) |
| barrier | 2 | 63 | 307 | 487.3% | 329 (99.7%) | 447 (99.3%) |
| scrambler | 2 | 114 | 306 | 268.4% | 353 (99.4%) | 445 (99.8%) |
| leech | 2 | 46 | 302 | 656.5% | 317 (100.0%) | 450 (99.6%) |
| wraith | 3 | 36 | 1 | 2.8% | 0 (n/a) | 567 (100.0%) |
| kill_switch | 3 | 13 | 0 | 0.0% | 0 (n/a) | 313 (99.7%) |
| black_ice | 3 | 115 | 438 | 380.9% | 499 (99.6%) | 0 (n/a) |

Subroutines fired: DEGRADE 36 (3 broken), DRAIN 114 (31 broken), FEEDBACK 161 (88 broken), HUNT 62 (14 broken), LOCKOUT 180 (122 broken), PURGE 36 (20 broken), QUARANTINE 115 (76 broken), SCRAMBLE 114 (95 broken), SEVER 13 (7 broken), SHRED 208 (169 broken), SIPHON 46 (36 broken), SUIT_LOCK 63 (18 broken), THROTTLE 62 (59 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 506 / 348 | 69.6% | n/a | n/a | n/a |
| L2 | 720 / 393 | 78.6% | 0.2% | 0.0% | 56.8% |
| L3 | 644 / 288 | 55.4% | 5.4% | 0.0% | 88.4% |
| L4 | 723 / 271 | 53.3% | 5.9% | 0.0% | 97.4% |

Scrape payments: 1638 total (1635 on the Main Server, 3 on Databases); **0.1% on the last run**. Salvage: 748 drops, 108 played.
Rejected commands (must be 0): 0
