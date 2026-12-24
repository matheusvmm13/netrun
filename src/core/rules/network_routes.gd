class_name NetworkRoutes
extends RefCounted
## Each cleared server offers two links. Every link rejoins the same market.
const MARKET := "market"
const GHOST := "ghost"
const CACHE := "cache"
const FORKS := [[MARKET, CACHE], [GHOST, CACHE], [GHOST, MARKET]]
const NAMES := {MARKET: "Black Market", GHOST: "Ghost Relay", CACHE: "Encrypted Cache"}
const VERSION := 10
const MARKET_AFTER_LEVEL := 2


static func deep_dive(job: JobState) -> bool:
	return job.routes and job.route_version >= 4
const OFFER_SIZE := 3


## Original route logs have no version field. Preserve their rewards and Trace costs.
static func credit_bonus(job: JobState) -> int:
	return 1 if job.route_version >= 2 else 3


static func cooling(job: JobState) -> int:
	return 7 if job.route_version >= 2 else 15


static func trace_delta(job: JobState, id: String) -> int:
	match id:
		GHOST: return -mini(job.trace, cooling(job))
		CACHE: return 2 if job.route_version >= 2 else 5
	return 0


static func available(job: JobState, id: String) -> bool:
	if job.phase != JobState.Phase.ROUTE or not job.routes or deep_dive(job):
		return false
	if job.level_number < 1 or job.level_number > FORKS.size():
		return false
	return FORKS[job.level_number - 1].has(id) and job.trace + trace_delta(job, id) < RigRules.LIMIT
