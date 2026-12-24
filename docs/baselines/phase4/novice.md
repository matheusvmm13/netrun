Made by `tools/baseline.sh`: `MODE=demo BOT=novice JACK_OUT=never JOBS=500 SEED=100000 tools/run_sim.sh`.


### Bot `novice`: 500 jobs

- Job win rate: **31.4%** (95% CI +-4.1)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 99.8% (499/500) | 2.53 | 3.47 | 1.05 - 1.31 - 1.82 | 84 / 272 / 488 / 1118 |
| L2 | 99.8% | 90.4% (451/499) | 3.95 | 2.05 | 1.00 - 1.12 - 1.48 | 84 / 236 / 488 / 3043 |
| L3 | 90.2% | 78.5% (354/451) | 4.21 | 1.79 | 0.79 - 1.10 - 1.40 | 97 / 294 / 720 / 3043 |
| L4 | 70.8% | 44.4% (157/354) | 3.84 | 2.16 | 0.48 - 1.03 - 1.34 | 98 / 299 / 748 / 4550 |

Cumulative job win from per-level rates: 31.4%

**Extraction** (Payout = rewards from cleared Servers plus unspent Creds, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **31.4 ±4.1%** of Jobs (won 31.4 ±4.1%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 35.8 ±4.2%, out of Runs 32.8 ±4.1%, other 0.0 ±0.0%
- Average Payout secured: **19.62 ±2.57** over all Jobs, 62.48 over Jobs that secured one
- Creds per Job: 14.3 earned before the Market, 10.7 after it, 12.4 spent; 25.5 unspent in a secured Payout
- Cleared L2 after going deeper, by Trace at the hub: 0-14 91.3% of 425, 15-29 85.1% of 74
- Cleared L3 after going deeper, by Trace at the hub: 0-14 85.7% of 7, 15-29 90.2% of 143, 30-44 79.6% of 240, 45-59 47.3% of 55, 60+ 33.3% of 6
- Cleared L4 after going deeper, by Trace at the hub: 15-29 90.0% of 10, 30-44 76.0% of 96, 45-59 38.0% of 184, 60+ 7.8% of 64

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **6.9** over all Jobs, 7.7 over Jobs that reached the vault (55.4% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **65.0%** of Jobs
- Held a special card or Daemon when the Market opened: **99.8%** of Jobs that reached it
- Offers taken: jack_in 80.8% of 500, clear 79.3% of 1304, database 78.8% of 811
- Databases breached per Job: visible 1.32, encrypted 0.13, hidden 0.20

**Trace and Interrupts**

- Trace from Runs: L1 4.0 per Run, 10.1 per Server, L2 5.9 per Run, 24.4 per Server, L3 6.2 per Run, 28.5 per Server, L4 9.6 per Run, 42.6 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +1.5, Black Ice +4.4, Kill Switch +0.0, Leech +1.4, Scrambler +1.4, Security +6.0, Sentry +1.8, Server +80.8, Signal Filter -7.3, Tarpit +0.2, Tripwire +0.2
- Interrupts per Job: 11.5 granted, 5.6 used on an ICE effect, 0.15 suppressed by ICE
- Security: L2 fired 51.1%, cancelled 43.3%, over before Run 3 5.6%; L3 fired 91.1%, cancelled 2.2%, over before Run 3 6.7%; L4 fired 92.1%, cancelled 1.1%, over before Run 3 6.8%
- ICE destroyed with Scrape per Job: 1.82

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 36.8% | 72.6% | 62.0% |
| cache_line | 25.6% | 38.2% | 46.9% |
| duo | 30.8% | 39.5% | 40.3% |
| black_hat | 28.2% | 47.8% | 53.2% |
| crowbar | 14.6% | 10.2% | 21.9% |
| backdoor | 18.8% | 8.9% | 14.9% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 0.0% | 0.0% | n/a |
| ghost_protocol | 0.0% | 0.0% | n/a |

RAM at the boss (installed Daemons when L4 starts): 0x: 1.4%, 1x: 29.1%, 2x: 55.9%, 3x: 13.6%  -> RAM full (3/3) in **13.6%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 38.2% | 31.4% |
| recycler | 61.1% | 31.2% |
| lockpick | 22.9% | 36.4% |
| payload | 24.2% | 29.2% |
| shielded_chip | 0.0% | n/a |
| breaker | 80.3% | 37.7% |
| wide_net | 0.0% | n/a |
| surge_chip | 28.7% | 48.4% |
| chameleon | 0.0% | n/a |
| glass_cannon | 0.0% | n/a |

Winning decks with a Rare special card: 0.0%. Winning jobs: avg final deck size 21.6.
Highest Hand Score / median Hand Score in winning jobs: median 2.6x, p10 1.6x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 324 | 96 | 29.6% | 168 (83.9%) | 410 (79.8%) |
| sentry | 1 | 303 | 90 | 29.7% | 165 (93.9%) | 367 (82.3%) |
| tarpit | 1 | 297 | 107 | 36.0% | 166 (93.4%) | 396 (79.5%) |
| barrier | 2 | 608 | 183 | 30.1% | 266 (58.3%) | 375 (69.3%) |
| scrambler | 2 | 662 | 198 | 29.9% | 284 (65.8%) | 392 (72.7%) |
| leech | 2 | 643 | 151 | 23.5% | 255 (66.3%) | 382 (72.8%) |
| wraith | 3 | 0 | 0 | n/a | 0 (n/a) | 451 (65.9%) |
| kill_switch | 3 | 2 | 0 | 0.0% | 0 (n/a) | 247 (63.2%) |
| black_ice | 3 | 1336 | 86 | 6.4% | 354 (44.4%) | 0 (n/a) |

Subroutines fired: DRAIN 662 (101 broken), FEEDBACK 1979 (205 broken), HUNT 303 (36 broken), LOCKOUT 297 (206 broken), QUARANTINE 1336 (384 broken), SCRAMBLE 662 (500 broken), SEVER 2 (2 broken), SHRED 932 (600 broken), SIPHON 643 (476 broken), SUIT_LOCK 608 (100 broken), THROTTLE 303 (207 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 859 / 408 | 69.0% | n/a | n/a | n/a |
| L2 | 1713 / 355 | 64.3% | 3.6% | 0.0% | 58.7% |
| L3 | 2036 / 35 | 7.5% | 9.4% | 0.1% | 67.2% |
| L4 | 1535 / 38 | 7.1% | 14.6% | 0.2% | 64.7% |

Scrape payments: 911 total (910 on the Main Server, 1 on Databases); **3.6% on the last run**. Salvage: 482 drops, 323 played.
Rejected commands (must be 0): 0
