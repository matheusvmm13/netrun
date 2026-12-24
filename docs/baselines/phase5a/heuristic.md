The demo with all ten special cards and Purge in the Market: `MODE=demo BOT=heuristic JACK_OUT=never JOBS=500 SEED=100000 tools/run_sim.sh`.


### Bot `heuristic`: 500 jobs

- Job win rate: **89.4%** (95% CI +-2.7)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 2.04 | 3.96 | 1.04 - 1.26 - 1.74 | 132 / 324 / 539 / 890 |
| L2 | 100.0% | 99.0% (495/500) | 3.04 | 2.96 | 1.02 - 1.16 - 1.52 | 126 / 354 / 680 / 2208 |
| L3 | 99.0% | 98.0% (485/495) | 3.06 | 2.94 | 1.02 - 1.16 - 1.58 | 265 / 630 / 1236 / 3960 |
| L4 | 97.0% | 92.2% (447/485) | 3.28 | 2.72 | 1.01 - 1.15 - 1.66 | 252 / 637 / 1296 / 5913 |

Cumulative job win from per-level rates: 89.4%

**Extraction** (Payout = rewards from cleared Servers plus unspent Creds, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **89.4 ±2.7%** of Jobs (won 89.4 ±2.7%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 3.4 ±1.6%, out of Runs 7.2 ±2.3%, other 0.0 ±0.0%
- Average Payout secured: **60.64 ±1.91** over all Jobs, 67.83 over Jobs that secured one
- Creds per Job: 16.5 earned before the Market, 24.2 after it, 0.0 from selling Daemons, 17.8 spent; 28.3 unspent in a secured Payout
- Cleared L2 after going deeper, by Trace at the hub: 0-14 99.0% of 492, 15-29 100.0% of 8
- Cleared L3 after going deeper, by Trace at the hub: 0-14 100.0% of 16, 15-29 99.4% of 336, 30-44 94.4% of 126, 45-59 94.1% of 17
- Cleared L4 after going deeper, by Trace at the hub: 15-29 100.0% of 33, 30-44 94.5% of 330, 45-59 85.3% of 116, 60+ 50.0% of 6

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **10.1** over all Jobs, 10.3 over Jobs that reached the vault (100.0% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **87.4%** of Jobs
- Cards Purged at the Market: **0.11** per Job that reached it
- Held a special card or Daemon when the Market opened: **100.0%** of Jobs that reached it
- Offers taken: jack_in 100.0% of 500, clear 100.0% of 1480, database 100.0% of 1759
- Databases breached per Job: visible 3.30, encrypted 0.07, hidden 0.14

**Trace and Interrupts**

- Trace from Runs: L1 4.0 per Run, 8.1 per Server, L2 5.2 per Run, 16.1 per Server, L3 5.3 per Run, 16.5 per Server, L4 7.5 per Run, 26.1 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +0.2, Black Ice +0.4, Kill Switch +0.0, Leech +0.1, Scrambler +0.6, Security +0.8, Sentry +0.7, Server +69.1, Signal Filter -6.5, Tarpit +0.2, Tripwire +0.0, Wraith +0.2
- Interrupts per Job: 7.8 granted, 2.6 used on an ICE effect, 0.02 suppressed by ICE
- Security: L2 fired 1.2%, cancelled 94.2%, over before Run 3 4.6%; L3 fired 9.3%, cancelled 79.8%, over before Run 3 10.9%; L4 fired 17.9%, cancelled 70.9%, over before Run 3 11.1%
- ICE destroyed with Scrape per Job: 3.21

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 45.4% | 49.4% | 97.4% |
| cache_line | 35.8% | 34.9% | 87.2% |
| duo | 44.2% | 48.5% | 98.2% |
| black_hat | 41.6% | 44.3% | 95.2% |
| crowbar | 36.8% | 36.2% | 88.0% |
| backdoor | 40.0% | 37.1% | 83.0% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 0.0% | 0.0% | n/a |
| ghost_protocol | 0.0% | 0.0% | n/a |

RAM at the boss (installed Daemons when L4 starts): 1x: 1.0%, 2x: 53.4%, 3x: 45.6%  -> RAM full (3/3) in **45.6%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 72.9% | 89.6% |
| recycler | 11.2% | 86.2% |
| lockpick | 44.3% | 89.2% |
| payload | 28.0% | 86.8% |
| shielded_chip | 21.9% | 86.7% |
| breaker | 62.4% | 92.1% |
| wide_net | 12.5% | 94.9% |
| surge_chip | 69.8% | 90.2% |
| chameleon | 38.5% | 91.5% |
| glass_cannon | 31.1% | 91.4% |

Winning decks with a Rare special card: 57.3%. Winning jobs: avg final deck size 24.2.
Highest Hand Score / median Hand Score in winning jobs: median 2.4x, p10 1.6x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 193 | 90 | 46.6% | 169 (98.8%) | 441 (98.0%) |
| sentry | 1 | 135 | 142 | 105.2% | 165 (98.8%) | 394 (97.5%) |
| tarpit | 1 | 309 | 54 | 17.5% | 166 (99.4%) | 430 (98.4%) |
| barrier | 2 | 109 | 305 | 279.8% | 322 (96.9%) | 439 (95.7%) |
| scrambler | 2 | 316 | 287 | 90.8% | 345 (92.8%) | 435 (97.0%) |
| leech | 2 | 64 | 310 | 484.4% | 313 (95.8%) | 444 (94.8%) |
| wraith | 3 | 67 | 2 | 3.0% | 0 (n/a) | 557 (94.4%) |
| kill_switch | 3 | 25 | 0 | 0.0% | 0 (n/a) | 310 (94.5%) |
| black_ice | 3 | 206 | 413 | 200.5% | 485 (92.2%) | 0 (n/a) |

Subroutines fired: DEGRADE 67 (6 broken), DRAIN 316 (42 broken), FEEDBACK 270 (97 broken), HUNT 135 (26 broken), LOCKOUT 309 (215 broken), PURGE 67 (37 broken), QUARANTINE 206 (123 broken), SCRAMBLE 316 (275 broken), SEVER 25 (10 broken), SHRED 302 (246 broken), SIPHON 64 (44 broken), SUIT_LOCK 109 (35 broken), THROTTLE 135 (128 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 581 / 437 | 87.4% | n/a | n/a | n/a |
| L2 | 1060 / 475 | 95.0% | 0.1% | 0.0% | 57.2% |
| L3 | 1106 / 438 | 85.3% | 4.6% | 0.0% | 88.1% |
| L4 | 1251 / 439 | 87.6% | 6.5% | 0.0% | 97.9% |

Scrape payments: 1603 total (1594 on the Main Server, 9 on Databases); **0.7% on the last run**. Salvage: 729 drops, 355 played.
Rejected commands (must be 0): 0
