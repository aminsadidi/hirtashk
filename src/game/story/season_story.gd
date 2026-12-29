class_name SeasonStory
extends RefCounted
## داستان پهلوان هر ماه در هفت بخش (assets/story/seasons.json)؛ هر خوانِ راه یک بخش را باز می‌کند.

const PATH: String = "res://assets/story/seasons.json"

static var _all: Array = []


static func all() -> Array:
	if _all.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_all = parsed if parsed is Array else []
	return _all


## [{"title", "pages": [{"back", "who"?, "text"}]}] برای ماه (سال×۱۲+ماه).
static func parts(month: int) -> Array:
	return all()[SeasonPass.month_number(month) - 1]["parts"]
