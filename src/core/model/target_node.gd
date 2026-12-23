class_name TargetNode
extends RefCounted
## The Main Server or a Database: something a run can be aimed at.

const MAIN_ID: int = 0

var uid: int = 0
var is_main: bool = false
var node_name: String = ""
var tier: int = 0
## Base defense (Databases), before Daemon modifiers.
var defense: int = 0
var ice: Array[IceInstance] = []
var consumed: bool = false
## False until Probe or a discovery condition reveals this Database.
var discovered: bool = true
## Demo condition id that reveals this Database. Empty when already known or unused.
var discover_when: String = ""

func find_ice(ice_uid: int) -> IceInstance:
	for i in ice:
		if i.uid == ice_uid:
			return i
	return null
