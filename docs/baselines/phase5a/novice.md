The demo with all ten special cards and Purge in the Market: `MODE=demo BOT=novice JACK_OUT=never JOBS=500 SEED=100000 tools/run_sim.sh`.


### Bot `novice`: 500 jobs

- Job win rate: **30.0%** (95% CI +-4.0)

| Level | Reached | Cleared (of reached) | Avg runs used (cleared) | Avg unused runs (cleared) | Final score / target p10-p50-p90 | Hand Score p10 / p50 / p90 / max |
|---|---|---|---|---|---|---|
| L1 | 100.0% | 99.8% (499/500) | 2.53 | 3.47 | 1.05 - 1.31 - 1.82 | 84 / 272 / 488 / 1118 |
| L2 | 99.8% | 89.4% (446/499) | 3.97 | 2.03 | 0.98 - 1.12 - 1.50 | 84 / 224 / 504 / 1590 |
| L3 | 89.2% | 74.4% (332/446) | 4.33 | 1.67 | 0.77 - 1.08 - 1.35 | 100 / 277 / 662 / 1920 |
| L4 | 66.4% | 45.2% (150/332) | 4.12 | 1.88 | 0.43 - 1.03 - 1.29 | 105 / 295 / 696 / 1890 |

Cumulative job win from per-level rates: 30.0%

**Extraction** (Payout = rewards from cleared Servers plus unspent Creds, kept by Jacking Out or winning; ± is the 95% range)

- Secured a Payout: **30.0 ±4.0%** of Jobs (won 30.0 ±4.0%, Jacked Out 0.0 ±0.0%)
- Jack Out layer: after L1 0.0 ±0.0%, after L2 0.0 ±0.0%, after L3 0.0 ±0.0%
- Lost the Payout: to Trace 34.8 ±4.2%, out of Runs 35.2 ±4.2%, other 0.0 ±0.0%
- Average Payout secured: **18.31 ±2.47** over all Jobs, 61.02 over Jobs that secured one
- Creds per Job: 14.2 earned before the Market, 10.0 after it, 0.0 from selling Daemons, 12.1 spent; 25.0 unspent in a secured Payout
- Cleared L2 after going deeper, by Trace at the hub: 0-14 90.1% of 425, 15-29 85.1% of 74
- Cleared L3 after going deeper, by Trace at the hub: 0-14 75.0% of 4, 15-29 85.4% of 144, 30-44 73.1% of 242, 45-59 53.8% of 52, 60+ 25.0% of 4
- Cleared L4 after going deeper, by Trace at the hub: 15-29 66.7% of 6, 30-44 86.3% of 73, 45-59 44.5% of 173, 60+ 7.5% of 80

**Build choices and Databases**

- Build decisions per Job (offers taken or skipped, plus Market buys): **6.8** over all Jobs, 7.6 over Jobs that reached the vault (52.4% of those had 8 or more)
- Breached the Visible Database on Public Gateway: **65.0%** of Jobs
- Cards Purged at the Market: **0.00** per Job that reached it
- Held a special card or Daemon when the Market opened: **99.8%** of Jobs that reached it
- Offers taken: jack_in 80.8% of 500, clear 79.7% of 1277, database 79.3% of 802
- Databases breached per Job: visible 1.30, encrypted 0.12, hidden 0.20

**Trace and Interrupts**

- Trace from Runs: L1 4.0 per Run, 10.1 per Server, L2 5.9 per Run, 24.7 per Server, L3 6.2 per Run, 29.6 per Server, L4 9.6 per Run, 43.0 per Server
- Trace per Job by source (discards, rewards and cooling not included): Barrier +1.6, Black Ice +4.1, Kill Switch +0.0, Leech +1.4, Scrambler +1.5, Security +6.0, Sentry +1.9, Server +80.2, Signal Filter -7.2, Tarpit +0.2, Tripwire +0.2
- Interrupts per Job: 10.9 granted, 5.2 used on an ICE effect, 0.17 suppressed by ICE
- Security: L2 fired 51.9%, cancelled 41.7%, over before Run 3 6.4%; L3 fired 93.3%, cancelled 2.7%, over before Run 3 4.0%; L4 fired 95.8%, cancelled 1.2%, over before Run 3 3.0%
- ICE destroyed with Scrape per Job: 1.84

**Daemons** (share of all jobs / of winning jobs that ended with it installed; win rate when owned at end)

| Daemon | In final loadout (all) | In winning jobs | Win rate when owned |
|---|---|---|---|
| overclock | 35.8% | 69.3% | 58.1% |
| cache_line | 25.8% | 38.7% | 45.0% |
| duo | 29.2% | 36.7% | 37.7% |
| black_hat | 28.0% | 47.3% | 50.7% |
| crowbar | 14.0% | 6.7% | 14.3% |
| backdoor | 19.0% | 7.3% | 11.6% |
| spillway | 0.0% | 0.0% | n/a |
| laundromat | 0.0% | 0.0% | n/a |
| overdrive | 0.0% | 0.0% | n/a |
| ghost_protocol | 0.0% | 0.0% | n/a |

RAM at the boss (installed Daemons when L4 starts): 1x: 28.9%, 2x: 58.7%, 3x: 11.4%, 0x: 0.9%  -> RAM full (3/3) in **11.4%** of boss attempts

**Special cards** (share of winning decks containing at least one / win rate when in final deck)

| Card | In winning decks | Win rate when in final deck |
|---|---|---|
| bonus_packet | 49.3% | 33.2% |
| recycler | 65.3% | 31.7% |
| lockpick | 18.0% | 33.8% |
| payload | 28.0% | 32.8% |
| shielded_chip | 20.0% | 29.7% |
| breaker | 45.3% | 37.2% |
| wide_net | 11.3% | 31.5% |
| surge_chip | 13.3% | 37.7% |
| chameleon | 12.7% | 35.8% |
| glass_cannon | 5.3% | 36.4% |

Winning decks with a Rare special card: 18.0%. Winning jobs: avg final deck size 21.5.
Highest Hand Score / median Hand Score in winning jobs: median 2.5x, p10 1.7x (target >= 3x).

**ICE** (runs into a target guarded by it; times paid; paid share of encounters; levels containing it on the Main Server / Databases and clear rate)

| ICE | Tier | Runs into | Paid | Paid / runs | Main Server: levels (clear) | Database: levels (clear) |
|---|---|---|---|---|---|---|
| tripwire | 1 | 315 | 97 | 30.8% | 168 (85.1%) | 403 (80.4%) |
| sentry | 1 | 308 | 91 | 29.5% | 165 (90.3%) | 364 (79.1%) |
| tarpit | 1 | 299 | 111 | 37.1% | 166 (92.8%) | 390 (79.2%) |
| barrier | 2 | 615 | 177 | 28.8% | 263 (57.8%) | 368 (67.9%) |
| scrambler | 2 | 624 | 195 | 31.2% | 271 (60.1%) | 382 (72.0%) |
| leech | 2 | 584 | 167 | 28.6% | 244 (68.4%) | 381 (72.2%) |
| wraith | 3 | 0 | 0 | n/a | 0 (n/a) | 432 (63.0%) |
| kill_switch | 3 | 1 | 0 | 0.0% | 0 (n/a) | 237 (64.1%) |
| black_ice | 3 | 1270 | 81 | 6.4% | 332 (45.2%) | 0 (n/a) |

Subroutines fired: DRAIN 624 (73 broken), FEEDBACK 1854 (150 broken), HUNT 308 (29 broken), LOCKOUT 299 (217 broken), QUARANTINE 1270 (391 broken), SCRAMBLE 624 (445 broken), SEVER 1 (1 broken), SHRED 930 (586 broken), SIPHON 584 (408 broken), SUIT_LOCK 615 (81 broken), THROTTLE 308 (203 broken); SEVER cancellations: 0

| Level | Runs into Main / Database | Jobs-levels with >=1 breach | Runs with ICE: avg Hand Score lost | 25% floor triggered | Main Server ICE levels where Scrape was paid |
|---|---|---|---|---|---|
| L1 | 858 / 409 | 69.0% | n/a | n/a | n/a |
| L2 | 1735 / 354 | 64.3% | 3.7% | 0.0% | 59.9% |
| L3 | 2092 / 30 | 6.5% | 9.9% | 0.3% | 69.3% |
| L4 | 1451 / 32 | 5.7% | 14.9% | 0.5% | 69.3% |

Scrape payments: 919 total (919 on the Main Server, 0 on Databases); **3.4% on the last run**. Salvage: 501 drops, 363 played.
Rejected commands (must be 0): 0
