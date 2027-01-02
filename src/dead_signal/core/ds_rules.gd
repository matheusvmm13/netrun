class_name DsRules
extends RefCounted
## One Protocol Combat configuration: the numbers a run, the Combat Lab and the simulation share.

const PRESETS: Array[StringName] = [&"micro", &"compact", &"tactical", &"extended", &"classic"]
## preset: cards drawn, execution registers, starting bandwidth, target scale per Sync variant [direct, progressive]
const TABLE := {
	&"micro": {"name": "MICRO", "hand": 5, "registers": 3, "bandwidth": 6, "scale": [0.55, 0.50]},
	&"compact": {"name": "COMPACT", "hand": 6, "registers": 4, "bandwidth": 8, "scale": [0.85, 0.75]},
	&"tactical": {"name": "TACTICAL", "hand": 7, "registers": 4, "bandwidth": 8, "scale": [1.0, 0.85]},
	&"extended": {"name": "EXTENDED", "hand": 7, "registers": 5, "bandwidth": 10, "scale": [1.25, 1.1]},
	&"classic": {"name": "CLASSIC", "hand": 8, "registers": 5, "bandwidth": 10, "scale": [1.4, 1.2]},
}
const SYNC_NAMES := {&"direct": "DIRECT", &"progressive": "PROGRESSIVE"}

var preset_id: StringName = &"tactical"
var sync: StringName = &"direct"
var values := 9
var protocols := 3
var hand_size := 7
var registers := 4
var bandwidth := 8
var discards := 2
var vuln_bonus := DsBalance.VULN_BONUS ## 0 switches vulnerabilities off
var wild_one := false ## Experimental: a printed 1 copies another card's value for REP
var modifiers_on := true ## Advanced security and ICE carry one restriction
var daemons_off: Array[StringName] = []
var kind_scale := {} ## per-enemy target multipliers, for balance trials


static func preset(id: StringName = &"tactical", p_sync: StringName = &"direct") -> DsRules:
	var r := DsRules.new()
	var row: Dictionary = TABLE.get(id, TABLE[&"tactical"])
	r.preset_id = id if TABLE.has(id) else &"tactical"
	r.sync = p_sync
	r.hand_size = row.hand
	r.registers = row.registers
	r.bandwidth = row.bandwidth
	return r


func copy() -> DsRules:
	var r := DsRules.new()
	for p in ["preset_id", "sync", "values", "protocols", "hand_size", "registers", "bandwidth",
			"discards", "vuln_bonus", "wild_one", "modifiers_on"]:
		r.set(p, get(p))
	r.daemons_off.assign(daemons_off)
	r.kind_scale = kind_scale.duplicate()
	return r


func preset_name() -> String:
	return TABLE[preset_id].name


func target_scale() -> float:
	return TABLE[preset_id].scale[0 if sync == &"direct" else 1]
