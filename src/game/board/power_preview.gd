class_name PowerPreview
extends RefCounted
## پیش‌نمایش قدرت پس از کارت‌های در انتظار، روی ستون‌های سنگر.


## pairs = خروجی MatchSession.preview(): برای هر سنگر [من، حریف].
static func show(columns: Array[Node], pairs: Array) -> void:
	for i: int in columns.size():
		var pair: Array = pairs[i]
		(columns[i] as LocationColumn).show_preview(int(pair[0]), int(pair[1]))
