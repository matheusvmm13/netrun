# Rebalance baselines

Demo rules of route version 11, 500 Jobs per bot from seed 100000, never jacking out. The files come from `tools/baseline.sh`. The Jack Out comparison was not run.

The old numbers below are 200 Jobs per bot from the same first seed, on the version 10 rules with the same measurements.

| Measure | Skilled, before | Skilled, now | Novice, before | Novice, now |
|---|---|---|---|---|
| Jobs won | 99.0% | 87.0% | 41.0% | 16.0% |
| Power from Daemons on Server 4 | 53.3% | 40.8% | 60.6% | 43.0% |
| Hands on Server 2 with a build of 2 or more matching pieces | 14.3% | 32.9% | 0.9% | 9.1% |
| Hands on Server 3 with a build of 2 or more matching pieces | 83.0% | 85.6% | 17.0% | 38.7% |
| Hands on Server 4 with a build of 2 or more matching pieces | 88.9% | 94.9% | 28.4% | 71.5% |
| Hands with 3 or more cards of one protocol scoring, Server 4 | 28.7% | 50.3% | 31.4% | 55.5% |

A piece is a Daemon or an upgrade for the kind of Script the Job plays most. A Signal Splitter counts one extra card, which is part of the last row's rise.
The novice bot now likes offers with the FITS YOUR BUILD tag, so a small part of its change is the bot itself. 86% of its wins hold Overdrive, above the 70% limit in the plan. The skilled bot is at 61%.
