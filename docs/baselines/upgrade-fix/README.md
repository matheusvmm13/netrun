# Upgrade fix baselines

Demo rules of route version 12, 500 Jobs per bot from seed 100000, never jacking out, with assumed timing hit rates (gold / green / red: novice 10 / 35 / 15%, skilled 40 / 40 / 4%). "Before" is commit 6afe113, where upgrading a second Script of a build added more than one level. "After" adds exactly one.

| Measure | Skilled, before | Skilled, after | Novice, before | Novice, after |
|---|---|---|---|---|
| Jobs won | 88.8% | 89.2% | 17.4% | 15.0% |
| Script upgrades per Job | 3.14 | 2.99 | 1.74 | 1.64 |
| Cleared Server 4 (of reached) | 90.1% | 90.3% | 25.9% | 22.5% |

The win rate changes are within the sampling error of about 3 points.

Made with `MODE=demo JACK_OUT=never JOBS=500 SEED=100000 tools/run_sim.sh`, with `BOT=novice BOT_OPTS="tap_green=35,tap_gold=10,tap_red=15"` and `BOT=heuristic BOT_OPTS="tap_green=40,tap_gold=40,tap_red=4"`.
