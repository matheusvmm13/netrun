extends DsTestBase
## POWER x REP x SYNC fixtures. "F7" is FORCE 7; "+" marks an upgrade.


static func hand(spec: String) -> Array:
	var out: Array = []
	var uid := 1
	for s in spec.split(" ", false):
		var boost := s.ends_with("+")
		var body := s.trim_suffix("+")
		out.append(CardInstance.make(uid, body.substr(1).to_int(), "FCGR".find(body[0]), &"boost" if boost else &""))
		uid += 1
	return out


static func breach(spec: String, ctx: Dictionary = {}) -> int:
	return DsProtocol.score(hand(spec), ctx).total


const DIRECT := {
	"F7": 7, "F3 C5 G8": 16, "F5 C5": 20, "F5 C5 G8": 36, "F5 C5 G5": 45, "F2 C2 G6 F6": 48,
	"F2 C2 G2 F8": 42, "F2 F2 F2 F2": 128, "F3 F5 F7": 45, "F3 F5 F7 F9": 96, "F5 F5": 40,
	"F5 F5 F8": 108, "F3 F7 F7 F9": 208, "F7 F7 F9 F9": 384, "F9 F9 F9 F9": 576,
	"F9 F9 F9 F9 F9": 1125,
}
const PROGRESSIVE := {
	"F3 F5 F7": 30, "F3 F5 F7 F9": 72, "F5 F5 F8": 72, "F3 F7 F7 F9": 156,
	"F7 F7 F9 F9": 288, "F9 F9 F9 F9": 432, "F9 F9 F9 F9 F9": 900,
}


func test_direct_sync_fixtures() -> void:
	for spec in DIRECT:
		assert_int(breach(spec)).override_failure_message(spec).is_equal(DIRECT[spec])


func test_progressive_sync_fixtures() -> void:
	for spec in PROGRESSIVE:
		assert_int(breach(spec, {"sync": &"progressive"})).override_failure_message(spec).is_equal(PROGRESSIVE[spec])
	assert_int(breach("F3 F5", {"sync": &"progressive"})).is_equal(16)


func test_rep_counts_every_repeat() -> void:
	var cases := {"F2 C4 G6 F8": 1, "F2 C2 G6 F8": 2, "F2 C2 G6 F6": 3, "F2 C2 G2 F8": 3,
		"F2 C2 G2 F2": 4, "F2 C2 G2 F6 C6": 4, "F2 F2 F2 F2 F2": 5}
	for spec in cases:
		assert_int(DsProtocol.score(hand(spec)).rep).override_failure_message(spec).is_equal(cases[spec])


func test_one_card_or_mixed_protocols_never_sync() -> void:
	assert_int(DsProtocol.score(hand("F9")).sync).is_equal(1)
	assert_int(DsProtocol.score(hand("F3 F5 F7 G9")).sync).is_equal(1)
	assert_int(breach("")).is_equal(0)


func test_upgrades_add_power_and_keep_the_value() -> void:
	var r := DsProtocol.score(hand("F3+ C3"))
	assert_float(r.power).is_equal(9.0)
	assert_int(r.rep).is_equal(2)
	assert_int(r.total).is_equal(18)
	assert_int(r.base_power).is_equal(6)


func test_vulnerability_adds_per_card_before_multiplying() -> void:
	assert_int(breach("G4 G7 G8", {"vuln": DsProtocol.GHOST})).is_equal((19 + 9) * 3)
	assert_int(breach("G4 G7 G8", {"vuln": DsProtocol.GHOST, "vuln_bonus": 0})).is_equal(57)
	assert_int(breach("G4", {"vuln": DsProtocol.GHOST, "modifier": &"amplifier"})).is_equal(10)


func test_blacklist_and_filter_halve_one_card_and_round_once() -> void:
	var r := DsProtocol.score(hand("F5 C5"), {"blacklist": [5]})
	assert_float(r.power).is_equal(5.0)
	assert_int(r.rep).is_equal(2)
	assert_int(r.total).is_equal(10)
	assert_int(breach("F7 C7", {"blacklist": [7]})).is_equal(14)
	assert_int(breach("F3 C4", {"modifier": &"filter"})).is_equal(5) # 1.5 + 4
	assert_int(breach("F3 C5", {"modifier": &"filter"})).is_equal(4)


func test_restrictions_cap_the_base_before_daemons() -> void:
	assert_int(DsProtocol.score(hand("F2 C2 G2 F2"), {"modifier": &"antivirus"}).rep).is_equal(2)
	assert_int(DsProtocol.score(hand("F2 C2 G2"), {"modifier": &"antivirus", "daemons": [&"fork"]}).rep).is_equal(3)
	assert_int(DsProtocol.score(hand("F2 F3 F4 F5"), {"modifier": &"scrambler"}).sync).is_equal(2)
	assert_int(DsProtocol.score(hand("F2 F3 F4 F5"), {"modifier": &"scrambler", "daemons": [&"resonance"]}).sync).is_equal(3)


func test_each_scoring_daemon() -> void:
	var cases := [
		[&"overclock", "F5", 15], [&"underflow", "F2 C3", 17], [&"fork", "F5 C5", 30],
		[&"fork", "F5 C6", 11], [&"resonance", "F5 F6", 33], [&"resonance", "F5 C6", 11],
		[&"trinity", "F2 C3 G4", 18], [&"trinity", "F2 C3", 5], [&"compression", "F2 C3", 10],
		[&"compression", "F2 C3 G4", 9], [&"microcode", "F2 C3 G4", 27], [&"microcode", "F5 C6", 11],
		[&"cascade", "F9 C2", 20], [&"cascade", "C2 F9", 13],
	]
	for c in cases:
		assert_int(breach(c[1], {"daemons": [c[0]]})).override_failure_message("%s %s" % [c[0], c[1]]).is_equal(c[2])
	assert_int(breach("F5", {"daemons": [&"zeroday"], "zero_day": true})).is_equal(10)
	assert_int(breach("F5", {"daemons": [&"backlash"], "backlash": 9})).is_equal(11)


func test_daemons_stack_and_are_reported() -> void:
	var r := DsProtocol.score(hand("F2 F2"), {"daemons": [&"underflow", &"cascade", &"fork", &"resonance", &"compression"]})
	assert_float(r.power).is_equal(24.0)
	assert_int(r.rep).is_equal(4)
	assert_int(r.sync).is_equal(3)
	assert_int(r.total).is_equal(288)
	assert_array(r.daemons).contains_exactly_in_any_order([&"underflow", &"cascade", &"fork", &"resonance", &"compression"])


func test_wild_one_copies_a_value_but_never_a_protocol() -> void:
	var on := {"wild_one": true}
	assert_int(breach("F1 C9 G6", on)).is_equal(32)
	assert_int(breach("F1 C9 G9", on)).is_equal(57)
	assert_int(breach("F1 C9 G6")).is_equal(16)
	assert_int(DsProtocol.score(hand("F1 C9"), on).sync).is_equal(1)


func test_scoring_never_changes_its_inputs() -> void:
	var cards := hand("F5+ C5 G1")
	var ctx := {"daemons": [&"cascade"], "blacklist": [5], "wild_one": true}
	var before := var_to_str([cards.map(func(c): return [c.uid, c.rank, c.suit, c.effect_id]), ctx])
	DsProtocol.score(cards, ctx)
	assert_str(var_to_str([cards.map(func(c): return [c.uid, c.rank, c.suit, c.effect_id]), ctx])).is_equal(before)
