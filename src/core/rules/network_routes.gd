class_name NetworkRoutes
extends RefCounted
## Each cleared server offers two links. Every link rejoins the same market.
const MARKET := "market"
const GHOST := "ghost"
const CACHE := "cache"
const FORKS := [[MARKET, CACHE], [GHOST, CACHE], [GHOST, MARKET]]
const NAMES := {MARKET: "Black Market", GHOST: "Ghost Relay", CACHE: "Encrypted Cache"}
const CREDIT_BONUS := 3
const COOLING := 15
const CACHE_TRACE := 5
const OFFER_SIZE := 3


static func trace_delta(job: JobState, id: String) -> int:
	match id:
		GHOST: return -mini(job.trace, COOLING)
		CACHE: return CACHE_TRACE
	return 0


static func available(job: JobState, id: String) -> bool:
	if job.phase != JobState.Phase.ROUTE or not job.routes:
		return false
	if job.level_number < 1 or job.level_number > FORKS.size():
		return false
	return FORKS[job.level_number - 1].has(id) and job.trace + trace_delta(job, id) < RigRules.LIMIT
