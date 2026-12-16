class_name LetterDef
extends RefCounted
## نامه‌ی هیرتاشک: جایگزین فرمان پیش‌فرض او (قالب farman مثل CommanderDef).

var id: String = ""
var name_fa: String = ""
var farman: Dictionary = {}


func to_dict() -> Dictionary:
	return {"id": id, "name_fa": name_fa, "farman": farman.duplicate(true)}


static func from_dict(d: Dictionary) -> LetterDef:
	var l: LetterDef = LetterDef.new()
	l.id = d["id"]
	l.name_fa = d["name_fa"]
	l.farman = (d["farman"] as Dictionary).duplicate(true)
	return l
