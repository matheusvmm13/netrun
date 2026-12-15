class_name Settlement
extends RefCounted
## Turn step 7 outcome for one Scrape choice.

var valid: bool = true
var paid_uids: Array[int] = []
var cost: int = 0
var net: int = 0
var is_database: bool = false
var defense: int = 0
var breach: bool = false
## Points added to the Main Server score (Net Score, or the overflow of a breached Database).
var main_gain: int = 0
var overflow: int = 0
var creds_gain: int = 0
var extra_data: int = 0

func signature() -> String:
	return "%d|%d|%d|%d|%d" % [cost, net, 1 if breach else 0, main_gain, creds_gain]
