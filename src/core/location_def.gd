class_name LocationDef
extends RefCounted
## تعریف ثابت یک سنگر. rule یک دیکشنری با قالب ability است (docs/effects.md).

var id: String = ""
var name_fa: String = ""
var slots: int = 4
var tags: Array[String] = []
var rule: Dictionary = {}


func to_dict() -> Dictionary:
	return {"id": id, "name_fa": name_fa, "slots": slots, "tags": tags.duplicate(), "rule": rule.duplicate(true)}


static func from_dict(d: Dictionary) -> LocationDef:
	var l: LocationDef = LocationDef.new()
	l.id = d["id"]
	l.name_fa = d["name_fa"]
	l.slots = int(d["slots"])
	for t: Variant in d.get("tags", []):
		l.tags.append(String(t))
	l.rule = (d["rule"] as Dictionary).duplicate(true)
	return l
