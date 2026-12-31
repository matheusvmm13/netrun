class_name DsMap
extends RefCounted
## The network as a graph. Vertices carry a tile position for drawing; edges carry state.

const BLOCKING: Array[StringName] = [&"firewall", &"ice"]

## id -> {type, pos (tiles), cell (lattice), seen, visited, done, hidden, data}
var nodes: Array = []
## "a-b" (a < b) -> {a, b, hidden, original, cut}
var edges: Dictionary = {}


static func key(a: int, b: int) -> String:
	return "%d-%d" % [mini(a, b), maxi(a, b)]


func add_node(type: StringName, cell: Vector2i, pos: Vector2i) -> int:
	nodes.append({"type": type, "cell": cell, "pos": pos, "seen": false, "visited": false,
		"done": false, "hidden": false, "vuln": -1, "data": {}})
	return nodes.size() - 1


func add_edge(a: int, b: int, hidden := false, original := true) -> void:
	edges[key(a, b)] = {"a": mini(a, b), "b": maxi(a, b), "hidden": hidden, "original": original, "cut": false}


func has_link(a: int, b: int) -> bool:
	var k := key(a, b)
	return edges.has(k) and not edges[k].cut and not edges[k].hidden


## Usable neighbours, ordered by id so every search is deterministic.
func neighbors(id: int, include_hidden := false) -> Array[int]:
	var out: Array[int] = []
	for k in edges:
		var e: Dictionary = edges[k]
		if e.cut or (e.hidden and not include_hidden):
			continue
		if e.a == id:
			out.append(e.b)
		elif e.b == id:
			out.append(e.a)
	out.sort()
	return out


## Uncleared security: you can breach it but not pass through it.
func blocks(id: int) -> bool:
	return BLOCKING.has(nodes[id].type) and not nodes[id].done


## Step counts from `from`. With `secured`, uncleared security ends a route; `known` limits to seen nodes.
func distances(from: int, secured := false, known := false) -> Dictionary:
	var dist := {from: 0}
	var queue: Array[int] = [from]
	var head := 0
	while head < queue.size():
		var at: int = queue[head]
		head += 1
		if secured and at != from and blocks(at):
			continue
		for next in neighbors(at):
			if dist.has(next) or (known and not nodes[next].seen):
				continue
			dist[next] = dist[at] + 1
			queue.append(next)
	return dist


## Shortest route as node ids after `from`, ending at `to`. Empty when there is none.
func path(from: int, to: int, secured := false, known := false) -> Array[int]:
	var out: Array[int] = []
	if from == to:
		return out
	var prev := {from: -1}
	var queue: Array[int] = [from]
	var head := 0
	while head < queue.size():
		var at: int = queue[head]
		head += 1
		if at == to:
			break
		if secured and at != from and blocks(at):
			continue
		for next in neighbors(at):
			if prev.has(next) or (known and not nodes[next].seen):
				continue
			prev[next] = at
			queue.append(next)
	if not prev.has(to):
		return out
	var step := to
	while step != from:
		out.push_front(step)
		step = prev[step]
	return out


func connected(a: int, b: int) -> bool:
	return a == b or distances(a).has(b)


func node_at_cell(cell: Vector2i) -> int:
	for i in nodes.size():
		if nodes[i].cell == cell:
			return i
	return -1


## LINK eligibility by geometry: same row or column, within reach, nothing in between, no live link.
func linkable(a: int, b: int) -> bool:
	if a == b or has_link(a, b):
		return false
	var ca: Vector2i = nodes[a].cell
	var cb: Vector2i = nodes[b].cell
	var d := cb - ca
	if d.x != 0 and d.y != 0:
		return false
	var steps := absi(d.x + d.y)
	if steps > DsBalance.LINK_REACH:
		return false
	for i in range(1, steps):
		if node_at_cell(ca + d / steps * i) >= 0:
			return false
	return true


## Orthogonal tile polyline between two vertices (a Z bend when they are not aligned).
func route_points(a: int, b: int) -> PackedVector2Array:
	var lo: Vector2i = nodes[mini(a, b)].pos
	var hi: Vector2i = nodes[maxi(a, b)].pos
	var out := PackedVector2Array([Vector2(lo)])
	if lo.x != hi.x and lo.y != hi.y:
		if absi(hi.x - lo.x) >= absi(hi.y - lo.y):
			var mid := float(lo.x + hi.x) / 2.0
			mid = floorf(mid)
			out.append(Vector2(mid, lo.y))
			out.append(Vector2(mid, hi.y))
		else:
			var mid := floorf(float(lo.y + hi.y) / 2.0)
			out.append(Vector2(lo.x, mid))
			out.append(Vector2(hi.x, mid))
	out.append(Vector2(hi))
	if a > b:
		out.reverse()
	return out


func signature() -> String:
	var parts: PackedStringArray = []
	for n in nodes:
		parts.append("%s@%d,%d/%d%s" % [n.type, n.pos.x, n.pos.y, n.vuln, "h" if n.hidden else ""])
	var keys := edges.keys()
	keys.sort()
	for k in keys:
		parts.append("%s%s%s" % [k, "h" if edges[k].hidden else "", "x" if edges[k].cut else ""])
	return ";".join(parts)
