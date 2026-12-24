class_name Extraction
extends RefCounted
## What Jacking Out secures and what the next Server pays. The hub, the sim and the tests read the same numbers.

## First route version where unspent Creds count and Central Vault pays more.
const VERSION := 8
static var VAULT_REWARD := 14
## Secure Archives since route version 10: its target doubles, so it pays more.
static var ARCHIVES_REWARD := 10


static func active(job: JobState) -> bool:
	return Rewards.active(job) and job.route_version >= VERSION


## Rewards from cleared Servers, plus the Creds still held.
static func payout(job: JobState) -> int:
	return job.clear_rewards + unspent(job)


static func unspent(job: JobState) -> int:
	return job.creds if active(job) else 0


static func base_reward(job: JobState, server: int) -> int:
	if active(job) and server == LevelTable.FINAL_LEVEL:
		return VAULT_REWARD
	if ScriptUpgrades.active(job) and server == LevelTable.FINAL_LEVEL - 1:
		return ARCHIVES_REWARD
	return int(LevelTable.level(server)["reward"])


## Payout from the next clear reward with no spare Runs, before any Creds spent or lost on the way. A clear reward is also paid in Creds,
## so it counts twice while those Creds stay unspent.
static func next_gain(job: JobState) -> int:
	return base_reward(job, job.level_number + 1) * (2 if active(job) else 1)
