class_name DsMapGen
extends RefCounted
## Deterministic network generation. Invalid maps are rerolled from the next stream of the same seed.

const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const COLS := DsBalance.MAP_W / DsBalance.CELL
const ROWS := DsBalance.MAP_H / DsBalance.CELL
const MAX_ATTEMPTS := 40


static func generate(run_seed: int) -> DsMap:
	for attempt in MAX_ATTEMPTS:
		var rng := Pcg32.new()
		rng.seed_with(run_seed, 1000 + attempt)
		var map := _build(rng)
		if validate(map).is_empty():
			return map
	push_error("Dead Signal: no valid map for seed %d" % run_seed)
	return null


static func _shuffle(rng: Pcg32, items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.bounded(i + 1)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp


static func _add_at(map: DsMap, rng: Pcg32, cell: Vector2i) -> int:
	var jitter := Vector2i(rng.range_int(-1, 1), rng.range_int(-1, 0))
	var pos := cell * DsBalance.CELL + Vector2i(2, 2) + jitter
	return map.add_node(&"relay", cell, pos)


static func _inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < COLS and cell.y < ROWS


static func _build(rng: Pcg32) -> DsMap:
	var map := DsMap.new()
	var start := Vector2i(0, rng.range_int(1, ROWS - 2))
	_add_at(map, rng, start)
	# Spanning tree grown from the entry: connected by construction.
	while map.nodes.size() < DsBalance.VERTICES:
		var frontier: Array = []
		for i in map.nodes.size():
			for d in DIRS:
				var cell: Vector2i = map.nodes[i].cell + d
				if _inside(cell) and map.node_at_cell(cell) < 0:
					frontier.append([i, cell])
		# Favour recent vertices so the tree grows branches instead of a blob.
		var from: int = frontier.size() - 1 - mini(rng.bounded(frontier.size()), rng.bounded(frontier.size()))
		var pick: Array = frontier[from]
		var id := _add_at(map, rng, pick[1])
		map.add_edge(pick[0], id)
	# Loops.
	var spare := _unlinked_neighbors(map)
	_shuffle(rng, spare)
	var loops := 0
	while loops < DsBalance.LOOP_EDGES and not spare.is_empty():
		var pair: Array = spare.pop_back()
		map.add_edge(pair[0], pair[1])
		loops += 1
	# Hidden shortcuts.
	var hidden := 0
	while hidden < DsBalance.HIDDEN_EDGES and not spare.is_empty():
		var pair: Array = spare.pop_back()
		map.add_edge(pair[0], pair[1], true)
		hidden += 1
	_assign_types(map, rng)
	return map


static func _unlinked_neighbors(map: DsMap) -> Array:
	var out: Array = []
	for i in map.nodes.size():
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var j := map.node_at_cell(map.nodes[i].cell + d)
			if j >= 0 and not map.edges.has(DsMap.key(i, j)):
				out.append([i, j])
	return out


static func _assign_types(map: DsMap, rng: Pcg32) -> void:
	var depth := map.distances(0)
	map.nodes[0].type = &"entry"
	var free: Array = range(1, map.nodes.size())
	_shuffle(rng, free)
	var take := func(filter: Callable) -> int:
		for i in free.size():
			if filter.call(free[i]):
				var id: int = free[i]
				free.remove_at(i)
				return id
		return -1
	var dead_end := func(id: int) -> bool: return map.neighbors(id).size() == 1
	var near := func(id: int) -> bool: return depth[id] <= 2
	var early := func(id: int) -> bool: return depth[id] >= 2 and depth[id] <= 4
	var deep := func(id: int) -> bool: return depth[id] >= 5
	var mid := func(id: int) -> bool: return depth[id] >= 3
	var any := func(_id: int) -> bool: return true
	var put := func(type: StringName, filters: Array) -> int:
		for f: Callable in filters:
			var id: int = take.call(f)
			if id >= 0:
				map.nodes[id].type = type
				return id
		return -1

	var vault: int = put.call(&"vault", [func(id): return dead_end.call(id) and deep.call(id), deep, mid])
	# The vault sits behind ICE on every ordinary route.
	for guard in map.neighbors(vault):
		if guard != 0 and free.has(guard):
			map.nodes[guard].type = &"ice"
			free.erase(guard)
	put.call(&"cache", [near, early])
	put.call(&"firewall", [func(id): return depth[id] >= 1 and depth[id] <= 2, early])
	put.call(&"router", [early])
	put.call(&"workshop", [early, mid])
	put.call(&"market", [mid])
	for i in 3:
		put.call(&"cache", [dead_end, mid])
	for i in 2:
		put.call(&"cache", [any])
	for i in 3:
		put.call(&"router", [mid, any])
	put.call(&"market", [deep, any])
	put.call(&"workshop", [deep, any])
	for i in 2:
		put.call(&"scanner", [mid, any])
		put.call(&"safehouse", [mid, any])
	var ice_count := 0
	for n in map.nodes:
		if n.type == &"ice":
			ice_count += 1
	for i in maxi(0, DsBalance.ICE - ice_count):
		put.call(&"ice", [deep, mid])
	for i in DsBalance.ADVANCED:
		var id: int = put.call(&"firewall", [deep, mid])
		if id >= 0:
			map.nodes[id].data["advanced"] = true
	for i in DsBalance.FIREWALLS - 1:
		put.call(&"firewall", [mid, any])
	# Secrets: up to two dead-end relays or caches that only a scan shows.
	var secrets := 0
	for id in range(1, map.nodes.size()):
		var n: Dictionary = map.nodes[id]
		if secrets < 2 and map.neighbors(id).size() == 1 and depth[id] >= 3 and (n.type == &"relay" or n.type == &"cache"):
			n.hidden = true
			n.type = &"cache"
			for k in map.edges:
				var e: Dictionary = map.edges[k]
				if e.a == id or e.b == id:
					e.hidden = true
			secrets += 1
	for n in map.nodes:
		if n.type == &"firewall" or n.type == &"ice" or n.type == &"relay":
			n.vuln = rng.bounded(4)


## Problems with a map; empty means playable.
static func validate(map: DsMap) -> Array[String]:
	var bad: Array[String] = []
	var full := map.distances(0)
	for i in map.nodes.size():
		if not full.has(i) and not map.nodes[i].hidden:
			bad.append("vertex %d is cut off" % i)
	var count := {}
	for n in map.nodes:
		count[n.type] = count.get(n.type, 0) + 1
	var security: int = count.get(&"firewall", 0) + count.get(&"ice", 0)
	if security < 8 or security > 12:
		bad.append("security count %d" % security)
	for type: StringName in [&"cache", &"workshop", &"market", &"router", &"scanner", &"vault", &"safehouse"]:
		if count.get(type, 0) == 0:
			bad.append("no %s" % type)
	var interactive: int = map.nodes.size() - int(count.get(&"relay", 0))
	if interactive < 20 or interactive > 30:
		bad.append("%d interactive locations" % interactive)
	# What a player can reach without fighting anything.
	var open := map.distances(0, true)
	var early_reward := false
	var early_fight := false
	var free_sites := 0
	for i in open:
		var n: Dictionary = map.nodes[i]
		if n.type == &"cache" and open[i] <= 4:
			early_reward = true
		if n.type == &"firewall" and not n.data.get("advanced", false) and open[i] <= 4:
			early_fight = true
		if not map.blocks(i):
			free_sites += 1
	if not early_reward:
		bad.append("no early reward")
	if not early_fight:
		bad.append("no early firewall")
	if free_sites < 5:
		bad.append("start is boxed in")
	# Workshop, shop and router must be affordable to reach: at most two firewalls on the way.
	for type: StringName in [&"workshop", &"market", &"router"]:
		var best := 99
		for i in full:
			if map.nodes[i].type != type:
				continue
			var guards := 0
			for step in map.path(0, i):
				if step != i and map.blocks(step):
					guards += 1
			if guards <= 2:
				best = mini(best, full[i])
		if best > DsBalance.TRACE_BUDGET / 4:
			bad.append("%s out of reach" % type)
	# Enough to explore inside the Trace budget, and more than one way to the vault.
	var within := 0
	for i in full:
		if full[i] <= DsBalance.TRACE_BUDGET / 5:
			within += 1
	if within < 24:
		bad.append("only %d vertices within a fifth of the budget" % within)
	var loops := 0
	for k in map.edges:
		if not map.edges[k].hidden:
			loops += 1
	loops -= map.nodes.size() - 1
	if loops < 4:
		bad.append("too few loops")
	return bad
