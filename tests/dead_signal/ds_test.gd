class_name DsTestBase
extends GdUnitTestSuite
## Helpers shared by the Dead Signal suites.


static func cards(spec: String) -> Array:
	var out: Array = []
	var uid := 1
	for s in spec.split(" "):
		out.append(CardInstance.parse(s, uid))
		uid += 1
	return out


## A hand-built line or grid: types in order along a row, linked left to right.
static func toy_run(types: Array) -> DsRun:
	var run := DsRun.new(1)
	var map := DsMap.new()
	for i in types.size():
		map.add_node(types[i], Vector2i(i, 0), Vector2i(i * 4 + 2, 2))
		map.nodes[i].vuln = 0
		if i > 0:
			map.add_edge(i - 1, i)
	run.map = map
	run.player = 0
	run.backdoors = [0]
	run.offer = {}
	run.events = []
	return run


## Give the current breach an exact hand.
static func deal(run: DsRun, spec: String) -> Array:
	var hand := cards(spec)
	run.enc.hand.assign(hand)
	return hand.map(func(c): return c.uid)
