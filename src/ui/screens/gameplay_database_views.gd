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
		apply(node, target, level.target_score)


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
		if target == null or target.consumed or target.category == TargetNode.HIDDEN and not target.discovered \
				or (target.category == &"" and not target.discovered and target.discover_when != ""):
			node.visible = false
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			continue
		var was_hidden := not node.visible or node.is_offline()
		apply(node, target, level.target_score, revealed_uids.has(target.uid))
		if was_hidden and discovered_uids.has(target.uid):
			node.play_discovered()


static func apply(node: DatabaseNode, target: TargetNode, target_score: int, reveal_ice := true) -> void:
	node.node_name = "Database"
	node.tier = target.tier
	node.target = target_score
	if target.category == TargetNode.HIDDEN and not target.discovered:
		node.set_guards([])
		node.set_probe_state(DatabaseNode.ProbeState.OFFLINE)
		node.visible = false
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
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
	if target.locked:
		node.visible = true
		node.mouse_filter = Control.MOUSE_FILTER_STOP
		node.lock_hint = DiscoveryRules.partial(target.discover_when)
		node.set_guards([])
		node.set_probe_state(DatabaseNode.ProbeState.LOCKED)
		return
	node.visible = true
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.lock_hint = ""
	node.set_probe_state(DatabaseNode.ProbeState.ONLINE)
	node.set_guards(target.ice if reveal_ice else [])
