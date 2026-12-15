class_name Pcg32
extends RefCounted
## PCG32 (XSH-RR) in GDScript so seeds and replays do not depend on the engine's generator.

const MULTIPLIER: int = 6364136223846793005

var state: int = 0
var inc: int = 1

static func _lsr(x: int, n: int) -> int:
	if n == 0:
		return x
	return (x >> n) & ((1 << (64 - n)) - 1)

func seed_with(init_state: int, init_seq: int) -> void:
	state = 0
	inc = (init_seq << 1) | 1
	next_u32()
	state += init_state
	next_u32()

func next_u32() -> int:
	var old: int = state
	state = old * MULTIPLIER + inc
	var xorshifted: int = _lsr(_lsr(old, 18) ^ old, 27) & 0xFFFFFFFF
	var rot: int = _lsr(old, 59)
	return ((xorshifted >> rot) | (xorshifted << ((-rot) & 31))) & 0xFFFFFFFF

## Unbiased integer in [0, bound).
func bounded(bound: int) -> int:
	if bound <= 1:
		return 0
	var threshold: int = (0x100000000 - bound) % bound
	while true:
		var r: int = next_u32()
		if r >= threshold:
			return r % bound
	return 0

func range_int(lo: int, hi: int) -> int:
	return lo + bounded(hi - lo + 1)

## 64-bit values are stored as decimal strings so the state survives a JSON round trip.
func get_state() -> Array:
	return [str(state), str(inc)]

func set_state(data: Array) -> void:
	state = String(data[0]).to_int()
	inc = String(data[1]).to_int()
