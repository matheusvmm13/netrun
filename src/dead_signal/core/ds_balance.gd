class_name DsBalance
extends RefCounted
## Every Dead Signal tuning number. All values are initial and meant to be adjusted.

# Map (logical tiles). Vertices sit on a coarse lattice inside the tile grid.
const MAP_W := 32
const MAP_H := 24
const CELL := 4
const VERTICES := 34
const LOOP_EDGES := 9
const HIDDEN_EDGES := 4
const DISCOVERY_RADIUS := 5
const RADAR_BONUS := 2
const SCAN_RADIUS := 9
const LINK_REACH := 2 # lattice cells, straight line
const LOCAL_REACH := 2 # lattice cells around a Router that LINK and CUT can touch

# Trace
const TRACE_BUDGET := 60
const COST_MOVE := 1
const COST_HAND := 1
const COST_LINK := 2
const COST_CUT := 1
const COST_SCAN := 2
const COST_BACKDOOR := 2
const LOCKDOWN_SURCHARGE := 1
const MONITOR_TARGET_BONUS := 30
const REINFORCEMENTS := 2
const LOCKDOWN_EDGES := 2

# Player
const INTEGRITY := 10
const CREDITS := 3
const SLOTS := 6
const HAND_SIZE := 8
const MAX_SELECT := 5

# Encounters: target, hands, discards, credits, integrity lost on failure.
const ENCOUNTERS := {
	&"firewall": {"name": "FIREWALL", "target": 180, "hands": 3, "discards": 2, "credits": 5, "damage": 2},
	&"advanced": {"name": "ADVANCED FIREWALL", "target": 350, "hands": 3, "discards": 2, "credits": 8, "damage": 2},
	&"ice": {"name": "BLACK ICE", "target": 600, "hands": 4, "discards": 2, "credits": 10, "damage": 3},
	&"hunter": {"name": "THE JUDGE", "target": 900, "hands": 5, "discards": 3, "credits": 0, "damage": 99},
}
const JUDGE_REPEAT_FACTOR := 0.5

# Hunter
const HUNTER_PERIOD := 2 # player ticks per step
const PROXY_PERIOD := 3
const HUNTER_FAST_AFTER := 14 # ticks after deployment: one step per tick
const HUNTER_FRENZY_AFTER := 28 # two steps per tick
const HUNTER_RECONNECT := 3
const HUNTER_SPAWN_MIN_STEPS := 4

# Security counts placed by the generator
const FIREWALLS := 7
const ADVANCED := 1
const ICE := 2

# Prices
const PRICE_COMMON := 5
const PRICE_RARE := 9
const PRICE_REMOVE := 3
const PRICE_DUPLICATE := 4
const PRICE_SUIT := 3

const WEAK_FACTOR := 2 # weak-suit cards count their rank this many times
const UPGRADE_POWER := 10
const MIN_DECK := 24
const SAFEHOUSE_HEAL := 4
const SAFEHOUSE_TRACE := 8
const VAULT_CREDITS := 8

# Daemons
const OVERFLOW_RATE := 0.25
const OVERFLOW_CAP := 150
const BLOODSPORT_PER_MISSING := 3
const BACKLASH_STEP := 0.25
const BACKLASH_CAP := 1.5
const ZERO_DAY_FACTOR := 3.0
const TWIN_FACTOR := 2.0
const GHOST_EVERY := 4
const TUNNEL_EVERY := 10
const PROTOCOL_CLUBS := 3
const PROTOCOL_REFUND := 2
