
### Bot `novice`: 500 jobs

- Job win rate: **26.0%** (95% CI +-3.8)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 99.8% (499/500) | 2.52 | 3.48 | 1.05 - 1.32 - 1.83 | 84 / 273 / 498 / 996 |
| L2 | 99.8% | 91.8% (458/499) | 3.88 | 2.12 | 1.01 - 1.14 - 1.46 | 84 / 237 / 496 / 1288 |
| L3 | 91.6% | 78.2% (358/458) | 4.20 | 1.80 | 0.73 - 1.10 - 1.35 | 97 / 312 / 702 / 2064 |
| L4 | 71.6% | 36.3% (130/358) | 3.54 | 2.46 | 0.43 - 0.95 - 1.31 | 110 / 319 / 753 / 3401 |

Cumulative job win from per-level rates: 26.0%

**Extraction** (Payout = Creds from cleared Servers, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **26.0 ±3.8%** of Jobs (won 26.0 ±3.8%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 44.8 ±4.4%, out of Runs 29.2 ±4.0%, other 0.0 ±0.0%
- Average Payout secured: **8.20 ±1.22** over all Jobs, 31.54 over Jobs that secured one

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **7.5** over all Jobs, 8.2 over Jobs that reached the vault (70.7% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **65.2%** of Jobs
- Held a special card or Daemon when the Market opened: **99.8%** of Jobs that reached it
- Offers taken: jack_in 80.8% of 500, clear 81.1% of 1315, database 79.1% of 1056
- Databases breached per Job: visible 1.85, encrypted 0.13, hidden 0.18

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 36.6% | 70.8% | 50.3% |
| cache_line | 26.2% | 41.5% | 41.2% |
| duo | 31.4% | 39.2% | 32.5% |
| black_hat | 27.6% | 54.6% | 51.4% |
| crowbar | 14.4% | 6.9% | 12.5% |
| backdoor | 19.2% | 7.7% | 10.4% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 0.0% | 0.0% | n/a |
| ghost_protocol | 0.0% | 0.0% | n/a |

RAM at the boss (installed Daemons when L4 starts): 1x: 29.9%, 2x: 55.0%, 3x: 14.2%, 0x: 0.8%  -> RAM full (3/3) in **14.2%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 47.7% | 27.3% |
| recycler | 63.8% | 24.0% |
| lockpick | 25.4% | 35.5% |
| payload | 30.0% | 26.7% |
| shielded_chip | 0.0% | n/a |
| breaker | 81.5% | 30.5% |
| wide_net | 0.0% | n/a |
| surge_chip | 23.8% | 31.6% |
| chameleon | 0.0% | n/a |
| glass_cannon | 0.0% | n/a |

Winning decks with a Rare special card: 0.0%. Winning jobs: avg final deck size 22.1.
Highest Hand Score / median Hand Score in winning jobs: median 2.4x, p10 1.5x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 307 | 97 | 31.6% | 168 (89.3%) | 417 (77.2%) |
| sentry | 1 | 282 | 92 | 32.6% | 165 (93.9%) | 368 (81.0%) |
| tarpit | 1 | 277 | 99 | 35.7% | 166 (92.2%) | 396 (81.6%) |
| barrier | 2 | 586 | 174 | 29.7% | 273 (54.6%) | 389 (70.2%) |
| scrambler | 2 | 651 | 174 | 26.7% | 288 (57.3%) | 392 (71.7%) |
| leech | 2 | 538 | 152 | 28.3% | 255 (68.2%) | 380 (71.6%) |
| wraith | 3 | 0 | 0 | n/a | 0 (n/a) | 449 (58.4%) |
| kill_switch | 3 | 1 | 0 | 0.0% | 0 (n/a) | 249 (53.8%) |
| black_ice | 3 | 1201 | 60 | 5.0% | 358 (36.3%) | 0 (n/a) |

Subroutines fired: DRAIN 651 (117 broken), FEEDBACK 1739 (210 broken), LOCKOUT 277 (227 broken), QUARANTINE 1201 (394 broken), SCRAMBLE 651 (552 broken), SHRED 893 (737 broken), SIPHON 538 (424 broken), SUIT_LOCK 586 (112 broken), THROTTLE 282 (225 broken), SEVER 1 (1 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 857 / 408 | 69.2% | n/a | n/a | n/a |
| L2 | 1612 / 413 | 74.1% | 1.8% | 0.0% | 57.7% |
| L3 | 1942 / 163 | 34.1% | 7.7% | 0.0% | 63.3% |
| L4 | 1336 / 108 | 26.5% | 13.6% | 0.1% | 58.4% |

Scrape payments: 848 total (847 on the Main Server, 1 on Databases); **1.9% on the last run**. Salvage: 471 drops, 334 played.
Rejected commands (must be 0): 0
