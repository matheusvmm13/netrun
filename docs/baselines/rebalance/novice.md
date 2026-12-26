Made by `tools/baseline.sh`: `MODE=demo BOT=novice JACK_OUT=never JOBS=500 SEED=100000 tools/run_sim.sh`.


### Bot `novice`: 500 jobs

- Job win rate: **16.0%** (95% CI +-3.2)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 100.0% (500/500) | 2.26 | 3.74 | 1.06 - 1.38 - 1.99 | 86 / 324 / 624 / 923 |
| L2 | 100.0% | 93.2% (466/500) | 3.97 | 2.03 | 1.00 - 1.16 - 1.50 | 108 / 330 / 774 / 1372 |
| L3 | 93.2% | 72.5% (338/466) | 4.47 | 1.53 | 0.72 - 1.08 - 1.38 | 132 / 416 / 1228 / 3045 |
| L4 | 67.6% | 23.7% (80/338) | 4.56 | 1.44 | 0.39 - 0.82 - 1.17 | 160 / 468 / 1606 / 12960 |

Cumulative job win from per-level rates: 16.0%

**Extraction** (Payout = rewards from cleared Servers plus unspent Creds, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **16.0 ±3.2%** of Jobs (won 16.0 ±3.2%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 39.2 ±4.3%, out of Runs 44.8 ±4.4%, other 0.0 ±0.0%
- Average Payout secured: **11.32 ±2.28** over all Jobs, 70.75 over Jobs that secured one
- Creds per Job: 16.8 earned before the Market, 13.0 after it, 0.0 from selling Daemons, 16.6 spent; 30.3 unspent in a secured Payout
- Cleared L2 after going deeper, by Trace at the hub: 0-14 94.1% of 458, 15-29 83.3% of 42
- Cleared L3 after going deeper, by Trace at the hub: 0-14 86.7% of 15, 15-29 78.4% of 194, 30-44 67.7% of 217, 45-59 66.7% of 39, 60+ 0.0% of 1
- Cleared L4 after going deeper, by Trace at the hub: 15-29 60.0% of 10, 30-44 40.7% of 91, 45-59 20.1% of 179, 60+ 1.7% of 58

**Growth**

- Best Hand Score on the Main Server (median): L1 405, L2 600, L3 945, L4 1331, so L4 is **3.3x** L1
- Jobs with a hand of: 500+ in 97.0%, 1000+ in 63.8%, 2000+ in 21.2%
- Clears that took one Run: L1 21.4%, L2 1.9%, L3 0.9%, L4 0.0%
- Power a Main Server hand would lose without them: L1 11.7% Daemons, 0.0% upgrades (a protocol ran in 84.2% of hands, at x3 or more in 45.6%; a build of 2+ pieces behind 0.0%); L2 13.7% Daemons, 13.7% upgrades (a protocol ran in 86.3% of hands, at x3 or more in 45.4%; a build of 2+ pieces behind 9.1%); L3 36.1% Daemons, 21.5% upgrades (a protocol ran in 84.3% of hands, at x3 or more in 52.3%; a build of 2+ pieces behind 38.7%); L4 43.0% Daemons, 31.4% upgrades (a protocol ran in 86.5% of hands, at x3 or more in 55.5%; a build of 2+ pieces behind 71.5%)
- Script upgrades per Job: **1.74**. Winning Jobs that upgraded: Echo 0.0%, Double Echo 6.2%, Fork 3.8%, Pipeline 61.2%, Bandwidth 5.0%, Trinity 40.0%, Swarm 0.0%, Chain 15.0%, Stream 15.0%

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **7.7** over all Jobs, 8.5 over Jobs that reached the vault (76.6% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **62.0%** of Jobs
- Cards Purged at the Market: **0.00** per Job that reached it
- Held a special card or Daemon when the Market opened: **99.4%** of Jobs that reached it
- Offers taken: jack_in 80.8% of 500, clear 79.5% of 1304, database 80.6% of 861
- Databases breached per Job: visible 1.42, encrypted 0.13, hidden 0.19

**Trace and Interrupts**

- Trace from Runs: L1 3.7 per Run, 8.3 per Server, L2 5.6 per Run, 23.0 per Server, L3 5.8 per Run, 28.3 per Server, L4 9.2 per Run, 47.4 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +1.7, Black Ice +5.0, Ghost -5.6, Leech +1.6, Scrambler +2.0, Security +5.8, Sentry +2.0, Server +84.7, Signal Filter -8.0, Tarpit +0.2, Tripwire +0.2, Kill Switch +0.0
- Interrupts per Job: 11.2 granted, 5.7 used on an ICE effect, 0.11 suppressed by ICE
- Security: L2 fired 52.6%, cancelled 39.0%, over before Run 3 8.4%; L3 fired 83.7%, cancelled 9.9%, over before Run 3 6.4%; L4 fired 94.7%, cancelled 4.7%, over before Run 3 0.6%
- ICE destroyed with Scrape per Job: 1.73

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 59.8% | 66.2% | 17.7% |
| cache_line | 5.0% | 1.2% | 4.0% |
| duo | 56.2% | 55.0% | 15.7% |
| black_hat | 4.2% | 5.0% | 19.0% |
| crowbar | 0.8% | 0.0% | 0.0% |
| backdoor | 1.4% | 0.0% | 0.0% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 60.4% | 86.2% | 22.8% |
| ghost_protocol | 0.2% | 0.0% | 0.0% |
| packet_train | 18.8% | 21.2% | 18.1% |
| splitter | 37.8% | 51.2% | 21.7% |

RAM at the boss (installed Daemons when L4 starts): 1x: 3.8%, 2x: 22.8%, 3x: 73.4%  -> RAM full (3/3) in **73.4%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 41.2% | 20.4% |
| recycler | 6.2% | 11.4% |
| lockpick | 13.8% | 15.9% |
| payload | 36.2% | 18.0% |
| shielded_chip | 10.0% | 17.8% |
| breaker | 25.0% | 28.2% |
| wide_net | 1.2% | 12.5% |
| surge_chip | 0.0% | 0.0% |
| chameleon | 1.2% | 12.5% |
| glass_cannon | 0.0% | 0.0% |

Winning decks with a Rare special card: 1.2%. Winning jobs: avg final deck size 19.8.
Highest Hand Score / median Hand Score in winning jobs: median 4.3x, p10 2.7x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 324 | 92 | 28.4% | 169 (94.7%) | 410 (78.3%) |
| sentry | 1 | 318 | 97 | 30.5% | 165 (92.1%) | 365 (80.3%) |
| tarpit | 1 | 300 | 98 | 32.7% | 166 (92.8%) | 393 (79.9%) |
| barrier | 2 | 689 | 169 | 24.5% | 264 (53.0%) | 372 (65.3%) |
| scrambler | 2 | 784 | 167 | 21.3% | 278 (47.8%) | 378 (66.9%) |
| leech | 2 | 674 | 178 | 26.4% | 262 (55.3%) | 393 (64.1%) |
| wraith | 3 | 0 | 0 | n/a | 0 (n/a) | 447 (51.2%) |
| kill_switch | 3 | 2 | 0 | 0.0% | 0 (n/a) | 256 (44.9%) |
| black_ice | 3 | 1529 | 64 | 4.2% | 338 (23.7%) | 0 (n/a) |

Subroutines fired: DRAIN 784 (53 broken), FEEDBACK 2203 (153 broken), HUNT 318 (22 broken), LOCKOUT 300 (202 broken), QUARANTINE 1529 (450 broken), SCRAMBLE 784 (531 broken), SHRED 1013 (648 broken), SIPHON 674 (481 broken), SUIT_LOCK 689 (74 broken), THROTTLE 318 (228 broken), SEVER 2 (2 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 753 / 377 | 65.4% | n/a | n/a | n/a |
| L2 | 1698 / 354 | 64.4% | 2.8% | 0.0% | 57.4% |
| L3 | 2185 / 95 | 19.7% | 11.0% | 1.0% | 61.6% |
| L4 | 1666 / 70 | 12.7% | 15.2% | 0.7% | 67.2% |

Scrape payments: 865 total (864 on the Main Server, 1 on Databases); **5.5% on the last run**. Salvage: 499 drops, 355 played.
Rejected commands (must be 0): 0
