class_name SeededRng
extends RefCounted
## Named PRNG streams derived from one job seed (GDD 17.5): level_gen, shuffle, data, shop, salvage, effects.

const STREAMS: Array[StringName] = [&"level_gen", &"shuffle", &"data", &"shop", &"salvage", &"effects"]

var job_seed: int
var _streams: Dictionary = {}

func _init(p_seed: int = 1) -> void:
	job_seed = p_seed

static func _splitmix(x: int) -> int:
	x += -7046029254386353131 # 0x9E3779B97F4A7C15
	var z: int = x
	z = (z ^ Pcg32._lsr(z, 30)) * -4658895280553007687 # 0xBF58476D1CE4E5B9
	z = (z ^ Pcg32._lsr(z, 27)) * -7723592293110705685 # 0x94D049BB133111EB
	return z ^ Pcg32._lsr(z, 31)

static func _name_hash(stream_name: StringName) -> int:
	var h: int = -3750763034362895579 # FNV-1a 64 offset basis
	var s: String = String(stream_name)
	for i in s.length():
		h = (h ^ s.unicode_at(i)) * 1099511628211
	return h

func stream(stream_name: StringName) -> Pcg32:
	if _streams.has(stream_name):
		return _streams[stream_name]
	var p := Pcg32.new()
	var base: int = _splitmix(job_seed ^ _name_hash(stream_name))
	p.seed_with(base, _splitmix(base))
	_streams[stream_name] = p
	return p

func randi_range(stream_name: StringName, lo: int, hi: int) -> int:
	return stream(stream_name).range_int(lo, hi)

## True with probability pct/100 (integer percent, 0..100).
func chance(stream_name: StringName, pct: int) -> bool:
	if pct <= 0:
		return false
	if pct >= 100:
		return true
	return stream(stream_name).bounded(100) < pct

func shuffle(stream_name: StringName, items: Array) -> void:
	var p: Pcg32 = stream(stream_name)
	for i in range(items.size() - 1, 0, -1):
		var j: int = p.bounded(i + 1)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp

func pick(stream_name: StringName, items: Array) -> Variant:
	return items[stream(stream_name).bounded(items.size())]

## Index chosen with probability proportional to the (non-negative) weights; -1 if all are zero.
func weighted_index(stream_name: StringName, weights: Array) -> int:
	var total: float = 0.0
	for w in weights:
		total += float(w)
	if total <= 0.0:
		return -1
	var p: Pcg32 = stream(stream_name)
	var roll: float = float(p.next_u32()) / 4294967296.0 * total
	var acc: float = 0.0
	for i in weights.size():
		acc += float(weights[i])
		if roll < acc and float(weights[i]) > 0.0:
			return i
	for i in range(weights.size() - 1, -1, -1):
		if float(weights[i]) > 0.0:
			return i
	return -1

func to_dict() -> Dictionary:
	var d: Dictionary = {}
	for k in _streams:
		d[String(k)] = _streams[k].get_state()
	return {"seed": job_seed, "streams": d}

static func from_dict(data: Dictionary) -> SeededRng:
	var r := SeededRng.new(int(data["seed"]))
	for k in data["streams"]:
		r.stream(StringName(k)).set_state(data["streams"][k])
	return r
