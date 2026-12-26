# Dead Signal · Aurum pilot

Open the project in Godot 4.7.2. Open `res://src/game/aurum_pilot.tscn` and choose **Run Current Scene**. Run Project launches the existing four-server game. The pilot has its own discovery and payout file, `user://aurum_pilot.cfg`. Its rules are opt-in on route version 12.

## First playtest

1. Enter seed **15** and skip the opening Daemon to isolate the suits. The deck has 18 ordinary chips. Each starting hand includes the three tens.
2. Run the Ghost 10 alone against Main. The hidden Compiler appears. Run Force 10 and Logic 10 together against it. Their Echo deals 105, pays 90 Defense, and carries 15 into Main.
3. Choose a destination chip. Rewrite its suit or copy another ordinary chip over it. Compare the suit counts before confirming. The change lasts for this Job and preserves the chip ID. The hand refills after this decision.
4. Reach 450 in six Runs. Take the layer reward and Jack Out to bank the payout or Go Deeper with the same Trace.
5. On Transaction Network, reach 1,100 in six fresh Runs. Breaching the Switch for 330 on Run 1 or 2 cancels Security. Otherwise Run 3 costs one available discard and 3 additional Trace. Acknowledge the warning to continue.
6. Aim at the Relay for optional SYNC on its first attempt. Press Run on gold for +20% or green for +10%. Missing carries no penalty. Reduced motion or timing off grants +5%. Breaking 220 Defense removes 8 Trace only after surviving the Run. At 100 Trace the Job is already lost.

A side target must break in a single Run. The Main Server keeps accumulated damage. The pilot uses existing disk sprites with role labels. Side target roles are fixed for this experiment.

## Balance check

A local stress test on seeds 1–100 reached the second layer 100 times and won 92 times. The bot skipped Jack In, took the first clear reward, selected the highest-scoring candidate from PlayFinder against Main, and paid no Scrape. No side targets or discards were used. This bot can inspect combinations and defensive effects unavailable to a player before committing. Its results cannot predict player win rates.

For each human playtest, record seed, layer, Runs left, Trace, optional targets attempted, and what the player expected to gain. Compare main-only play with early Compiler use. If players consistently ignore side targets, test their opportunity cost before increasing both score targets.

Run focused checks with `tools/test.sh res://tests/core/aurum_pilot_test.gd`. The seed 15 regression plays through both layers using public commands.
