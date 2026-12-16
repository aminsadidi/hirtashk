class_name CommanderDef
extends RefCounted
## تعریف ثابت یک فرمانده؛ farman = اثر یک‌بارمصرف او (قالب ability).

var id: String = ""
var name_fa: String = ""
var farman: Dictionary = {}


func to_dict() -> Dictionary:
	return {"id": id, "name_fa": name_fa, "farman": farman.duplicate(true)}


static func from_dict(d: Dictionary) -> CommanderDef:
	var c: CommanderDef = CommanderDef.new()
	c.id = d["id"]
	c.name_fa = d["name_fa"]
	c.farman = (d["farman"] as Dictionary).duplicate(true)
	return c
