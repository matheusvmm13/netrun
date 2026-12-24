
### Bot `novice`: 500 jobs

- Job win rate: **28.6%** (95% CI +-4.0)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 99.8% (499/500) | 2.53 | 3.47 | 1.05 - 1.31 - 1.82 | 84 / 272 / 488 / 1118 |
| L2 | 99.8% | 89.6% (447/499) | 3.84 | 2.16 | 0.99 - 1.14 - 1.43 | 84 / 228 / 488 / 1335 |
| L3 | 89.4% | 79.0% (353/447) | 4.36 | 1.64 | 0.76 - 1.10 - 1.36 | 96 / 300 / 696 / 3043 |
| L4 | 70.6% | 40.5% (143/353) | 3.97 | 2.03 | 0.47 - 1.01 - 1.28 | 100 / 304 / 712 / 4550 |

Cumulative job win from per-level rates: 28.6%

**Extraction** (Payout = Creds from cleared Servers, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **28.6 ±4.0%** of Jobs (won 28.6 ±4.0%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 38.4 ±4.3%, out of Runs 33.0 ±4.1%, other 0.0 ±0.0%
- Average Payout secured: **8.85 ±1.24** over all Jobs, 30.93 over Jobs that secured one

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **7.4** over all Jobs, 8.2 over Jobs that reached the vault (68.6% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **65.0%** of Jobs
- Held a special card or Daemon when the Market opened: **99.8%** of Jobs that reached it
- Offers taken: jack_in 80.8% of 500, clear 80.4% of 1299, database 78.8% of 1050
- Databases breached per Job: visible 1.86, encrypted 0.12, hidden 0.18

**Trace and Interrupts**

- Trace from Runs: L1 4.0 per Run, 10.1 per Server, L2 6.1 per Run, 25.0 per Server, L3 6.2 per Run, 29.0 per Server, L4 9.5 per Run, 42.6 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +1.4, Black Ice +4.2, Kill Switch +0.0, Leech +1.3, Scrambler +1.4, Security +7.1, Sentry +1.7, Server +81.0, Signal Filter -7.4, Tarpit +0.2, Tripwire +0.2, Wraith +0.0
- Interrupts per Job: 11.6 granted, 5.4 used on an ICE effect, 0.13 suppressed by ICE
- ICE destroyed with Scrape per Job: 1.79

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 37.0% | 76.2% | 58.9% |
| cache_line | 24.6% | 37.1% | 43.1% |
| duo | 31.2% | 41.3% | 37.8% |
| black_hat | 27.2% | 47.6% | 50.0% |
| crowbar | 14.4% | 9.1% | 18.1% |
| backdoor | 18.8% | 7.7% | 11.7% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 0.0% | 0.0% | n/a |
| ghost_protocol | 0.0% | 0.0% | n/a |

RAM at the boss (installed Daemons when L4 starts): 0x: 1.1%, 1x: 29.2%, 2x: 57.8%, 3x: 11.9%  -> RAM full (3/3) in **11.9%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 48.3% | 31.2% |
| recycler | 66.4% | 27.0% |
| lockpick | 20.3% | 30.9% |
| payload | 28.7% | 28.7% |
| shielded_chip | 0.0% | n/a |
| breaker | 83.2% | 34.2% |
| wide_net | 0.0% | n/a |
| surge_chip | 25.2% | 40.0% |
| chameleon | 0.0% | n/a |
| glass_cannon | 0.0% | n/a |

Winning decks with a Rare special card: 0.0%. Winning jobs: avg final deck size 22.0.
Highest Hand Score / median Hand Score in winning jobs: median 2.3x, p10 1.6x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 307 | 96 | 31.3% | 168 (85.7%) | 410 (78.5%) |
| sentry | 1 | 278 | 91 | 32.7% | 165 (91.5%) | 363 (82.1%) |
| tarpit | 1 | 280 | 105 | 37.5% | 166 (91.6%) | 395 (81.3%) |
| barrier | 2 | 585 | 180 | 30.8% | 264 (58.3%) | 368 (70.9%) |
| scrambler | 2 | 633 | 184 | 29.1% | 280 (61.8%) | 394 (70.6%) |
| leech | 2 | 589 | 162 | 27.5% | 256 (66.0%) | 384 (69.5%) |
| wraith | 3 | 3 | 0 | 0.0% | 0 (n/a) | 441 (61.9%) |
| kill_switch | 3 | 2 | 0 | 0.0% | 0 (n/a) | 247 (62.8%) |
| black_ice | 3 | 1284 | 79 | 6.2% | 353 (40.5%) | 0 (n/a) |

Subroutines fired: DEGRADE 3 (0 broken), DRAIN 633 (110 broken), FEEDBACK 1873 (183 broken), HUNT 278 (27 broken), LOCKOUT 280 (190 broken), PURGE 3 (3 broken), QUARANTINE 1284 (391 broken), SCRAMBLE 633 (481 broken), SEVER 2 (0 broken), SHRED 892 (579 broken), SIPHON 589 (435 broken), SUIT_LOCK 585 (98 broken), THROTTLE 278 (188 broken); SEVER cancellations: 2

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 859 / 408 | 69.0% | n/a | n/a | n/a |
| L2 | 1625 / 404 | 72.5% | 3.6% | 0.0% | 58.5% |
| L3 | 1950 / 152 | 33.3% | 8.9% | 0.1% | 66.7% |
| L4 | 1454 / 131 | 32.3% | 14.3% | 0.2% | 64.6% |

Scrape payments: 897 total (897 on the Main Server, 0 on Databases); **3.5% on the last run**. Salvage: 483 drops, 337 played.
Rejected commands (must be 0): 0
