Made by `tools/baseline.sh`: `MODE=demo BOT=heuristic JACK_OUT=never JOBS=500 SEED=100000 tools/run_sim.sh`.


### Bot `heuristic`: 500 jobs

- Job win rate: **91.4%** (95% CI +-2.5)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 2.03 | 3.97 | 1.05 - 1.26 - 1.74 | 132 / 324 / 545 / 890 |
| L2 | 100.0% | 99.2% (496/500) | 3.01 | 2.99 | 1.03 - 1.18 - 1.52 | 132 / 354 / 712 / 3043 |
| L3 | 99.2% | 98.2% (487/496) | 2.98 | 3.02 | 1.02 - 1.15 - 1.73 | 265 / 616 / 1290 / 5913 |
| L4 | 97.4% | 93.8% (457/487) | 3.18 | 2.82 | 1.01 - 1.16 - 1.73 | 249 / 637 / 1428 / 6264 |

Cumulative job win from per-level rates: 91.4%

**Extraction** (Payout = rewards from cleared Servers plus unspent Creds, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **91.4 ±2.5%** of Jobs (won 91.4 ±2.5%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 3.4 ±1.6%, out of Runs 5.2 ±1.9%, other 0.0 ±0.0%
- Average Payout secured: **63.16 ±1.79** over all Jobs, 69.11 over Jobs that secured one
- Creds per Job: 16.4 earned before the Market, 24.9 after it, 17.4 spent; 29.2 unspent in a secured Payout
- Cleared L2 after going deeper, by Trace at the hub: 0-14 99.2% of 491, 15-29 100.0% of 9
- Cleared L3 after going deeper, by Trace at the hub: 0-14 100.0% of 16, 15-29 99.1% of 334, 30-44 95.7% of 138, 45-59 100.0% of 8
- Cleared L4 after going deeper, by Trace at the hub: 15-29 98.1% of 52, 30-44 97.5% of 321, 45-59 84.8% of 105, 60+ 44.4% of 9

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **10.0** over all Jobs, 10.1 over Jobs that reached the vault (99.6% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **87.4%** of Jobs
- Held a special card or Daemon when the Market opened: **100.0%** of Jobs that reached it
- Offers taken: jack_in 100.0% of 500, clear 100.0% of 1483, database 100.0% of 1740
- Databases breached per Job: visible 3.26, encrypted 0.07, hidden 0.15

**Trace and Interrupts**

- Trace from Runs: L1 4.0 per Run, 8.1 per Server, L2 5.2 per Run, 15.8 per Server, L3 5.3 per Run, 16.1 per Server, L4 7.5 per Run, 24.9 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +0.2, Black Ice +0.4, Kill Switch +0.0, Leech +0.1, Scrambler +0.6, Security +0.9, Sentry +0.6, Server +67.3, Signal Filter -6.2, Tarpit +0.2, Tripwire +0.1, Wraith +0.1
- Interrupts per Job: 8.5 granted, 3.1 used on an ICE effect, 0.01 suppressed by ICE
- Security: L2 fired 1.4%, cancelled 95.2%, over before Run 3 3.4%; L3 fired 9.9%, cancelled 75.8%, over before Run 3 14.3%; L4 fired 18.5%, cancelled 69.2%, over before Run 3 12.3%
- ICE destroyed with Scrape per Job: 3.00

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 44.8% | 48.4% | 98.7% |
| cache_line | 38.0% | 38.1% | 91.6% |
| duo | 43.0% | 46.2% | 98.1% |
| black_hat | 42.0% | 42.9% | 93.3% |
| crowbar | 36.6% | 36.1% | 90.2% |
| backdoor | 39.6% | 37.2% | 85.9% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 0.0% | 0.0% | n/a |
| ghost_protocol | 0.0% | 0.0% | n/a |

RAM at the boss (installed Daemons when L4 starts): 1x: 1.4%, 2x: 53.8%, 3x: 44.8%  -> RAM full (3/3) in **44.8%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 67.6% | 90.4% |
| recycler | 10.5% | 81.4% |
| lockpick | 47.0% | 93.1% |
| payload | 20.4% | 89.4% |
| shielded_chip | 0.0% | n/a |
| breaker | 84.0% | 94.6% |
| wide_net | 0.0% | n/a |
| surge_chip | 89.3% | 91.5% |
| chameleon | 0.0% | n/a |
| glass_cannon | 0.0% | n/a |

Winning decks with a Rare special card: 0.0%. Winning jobs: avg final deck size 24.5.
Highest Hand Score / median Hand Score in winning jobs: median 2.6x, p10 1.7x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 206 | 79 | 38.3% | 169 (98.8%) | 444 (97.5%) |
| sentry | 1 | 124 | 139 | 112.1% | 165 (99.4%) | 393 (98.2%) |
| tarpit | 1 | 318 | 46 | 14.5% | 166 (99.4%) | 427 (98.4%) |
| barrier | 2 | 101 | 293 | 290.1% | 323 (97.8%) | 443 (97.3%) |
| scrambler | 2 | 319 | 283 | 88.7% | 350 (92.9%) | 438 (96.6%) |
| leech | 2 | 84 | 289 | 344.0% | 310 (97.7%) | 447 (95.7%) |
| wraith | 3 | 61 | 0 | 0.0% | 0 (n/a) | 555 (95.9%) |
| kill_switch | 3 | 27 | 0 | 0.0% | 0 (n/a) | 309 (95.8%) |
| black_ice | 3 | 289 | 373 | 129.1% | 487 (93.8%) | 0 (n/a) |

Subroutines fired: DEGRADE 61 (13 broken), DRAIN 319 (62 broken), FEEDBACK 373 (194 broken), HUNT 124 (33 broken), LOCKOUT 318 (229 broken), PURGE 61 (37 broken), QUARANTINE 289 (201 broken), SCRAMBLE 319 (279 broken), SEVER 27 (18 broken), SHRED 307 (262 broken), SIPHON 84 (71 broken), SUIT_LOCK 101 (41 broken), THROTTLE 124 (117 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 579 / 437 | 87.4% | n/a | n/a | n/a |
| L2 | 1039 / 479 | 95.8% | 0.2% | 0.0% | 52.8% |
| L3 | 1076 / 428 | 83.1% | 3.9% | 0.0% | 82.7% |
| L4 | 1195 / 426 | 84.6% | 4.7% | 0.0% | 96.9% |

Scrape payments: 1502 total (1496 on the Main Server, 6 on Databases); **0.8% on the last run**. Salvage: 690 drops, 317 played.
Rejected commands (must be 0): 0
