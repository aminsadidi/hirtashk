class_name TaleBook
extends RefCounted
## متن قصه‌های شب (data/story/tales.json): بازگویی داستان‌های کمترشنیده‌ی شاهنامه، هر قصه چند شب.

const PATH: String = "res://data/story/tales.json"

static var _tales: Array = []


static func forget() -> void:
	_tales = []


## [{"id", "title", "source", "nights": [{"title", "pages": [{"back", "who"?, "text" یا "verse"}]}]}]
static func tales() -> Array:
	if _tales.is_empty():
		var parsed: Variant = JSON.parse_string(ContentFiles.read(PATH))
		_tales = parsed if parsed is Array else []
	return _tales


static func total() -> int:
	var n: int = 0
	for t: Dictionary in tales():
		n += (t["nights"] as Array).size()
	return n


## شب شماره‌ی index از کل: {"tale", "tale_index", "number" (از ۱), "count", "night"}؛ خالی اگر نباشد.
static func at(index: int) -> Dictionary:
	var first: int = 0
	for i: int in tales().size():
		var nights: Array = tales()[i]["nights"]
		if index >= first and index < first + nights.size():
			return {"tale": tales()[i], "tale_index": i, "number": index - first + 1, "count": nights.size(), "night": nights[index - first]}
		first += nights.size()
	return {}
