class_name GameEvent
extends RefCounted
## یک رویداد برای انیمیشن UI. type یکی از docs/engine-spec.md؛ data فقط int/String/bool.

var type: String = ""
var data: Dictionary = {}


static func make(t: String, d: Dictionary = {}) -> GameEvent:
	var e: GameEvent = GameEvent.new()
	e.type = t
	e.data = d
	return e


func to_dict() -> Dictionary:
	return {"type": type, "data": data.duplicate(true)}


static func list_to_dicts(events: Array[GameEvent]) -> Array:
	var out: Array = []
	for e: GameEvent in events:
		out.append(e.to_dict())
	return out


## از دیکشنری {type, data}؛ عددهای صحیح JSON (float) به int برمی‌گردند.
static func from_dict(d: Dictionary) -> GameEvent:
	var out: Dictionary = {}
	var raw: Variant = d.get("data", {})
	if raw is Dictionary:
		for k: Variant in raw:
			var v: Variant = raw[k]
			out[k] = int(v) if v is float and is_equal_approx(v, roundf(v)) else v
	return make(str(d.get("type", "")), out)


static func list_from_dicts(items: Variant) -> Array[GameEvent]:
	var out: Array[GameEvent] = []
	if items is Array:
		for d: Variant in items:
			if d is Dictionary:
				out.append(from_dict(d))
	return out
