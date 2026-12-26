class_name TargetNode
extends RefCounted
## The Main Server or a Database: something a run can be aimed at.

const MAIN_ID: int = 0
const VISIBLE: StringName = &"visible"
const ENCRYPTED: StringName = &"encrypted"
const HIDDEN: StringName = &"hidden"

var kind: StringName = &"database"
var sync_ready := false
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
## Demo Database category. Empty on the Main Server and on older Jobs.
var category: StringName = &""
## An Encrypted Database is on the board but cannot be targeted until its condition is met.
var locked: bool = false
## Breaching this Database before Run 3 cancels the Server's Security.
var marked: bool = false


func is_open() -> bool:
	return discovered and not locked and not consumed

func find_ice(ice_uid: int) -> IceInstance:
	for i in ice:
		if i.uid == ice_uid:
			return i
	return null
