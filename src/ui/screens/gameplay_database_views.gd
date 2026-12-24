class_name GameplayDatabaseViews
extends RefCounted
## Keeps the three DatabaseNode views aligned with LevelState (presentation only).


func wire(nodes: Array[DatabaseNode], level: LevelState, on_select: Callable) -> void:
	for node in nodes:
		for conn in node.selected.get_connections():
			node.selected.disconnect(conn["callable"])
		node.visible = false
		node.target_uid = 0
		node.set_probe_state(DatabaseNode.ProbeState.ONLINE)
	for i in mini(level.databases.size(), nodes.size()):
		var node := nodes[i]
		var target: TargetNode = level.databases[i]
		node.target_uid = target.uid
		node.selected.connect(on_select.bind(target.uid))
		apply(node, target, level.target_score, true, _alert(level, target))


func refresh(nodes: Array[DatabaseNode], level: LevelState, discovered_uids: Array = [], revealed_uids: Dictionary = {}) -> void:
	for node in nodes:
		if node.target_uid == 0:
			node.visible = false
			continue
		var target: TargetNode = null
		for d in level.databases:
			if d.uid == node.target_uid:
				target = d
				break
		if target == null or target.consumed or (not target.discovered and target.discover_when != ""):
			node.visible = false
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			continue
		var was_hidden := not node.visible or node.is_offline() or node.is_locked()
		apply(node, target, level.target_score, revealed_uids.has(target.uid), _alert(level, target))
		if was_hidden and discovered_uids.has(target.uid):
			node.play_discovered()


## The penalty this Database can still cancel, or nothing.
static func _alert(level: LevelState, target: TargetNode) -> String:
	return Protocols.ALERTS[level.index - 1] if Protocols.security_node(level) == target else ""


static func apply(node: DatabaseNode, target: TargetNode, target_score: int, reveal_ice := true, alert := "") -> void:
	node.security_alert = alert
	node.node_name = "Database"
	node.tier = target.tier
	node.target = target_score
	if not target.discovered:
		node.set_guards([])
		node.set_probe_state(DatabaseNode.ProbeState.OFFLINE)
		if target.discover_when != "":
			node.visible = false
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			return
		node.visible = true
		node.mouse_filter = Control.MOUSE_FILTER_STOP
		return
	node.visible = true
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	if target.locked:
		node.set_guards([])
		node.lock_hint = DiscoveryRules.partial(target.discover_when)
		node.set_probe_state(DatabaseNode.ProbeState.LOCKED)
		return
	node.set_probe_state(DatabaseNode.ProbeState.ONLINE)
	node.set_guards(target.ice if reveal_ice else [])
