class_name Pcg32
extends RefCounted
## PCG32 (XSH RR) — همان الگوریتم مرجع pcg32_srandom_r / pcg32_random_r.
## state و inc عدد ۶۴ بیتی بدون علامت‌اند؛ روی int علامت‌دارِ گودو با wrap-around ذخیره می‌شوند.

const MULTIPLIER: int = 6364136223846793005
const MASK32: int = 0xFFFFFFFF

var state: int = 0
var inc: int = 0


func _init(seed: int = 0, stream: int = 54) -> void:
	inc = (stream << 1) | 1
	state = 0
	next_u32()
	state += seed
	next_u32()


## شیفت راست منطقی (بدون علامت) روی عدد ۶۴ بیتی.
static func _lsr(value: int, bits: int) -> int:
	return (value >> bits) & ((1 << (64 - bits)) - 1)


## عدد ۳۲ بیتی بدون علامت بعدی (۰ تا 2^32-1).
func next_u32() -> int:
	var old: int = state
	state = old * MULTIPLIER + inc
	var xorshifted: int = _lsr(old ^ _lsr(old, 18), 27) & MASK32
	var rot: int = _lsr(old, 59)
	return ((xorshifted >> rot) | (xorshifted << ((-rot) & 31))) & MASK32


## عدد صحیح یکنواخت در بازه‌ی بسته [min_inclusive, max_inclusive] (rejection sampling).
func range_int(min_inclusive: int, max_inclusive: int) -> int:
	assert(max_inclusive >= min_inclusive, "range_int: max < min")
	var bound: int = max_inclusive - min_inclusive + 1
	assert(bound <= 0x100000000, "range_int: range too large")
	var threshold: int = (0x100000000 - bound) % bound
	while true:
		var r: int = next_u32()
		if r >= threshold:
			return min_inclusive + r % bound
	return min_inclusive


## Fisher–Yates روی خود آرایه.
func shuffle(arr: Array) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = range_int(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func to_dict() -> Dictionary:
	# اعداد به‌صورت رشته ذخیره می‌شوند تا در JSON (float) دقت از بین نرود.
	return {"state": str(state), "inc": str(inc)}


static func from_dict(d: Dictionary) -> Pcg32:
	var rng: Pcg32 = Pcg32.new()
	rng.state = String(d["state"]).to_int()
	rng.inc = String(d["inc"]).to_int()
	return rng
