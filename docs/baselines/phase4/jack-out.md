# Jack Out policies, demo rules, 500 seeds from 100000

Worked out from the 1,000 Jobs in `heuristic.md` and `novice.md`: each Job's Trace and Payout were recorded at every hub, and each policy was applied to those records. A Job is identical up to the exit, so this matches playing each policy. `BOT=novice JACK_OUT=stakes` was also played in full to check it.

`stakes` leaves when the hub's own numbers make going deeper a losing bet. `careful` wants going deeper to look 25% better. ± is the 95% range.

| Bot | Policy | Secured a Payout | after L1 | after L2 | after L3 | Won | Lost | Avg Payout (all Jobs) |
|---|---|---|---|---|---|---|---|---|
| heuristic | never | 91.4 ±2.5% | 0.0 ±0.0% | 0.0 ±0.0% | 0.0 ±0.0% | 91.4 ±2.5% | 8.6 ±2.5% | 63.16 ±1.79 |
| heuristic | after1 | 100.0 ±0.0% | 100.0 ±0.0% | 0.0 ±0.0% | 0.0 ±0.0% | 0.0 ±0.0% | 0.0 ±0.0% | 20.36 ±0.18 |
| heuristic | after2 | 99.2 ±0.8% | 0.0 ±0.0% | 99.2 ±0.8% | 0.0 ±0.0% | 0.0 ±0.0% | 0.8 ±0.8% | 35.37 ±0.45 |
| heuristic | after3 | 97.4 ±1.4% | 0.0 ±0.0% | 0.0 ±0.0% | 97.4 ±1.4% | 0.0 ±0.0% | 2.6 ±1.4% | 35.03 ±0.66 |
| heuristic | trace30 | 98.6 ±1.0% | 0.0 ±0.0% | 29.2 ±4.0% | 61.6 ±4.3% | 7.8 ±2.4% | 1.4 ±1.0% | 37.96 ±1.14 |
| heuristic | trace50 | 94.4 ±2.0% | 0.0 ±0.0% | 0.0 ±0.0% | 11.2 ±2.8% | 83.2 ±3.3% | 5.6 ±2.0% | 61.44 ±1.76 |
| heuristic | stakes | 93.8 ±2.1% | 0.0 ±0.0% | 0.0 ±0.0% | 7.4 ±2.3% | 86.4 ±3.0% | 6.2 ±2.1% | 62.27 ±1.73 |
| heuristic | careful | 96.2 ±1.7% | 0.0 ±0.0% | 33.4 ±4.1% | 14.2 ±3.1% | 48.6 ±4.4% | 3.8 ±1.7% | 50.90 ±1.68 |
| novice | never | 31.4 ±4.1% | 0.0 ±0.0% | 0.0 ±0.0% | 0.0 ±0.0% | 31.4 ±4.1% | 68.6 ±4.1% | 19.62 ±2.57 |
| novice | after1 | 99.8 ±0.4% | 99.8 ±0.4% | 0.0 ±0.0% | 0.0 ±0.0% | 0.0 ±0.0% | 0.2 ±0.4% | 18.65 ±0.30 |
| novice | after2 | 90.2 ±2.6% | 0.0 ±0.0% | 90.2 ±2.6% | 0.0 ±0.0% | 0.0 ±0.0% | 9.8 ±2.6% | 28.90 ±0.93 |
| novice | after3 | 70.8 ±4.0% | 0.0 ±0.0% | 0.0 ±0.0% | 70.8 ±4.0% | 0.0 ±0.0% | 29.2 ±4.0% | 23.23 ±1.41 |
| novice | trace30 | 87.2 ±2.9% | 0.0 ±0.0% | 60.2 ±4.3% | 25.6 ±3.8% | 1.4 ±1.0% | 12.8 ±2.9% | 28.90 ±1.17 |
| novice | trace50 | 64.0 ±4.2% | 0.0 ±0.0% | 4.8 ±1.9% | 36.8 ±4.2% | 22.4 ±3.7% | 36.0 ±4.2% | 26.98 ±2.15 |
| novice | stakes | 57.6 ±4.3% | 0.0 ±0.0% | 4.8 ±1.9% | 26.8 ±3.9% | 26.0 ±3.8% | 42.4 ±4.3% | 26.24 ±2.28 |
| novice | careful | 74.2 ±3.8% | 0.0 ±0.0% | 32.8 ±4.1% | 27.4 ±3.9% | 14.0 ±3.0% | 25.8 ±3.8% | 27.98 ±1.75 |
