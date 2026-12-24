Made by `tools/baseline.sh`: `MODE=demo BOT=novice JACK_OUT=never JOBS=500 SEED=100000 tools/run_sim.sh`.


### Bot `novice`: 500 jobs

- Job win rate: **41.8%** (95% CI +-4.3)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 2.03 | 3.97 | 1.08 - 1.40 - 2.03 | 108 / 305 / 577 / 890 |
| L2 | 100.0% | 89.8% (449/500) | 3.57 | 2.43 | 0.98 - 1.16 - 1.53 | 100 / 272 / 672 / 1526 |
| L3 | 89.8% | 90.0% (404/449) | 3.57 | 2.43 | 0.99 - 1.16 - 1.51 | 147 / 474 / 1275 / 2985 |
| L4 | 80.8% | 51.7% (209/404) | 4.07 | 1.93 | 0.51 - 1.04 - 1.33 | 160 / 511 / 1386 / 5405 |

Cumulative job win from per-level rates: 41.8%

**Extraction** (Payout = rewards from cleared Servers plus unspent Creds, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **41.8 ±4.3%** of Jobs (won 41.8 ±4.3%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 32.2 ±4.1%, out of Runs 26.0 ±3.8%, other 0.0 ±0.0%
- Average Payout secured: **30.43 ±3.18** over all Jobs, 72.79 over Jobs that secured one
- Creds per Job: 15.3 earned before the Market, 16.6 after it, 0.0 from selling Daemons, 12.7 spent; 30.6 unspent in a secured Payout
- Cleared L2 after going deeper, by Trace at the hub: 0-14 89.8% of 462, 15-29 89.5% of 38
- Cleared L3 after going deeper, by Trace at the hub: 0-14 88.5% of 26, 15-29 95.2% of 208, 30-44 88.3% of 180, 45-59 66.7% of 33, 60+ 100.0% of 2
- Cleared L4 after going deeper, by Trace at the hub: 15-29 74.1% of 27, 30-44 76.4% of 161, 45-59 35.6% of 177, 60+ 7.7% of 39

**Growth**

- Best Hand Score on the Main Server (median): L1 365, L2 476, L3 963, L4 1105, so L4 is **3.0x** L1
- Jobs with a hand of: 500+ in 88.8%, 1000+ in 65.4%, 2000+ in 15.8%
- Clears that took one Run: L1 31.2%, L2 4.5%, L3 2.2%, L4 1.0%
- Script upgrades per Job: **1.09**. Winning Jobs that upgraded: Double Echo 1.0%, Fork 4.3%, Pipeline 52.2%, Bandwidth 2.4%, Trinity 19.1%, Swarm 1.4%, Chain 12.0%, Stream 14.4%

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **7.2** over all Jobs, 7.7 over Jobs that reached the vault (55.9% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **58.0%** of Jobs
- Cards Purged at the Market: **0.00** per Job that reached it
- Held a special card or Daemon when the Market opened: **100.0%** of Jobs that reached it
- Offers taken: jack_in 80.8% of 500, clear 76.8% of 1353, database 81.2% of 775
- Databases breached per Job: visible 1.29, encrypted 0.11, hidden 0.16

**Trace and Interrupts**

- Trace from Runs: L1 4.0 per Run, 8.1 per Server, L2 6.0 per Run, 22.8 per Server, L3 6.2 per Run, 23.5 per Server, L4 9.6 per Run, 44.3 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +1.5, Black Ice +5.2, Leech +1.2, Scrambler +1.5, Security +5.8, Sentry +1.7, Server +77.6, Signal Filter -7.1, Tarpit +0.2, Tripwire +0.2, Kill Switch +0.0
- Interrupts per Job: 11.1 granted, 5.6 used on an ICE effect, 0.12 suppressed by ICE
- Security: L2 fired 53.6%, cancelled 37.8%, over before Run 3 8.6%; L3 fired 73.9%, cancelled 8.0%, over before Run 3 18.0%; L4 fired 92.8%, cancelled 3.2%, over before Run 3 4.0%
- ICE destroyed with Scrape per Job: 1.85

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 47.6% | 64.6% | 56.7% |
| cache_line | 33.6% | 41.1% | 51.2% |
| duo | 34.0% | 42.1% | 51.8% |
| black_hat | 33.0% | 37.8% | 47.9% |
| crowbar | 2.4% | 1.9% | 33.3% |
| backdoor | 2.2% | 1.0% | 18.2% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 52.0% | 73.2% | 58.8% |
| ghost_protocol | 2.8% | 3.3% | 50.0% |

RAM at the boss (installed Daemons when L4 starts): 1x: 10.1%, 2x: 39.1%, 3x: 50.5%, 0x: 0.2%  -> RAM full (3/3) in **50.5%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 37.3% | 43.6% |
| recycler | 49.3% | 39.2% |
| lockpick | 1.0% | 25.0% |
| payload | 18.7% | 37.5% |
| shielded_chip | 14.4% | 40.0% |
| breaker | 34.0% | 49.3% |
| wide_net | 1.0% | 66.7% |
| surge_chip | 0.0% | 0.0% |
| chameleon | 1.4% | 50.0% |
| glass_cannon | 0.0% | 0.0% |

Winning decks with a Rare special card: 1.4%. Winning jobs: avg final deck size 19.9.
Highest Hand Score / median Hand Score in winning jobs: median 3.1x, p10 1.9x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 271 | 100 | 36.9% | 169 (90.5%) | 423 (84.9%) |
| sentry | 1 | 282 | 88 | 31.2% | 165 (90.3%) | 371 (84.6%) |
| tarpit | 1 | 315 | 89 | 28.3% | 166 (88.6%) | 406 (85.5%) |
| barrier | 2 | 634 | 169 | 26.7% | 279 (70.3%) | 386 (77.7%) |
| scrambler | 2 | 695 | 188 | 27.1% | 297 (72.4%) | 392 (78.3%) |
| leech | 2 | 545 | 187 | 34.3% | 277 (72.9%) | 415 (78.6%) |
| wraith | 3 | 0 | 0 | n/a | 0 (n/a) | 474 (69.0%) |
| kill_switch | 3 | 1 | 0 | 0.0% | 0 (n/a) | 266 (70.3%) |
| black_ice | 3 | 1581 | 102 | 6.5% | 404 (51.7%) | 0 (n/a) |

Subroutines fired: DRAIN 695 (106 broken), FEEDBACK 2126 (176 broken), HUNT 282 (22 broken), LOCKOUT 315 (230 broken), QUARANTINE 1581 (455 broken), SCRAMBLE 695 (531 broken), SHRED 905 (601 broken), SIPHON 545 (406 broken), SUIT_LOCK 634 (102 broken), THROTTLE 282 (192 broken), SEVER 1 (1 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 671 / 345 | 61.8% | n/a | n/a | n/a |
| L2 | 1579 / 330 | 60.2% | 3.4% | 0.0% | 55.4% |
| L3 | 1644 / 67 | 14.5% | 9.5% | 0.3% | 62.6% |
| L4 | 1809 / 54 | 8.7% | 14.7% | 0.3% | 64.6% |

Scrape payments: 923 total (921 on the Main Server, 2 on Databases); **4.1% on the last run**. Salvage: 490 drops, 303 played.
Rejected commands (must be 0): 0
