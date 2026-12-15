extends GdUnitTestSuite

func test_pcg32_matches_reference_vector() -> void:
	var p := Pcg32.new()
	p.seed_with(42, 54)
	var out: Array[int] = []
	for i in 6:
		out.append(p.next_u32())
	assert_array(out).is_equal([0xa15c02b7, 0x7b47f409, 0xba1d3330, 0x83d2f293, 0xbfa4784b, 0xcbed606e])

func test_same_seed_same_stream() -> void:
	var a := SeededRng.new(99)
	var b := SeededRng.new(99)
	for i in 50:
		assert_int(a.randi_range(&"shuffle", 0, 1000)).is_equal(b.randi_range(&"shuffle", 0, 1000))

func test_streams_are_independent_of_each_other() -> void:
	var a := SeededRng.new(7)
	var b := SeededRng.new(7)
	for i in 20:
		a.randi_range(&"level_gen", 0, 9)
	assert_int(a.randi_range(&"shop", 0, 1000000)).is_equal(b.randi_range(&"shop", 0, 1000000))

func test_different_seeds_differ() -> void:
	var a := SeededRng.new(1)
	var b := SeededRng.new(2)
	var same: int = 0
	for i in 20:
		if a.randi_range(&"data", 0, 1000000) == b.randi_range(&"data", 0, 1000000):
			same += 1
	assert_int(same).is_less(3)

func test_bounded_is_in_range_and_roughly_uniform() -> void:
	var r := SeededRng.new(5)
	var counts: Array[int] = [0, 0, 0, 0, 0, 0]
	for i in 6000:
		var v: int = r.randi_range(&"effects", 0, 5)
		assert_bool(v >= 0 and v <= 5).is_true()
		counts[v] += 1
	for c in counts:
		assert_int(c).is_between(850, 1150)

func test_shuffle_is_a_permutation_and_deterministic() -> void:
	var a: Array = range(20)
	var b: Array = range(20)
	SeededRng.new(3).shuffle(&"shuffle", a)
	SeededRng.new(3).shuffle(&"shuffle", b)
	assert_array(a).is_equal(b)
	var sorted_a: Array = a.duplicate()
	sorted_a.sort()
	assert_array(sorted_a).is_equal(range(20))

func test_weighted_index_skips_zero_weights() -> void:
	var r := SeededRng.new(11)
	for i in 200:
		assert_int(r.weighted_index(&"shop", [0, 5, 0, 1])).is_in([1, 3])
	assert_int(r.weighted_index(&"shop", [0, 0])).is_equal(-1)

func test_state_round_trip_continues_the_sequence() -> void:
	var a := SeededRng.new(21)
	for i in 10:
		a.randi_range(&"data", 0, 99)
		a.randi_range(&"shuffle", 0, 99)
	var b: SeededRng = SeededRng.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	for i in 10:
		assert_int(b.randi_range(&"data", 0, 99999)).is_equal(a.randi_range(&"data", 0, 99999))
		assert_int(b.randi_range(&"shuffle", 0, 99999)).is_equal(a.randi_range(&"shuffle", 0, 99999))
