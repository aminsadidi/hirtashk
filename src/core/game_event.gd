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
