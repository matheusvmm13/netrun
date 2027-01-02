class_name DsNetView
extends RefCounted
## Netspace: top strip, sidebar, the map and the bottom info bar.

const TILE := 16
const MAP_RECT := Rect2(96, 34, 544, 286)
const WORLD := Vector2(DsBalance.MAP_W * TILE, DsBalance.MAP_H * TILE)

const NAMES := {
	&"entry": ["ENTRY POINT", "Where you jacked in. Holds your first Backdoor."],
	&"relay": ["RELAY", "Plain network hop."],
	&"cache": ["DATA CACHE", "Take one of three rewards."],
	&"firewall": ["FIREWALL", "Blocks passage until breached."],
	&"ice": ["BLACK ICE", "Hard breach. Pays rare software."],
	&"market": ["BLACK MARKET", "Buy Daemons and deck changes."],
	&"workshop": ["WORKSHOP", "Upgrade, remove or copy one card. Single use."],
	&"router": ["ROUTER", "LINK and CUT nearby connections. Plants a Backdoor."],
	&"scanner": ["SCANNER", "Reveals hidden infrastructure on arrival."],
	&"vault": ["VAULT", "Rare software under guard."],
	&"safehouse": ["SAFEHOUSE", "Restore integrity or lower Trace. Single use."],
}


static func node_colour(n: Dictionary) -> Color:
	if n.done and n.type != &"firewall" and n.type != &"ice":
		return DsPalette.INACTIVE
	match n.type:
		&"firewall", &"ice":
			return DsPalette.INACTIVE if n.done else DsPalette.DANGER
		&"cache", &"vault", &"market":
			return DsPalette.GOLD
		&"router", &"scanner", &"entry":
			return DsPalette.PLAYER
		&"workshop":
			return DsPalette.RARE
		&"safehouse":
			return DsPalette.POSITIVE
	return DsPalette.MUTED


## Screen position of the map's (0,0) tile.
static func camera(g: DsGame) -> Vector2:
	var focus := player_world(g)
	var limit := (WORLD - MAP_RECT.size).max(Vector2.ZERO)
	var want := focus - MAP_RECT.size / 2.0
	g.pan = g.pan.clamp(-want, limit - want) if limit != Vector2.ZERO else Vector2.ZERO
	var cam := (want + g.pan).clamp(Vector2.ZERO, limit)
	if WORLD.x < MAP_RECT.size.x:
		cam.x = -(MAP_RECT.size.x - WORLD.x) / 2.0
	return (MAP_RECT.position - cam).floor()


static func world(tile: Vector2) -> Vector2:
	return tile * TILE + Vector2(8, 8)


static func along(points: PackedVector2Array, t: float) -> Vector2:
	var total := 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	var left := total * t
	for i in points.size() - 1:
		var seg := points[i].distance_to(points[i + 1])
		if left <= seg and seg > 0.0:
			return points[i].lerp(points[i + 1], left / seg)
		left -= seg
	return points[points.size() - 1]


static func player_world(g: DsGame) -> Vector2:
	if g.anim_t < 1.0 and g.anim_points.size() > 1:
		return world(along(g.anim_points, g.anim_t))
	return world(Vector2(g.run.map.nodes[g.run.player].pos))


static func draw(g: DsGame) -> void:
	var origin := camera(g)
	_board(g, origin)
	_links(g, origin)
	_nodes(g, origin)
	_actors(g, origin)
	_effects(g, origin)
	DsHud.top(g)
	DsHud.sidebar(g)
	_bottom(g)
	_overlay_text(g)
	if not g.run.offer.is_empty():
		DsScreens.offer(g)


static func _visible(p: Vector2, margin := 20.0) -> bool:
	return MAP_RECT.grow(margin).has_point(p)


## Motherboard texture: chips and traces where nothing runs. Same seed, same board.
static func _board(g: DsGame, origin: Vector2) -> void:
	var ui := g.ui
	var busy := {}
	for n in g.run.map.nodes:
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				busy[n.pos + Vector2i(dx, dy)] = true
	for tx in DsBalance.MAP_W:
		for ty in DsBalance.MAP_H:
			var p := origin + Vector2(tx, ty) * TILE
			if not _visible(p):
				continue
			var roll := hash(Vector3i(tx, ty, g.run.seed_value)) % 100
			if busy.has(Vector2i(tx, ty)):
				continue
			if roll < 7:
				ui.rect(Rect2(p + Vector2(3, 4), Vector2(10, 8)), DsPalette.CIRCUIT)
				for i in 3:
					ui.rect(Rect2(p + Vector2(4 + i * 3, 2), Vector2(1, 2)), DsPalette.CIRCUIT)
					ui.rect(Rect2(p + Vector2(4 + i * 3, 12), Vector2(1, 2)), DsPalette.CIRCUIT)
			elif roll < 16:
				ui.rect(Rect2(p + Vector2(7, 0), Vector2(1, 9)), DsPalette.CIRCUIT)
				ui.rect(Rect2(p + Vector2(6, 9), Vector2(3, 3)), DsPalette.CIRCUIT)
			elif roll < 24:
				ui.rect(Rect2(p + Vector2(0, 8), Vector2(11, 1)), DsPalette.CIRCUIT)
				ui.rect(Rect2(p + Vector2(11, 7), Vector2(3, 3)), DsPalette.CIRCUIT)
			elif roll < 40:
				ui.rect(Rect2(p + Vector2(7, 7), Vector2(2, 2)), DsPalette.CIRCUIT)


static func polyline(g: DsGame, origin: Vector2, points: PackedVector2Array, width: float, colour: Color) -> void:
	for i in points.size() - 1:
		var a := origin + world(points[i])
		var b := origin + world(points[i + 1])
		var r := Rect2(a.min(b), (b - a).abs()).grow_individual(floorf(width / 2), floorf(width / 2), ceilf(width / 2), ceilf(width / 2))
		g.ui.rect(r.intersection(MAP_RECT), colour)


static func _links(g: DsGame, origin: Vector2) -> void:
	var run := g.run
	var path_keys := {}
	var target := g.selected if g.mode == &"" else -1
	if target < 0 and g.mode == &"" and g.ui.hover_id == "node":
		var h := g.ui.hit_at(g.ui.mouse)
		target = h.get("arg", -1) if h.get("id", "") == "node" else -1
	var route: Array = []
	if not g.queue.is_empty():
		route = g.queue.duplicate()
	elif target >= 0 and target != run.player:
		if run.map.has_link(run.player, target):
			route = [target]
		else:
			route = run.route_to(target).get("path", [])
	var at := run.player
	for next in route:
		path_keys[DsMap.key(at, next)] = true
		at = next
	for k in run.map.edges:
		var e: Dictionary = run.map.edges[k]
		if e.hidden or not (run.map.nodes[e.a].seen or run.map.nodes[e.b].seen):
			continue
		var points := run.map.route_points(e.a, e.b)
		var both: bool = run.map.nodes[e.a].seen and run.map.nodes[e.b].seen
		if not both:
			# Only a stub leads off toward the unknown end.
			var from: int = e.a if run.map.nodes[e.a].seen else e.b
			var p := run.map.route_points(from, e.b if from == e.a else e.a)
			var tip := p[0].move_toward(p[1], 1.6)
			polyline(g, origin, PackedVector2Array([p[0], tip]), 4, DsPalette.INACTIVE)
			continue
		if e.cut:
			var total := points.size() - 1
			for i in total:
				for j in range(0, 8, 2):
					polyline(g, origin, PackedVector2Array([points[i].lerp(points[i + 1], j / 8.0), points[i].lerp(points[i + 1], (j + 0.5) / 8.0)]), 2, DsPalette.alpha(DsPalette.DANGER, 0.6))
			continue
		var on_path := path_keys.has(k)
		polyline(g, origin, points, 6, DsPalette.PLAYER if on_path else DsPalette.TRACE_LINK)
		polyline(g, origin, points, 2, DsPalette.INK if not on_path else DsPalette.TEXT)
		if not e.original:
			polyline(g, origin, points, 2, DsPalette.POSITIVE)
		# A data packet riding the link.
		if not g.reduced_motion:
			var t := fmod(g.time * 0.35 + float(hash(k) % 100) / 100.0, 1.0)
			var packet := origin + world(along(points, t))
			if MAP_RECT.has_point(packet):
				g.ui.rect(Rect2(packet - Vector2(1, 1), Vector2(2, 2)), DsPalette.GOLD)
	# LINK candidates and CUT targets.
	if g.mode == &"link_b" and g.link_from >= 0:
		for i in run.map.nodes.size():
			if run.link_check(g.link_from, i) == "":
				polyline(g, origin, run.map.route_points(g.link_from, i), 2,
					DsPalette.POSITIVE if g.selected == i else DsPalette.alpha(DsPalette.POSITIVE, 0.4))
	if g.mode == &"cut":
		for k in run.map.edges:
			var e: Dictionary = run.map.edges[k]
			if not run.map.has_link(e.a, e.b) or not run.map.nodes[e.a].seen or not run.map.nodes[e.b].seen:
				continue
			if run.cut_check(e.a, e.b) != "":
				continue
			var points := run.map.route_points(e.a, e.b)
			var mid := origin + world(along(points, 0.5))
			polyline(g, origin, points, 2, DsPalette.DANGER)
			if MAP_RECT.has_point(mid):
				var box := Rect2(mid - Vector2(8, 8), Vector2(16, 16))
				g.ui.rect(box, DsPalette.BG)
				g.ui.frame(box, DsPalette.DANGER)
				g.ui.icon("cut", box.position + Vector2(3, 3), DsPalette.TEXT if g.ui.over(box) else DsPalette.DANGER)
				g.ui.hit(box, "confirm_cut", [e.a, e.b], "", "CUT this link: %d Trace." % run.cut_cost())


static func _nodes(g: DsGame, origin: Vector2) -> void:
	var run := g.run
	var ui := g.ui
	for i in run.map.nodes.size():
		var n: Dictionary = run.map.nodes[i]
		if not n.seen:
			continue
		var c := origin + world(Vector2(n.pos))
		if not MAP_RECT.has_point(c):
			continue
		var colour := node_colour(n)
		var small: bool = n.type == &"relay"
		var box := Rect2(c - Vector2(5, 5), Vector2(10, 10)) if small else Rect2(c - Vector2(9, 9), Vector2(18, 18))
		ui.rect(box, DsPalette.BG)
		if small:
			ui.frame(box, colour)
			ui.rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), colour)
		else:
			var pulse: bool = not n.done and not g.reduced_motion and fmod(g.time + i * 0.3, 1.6) < 0.8
			ui.frame(box, colour)
			# Security gets a double frame so it reads without colour.
			if run.map.blocks(i):
				ui.frame(box.grow(2), colour)
				var suit: String = ["spade", "heart", "diamond", "club"][n.vuln]
				var ink := DsUi.suit_light(n.vuln)
				var mark: bool = true
				if g.proto():
					var weak := (run as DsProtocolRun).vuln_for(i, (run as DsProtocolRun).kind_at(i))
					mark = weak >= 0
					if mark:
						suit = DsProtocol.ICONS[weak]
						ink = DsUi.protocol_light(weak)
				if mark:
					ui.rect(Rect2(c + Vector2(4, -14), Vector2(9, 9)), DsPalette.BG)
					ui.icon(suit, c + Vector2(5, -13), ink)
			elif pulse:
				ui.frame(box.grow(2), DsPalette.alpha(colour, 0.35))
			ui.icon(n.type, c - Vector2(5, 5), colour)
			if n.done:
				ui.icon("done", c + Vector2(1, -2), DsPalette.POSITIVE)
		if run.backdoors.has(i) and n.type != &"entry":
			ui.icon("backdoor", c + Vector2(6, 2), DsPalette.PLAYER)
		if i == g.selected or (g.mode == &"link_b" and i == g.link_from):
			ui.frame(box.grow(4), DsPalette.TEXT)
		if (g.mode == &"link_a" and _has_partner(run, i)) or (g.mode == &"backdoor" and run.backdoor_check(i) == "") \
				or (g.mode == &"link_b" and run.link_check(g.link_from, i) == ""):
			ui.frame(box.grow(3), DsPalette.POSITIVE)
		ui.hit(Rect2(c - Vector2(10, 10), Vector2(20, 20)).intersection(MAP_RECT), "node", i)


## Whether LINK has anywhere to go from this node.
static func _has_partner(run: DsRun, id: int) -> bool:
	for j in run.map.nodes.size():
		if run.map.linkable(id, j) and run.link_check(id, j) == "":
			return true
	return false


static func _actors(g: DsGame, origin: Vector2) -> void:
	var run := g.run
	var ui := g.ui
	var p := origin + player_world(g)
	var bob := 0.0 if g.reduced_motion else floorf(fmod(g.time * 2.0, 2.0))
	ui.frame(Rect2(p - Vector2(11, 11), Vector2(22, 22)), DsPalette.PLAYER)
	ui.icon("player", p - Vector2(5, 17 + bob), DsPalette.BG)
	ui.icon("player", p - Vector2(6, 18 + bob), DsPalette.PLAYER)
	if not run.deployed():
		return
	var h := origin + world(Vector2(run.map.nodes[run.hunter_at].pos))
	if g.hunter_t < 1.0 and g.hunter_points.size() > 1:
		h = origin + world(along(g.hunter_points, g.hunter_t))
	var next := run.hunter_next()
	if next >= 0:
		polyline(g, origin, run.map.route_points(run.hunter_at, next), 2, DsPalette.DANGER)
		var n := origin + world(Vector2(run.map.nodes[next].pos))
		if MAP_RECT.has_point(n):
			ui.frame(Rect2(n - Vector2(12, 12), Vector2(24, 24)), DsPalette.DANGER)
			ui.text(n + Vector2(0, 12), "NEXT %d" % run.hunter_eta(), DsPalette.DANGER, 1, 1)
	if MAP_RECT.has_point(h):
		var box := Rect2(h - Vector2(10, 10), Vector2(20, 20))
		ui.rect(box, DsPalette.DANGER)
		ui.icon("hunter", h - Vector2(5, 5), DsPalette.BG)
	else:
		# Off screen: an arrow at the edge points to the Hunter.
		var inner := MAP_RECT.grow(-10)
		var edge := h.clamp(inner.position, inner.end)
		ui.rect(Rect2(edge - Vector2(7, 7), Vector2(14, 14)), DsPalette.DANGER)
		ui.icon("hunter", edge - Vector2(5, 5), DsPalette.BG)


static func _effects(g: DsGame, origin: Vector2) -> void:
	var run := g.run
	for e in g.effects:
		if e.a < 0:
			continue
		var t: float = e.t / 0.9
		var c := origin + world(Vector2(run.map.nodes[e.a].pos))
		match e.fx:
			&"link", &"cut":
				if e.b >= 0 and fmod(e.t, 0.2) < 0.1:
					polyline(g, origin, run.map.route_points(e.a, e.b), 8,
						DsPalette.alpha(DsPalette.POSITIVE if e.fx == &"link" else DsPalette.DANGER, 1.0 - t))
			_:
				var r := 12.0 + t * (120.0 if e.fx == &"scan" else 30.0)
				g.ui.frame(Rect2(c - Vector2(r, r), Vector2(r, r) * 2).intersection(MAP_RECT), DsPalette.alpha(DsPalette.PLAYER, 1.0 - t))


static func _overlay_text(g: DsGame) -> void:
	var run := g.run
	var ui := g.ui
	var y := MAP_RECT.position.y + 4
	var tip := tip_text(g)
	if tip != "":
		var w := ui.width(tip) + 14
		var r := Rect2(MAP_RECT.get_center().x - w / 2, y, w, 16)
		ui.panel(r, DsPalette.BG, DsPalette.PLAYER)
		ui.text(Vector2(r.get_center().x, y + 2), tip, DsPalette.PLAYER, 0, 1)
		y += 19
	for t in g.toasts:
		var colour: Color = {&"good": DsPalette.POSITIVE, &"warn": DsPalette.GOLD, &"bad": DsPalette.DANGER}.get(t.tone, DsPalette.TEXT)
		var w := ui.width(t.text) + 10
		var r := Rect2(MAP_RECT.end.x - w - 4, y, w, 14)
		ui.rect(r, DsPalette.alpha(DsPalette.BG, 0.92))
		ui.rect(Rect2(r.position, Vector2(2, 14)), colour)
		ui.text(r.position + Vector2(6, 1), t.text, colour)
		y += 16
	if g.mode != &"":
		var say: String = {&"link_a": "LINK: pick the first end", &"link_b": "LINK: pick the other end (%d Trace)" % run.link_cost(),
			&"cut": "CUT: pick a marked link (%d Trace)" % run.cut_cost(), &"backdoor": "BACKDOOR: pick a destination (%d Trace)" % DsBalance.COST_BACKDOOR}[g.mode]
		say += " - ESC cancels"
		var w := ui.width(say) + 14
		var r := Rect2(floorf(MAP_RECT.get_center().x - w / 2), MAP_RECT.end.y - 20, w, 16)
		ui.panel(r, DsPalette.BG, DsPalette.POSITIVE)
		ui.text(Vector2(r.get_center().x, r.position.y + 2), say, DsPalette.POSITIVE, 0, 1)
	if g.alert > 0.0 and not g.reduced_motion and fmod(g.alert, 0.3) < 0.15:
		ui.frame(MAP_RECT, DsPalette.DANGER)
		ui.frame(MAP_RECT.grow(-1), DsPalette.DANGER)


## The first-run prompts. Each one goes away once its action has happened.
static func tip_text(g: DsGame) -> String:
	var run := g.run
	if not g.tips:
		return ""
	var here: Dictionary = run.map.nodes[run.player]
	if run.deployed():
		return "Reach THE JUDGE when your deck is ready, or buy time with CUT."
	if run.stats.steps == 0:
		return "Click a node (twice to go) or use WASD."
	if run.stats.steps < 3:
		return "Each step costs 1 Trace. At 60 the Hunter deploys."
	if run.daemons.is_empty() and run.stats.wins == 0:
		return "Find a DATA CACHE (gold box) for your first software."
	if run.stats.wins == 0:
		return "Red boxes are security. The %s beside them is their weak point." % ("shape" if g.proto() else "suit")
	if here.type == &"router":
		return "At a Router: L links two nodes, C cuts a link."
	return ""


static func _bottom(g: DsGame) -> void:
	var run := g.run
	var ui := g.ui
	var bar := Rect2(96, 320, 544, 40)
	ui.panel(bar)
	var id := g.selected
	if id < 0 and ui.hover_id == "node":
		var h := ui.hit_at(ui.mouse)
		if h.get("id", "") == "node":
			id = h.arg
	if id < 0:
		id = run.player
	var n: Dictionary = run.map.nodes[id]
	var info: Array = NAMES[n.type]
	var small := ""
	var title: String = info[0]
	var line: String = info[1]
	if g.proto() and (run.map.blocks(id) or id == run.hunter_at):
		var p := run as DsProtocolRun
		var e := p.encounter_info(id)
		title = e.name
		var weak: String = "No weakness" if e.vuln < 0 else "Weak %s +%d" % [DsProtocol.NAMES[e.vuln], p.rules.vuln_bonus * (2 if e.modifier == &"amplifier" else 1)]
		line = "Target %d  Bandwidth %d  %s  1 Trace per run" % [e.target, e.bandwidth, weak]
		var rule := "Numbers you just ran give half Power next time." if e.kind == &"hunter" else ""
		if e.modifier != &"":
			rule = "%s: %s" % [DsProtocol.MODIFIERS[e.modifier].name, DsProtocol.MODIFIERS[e.modifier].text]
		var stakes := "Win ends the demo, loss ends the run." if e.kind == &"hunter" else "Win +%d cr, fail -%d integrity." % [e.credits, e.damage]
		small = (rule + "  " if rule != "" else "") + stakes
	elif run.map.blocks(id):
		var e := run.encounter_info(id)
		title = e.name
		line = "Target %d, %d hands, %d discards. Weak: %s. Win +%d cr, fail -%d." % [
			e.target, e.hands, e.discards, ["Spades", "Hearts", "Diamonds", "Clubs"][e.vuln], e.credits, e.damage]
	elif g.proto() and n.type == &"workshop" and not n.done:
		line = "Upgrade, remove, copy or convert one card. Single use."
	elif n.done and n.type != &"relay":
		line = "Used up." if n.type != &"firewall" and n.type != &"ice" else "Breached. Passable."
	if id == run.hunter_at and not g.proto():
		title = "THE JUDGE"
		line = "Target %d, 5 hands. Repeating a hand type halves its score." % run.target_for(&"hunter")
	ui.icon("hunter" if id == run.hunter_at else n.type, bar.position + Vector2(7, 8), node_colour(n), 2)
	ui.text(bar.position + Vector2(34, 4), title + ("  (you are here)" if id == run.player else ""), DsPalette.GOLD, 2)
	if small == "":
		ui.text(bar.position + Vector2(34, 22), line, DsPalette.TEXT)
	else:
		ui.text(bar.position + Vector2(34, 19), line, DsPalette.TEXT, 1)
		ui.text(bar.position + Vector2(34, 29), small, DsPalette.ORANGE if "run" in small or ":" in small else DsPalette.MUTED, 1)
	var right := bar.end.x - 6
	var button := Rect2(right - 108, bar.position.y + 4, 108, 18)
	if id == run.player:
		if not n.done and n.type in [&"cache", &"vault", &"workshop", &"market", &"safehouse"]:
			ui.button(button, "OPEN  [E]", "use")
	elif g.mode == &"link_b" and g.selected == id:
		ui.button(button, "LINK  %d TRACE" % run.link_cost(), "confirm_link", [g.link_from, id], "", DsPalette.POSITIVE)
	elif g.mode == &"" and g.selected == id:
		if run.map.has_link(run.player, id):
			var cost := run.move_cost(1)
			var breach: bool = run.map.blocks(id) or id == run.hunter_at
			ui.button(button, ("BREACH  %d TRACE" if breach else "MOVE  %d TRACE") % cost, "step", id, "", DsPalette.DANGER if breach else DsPalette.PLAYER)
		else:
			var route := run.route_to(id)
			if route.ok:
				# A route that ends on security stops one step short (DsGame._walk_queue).
				var breach: bool = run.map.blocks(id) or id == run.hunter_at
				var label := "APPROACH  %d TRACE" % run.move_cost(route.path.size() - 1) if breach else "GO  %d TRACE" % route.cost
				ui.button(button, label, "go", id, "", DsPalette.PLAYER)
			else:
				ui.text(Vector2(right, bar.position.y + 6), route.reason, DsPalette.GOLD, 1, 2)
	elif not g.queue.is_empty():
		ui.button(button, "STOP  [ESC]", "cancel")
