class_name ReplayStore
extends RefCounted
## بازپخش نبردها روی گوشی: هر نبرد = وضعیت پیش از هر نوبت، حرکت‌های بازیکن و رویدادهای همان نوبت، و وضعیت پایانی.
## چون خودِ وضعیت‌ها ذخیره می‌شوند، تغییر قانون یا داده در نسخه‌های بعد نبرد قدیمی را عوض نمی‌کند.
## چند نبرد آخر و سه برد بزرگ‌تر می‌مانند.

const VERSION: int = 1
const KEEP_RECENT: int = 6
const KEEP_BEST: int = 3

static var path: String = "user://replays.dat"


static func all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var f: FileAccess = FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return out
	var raw: Variant = JSON.parse_string(f.get_as_text())
	if raw is Dictionary and Lenient.int_or(raw.get("v"), 0) == VERSION and raw.get("list") is Array:
		for r: Variant in raw["list"]:
			if r is Dictionary and _healthy(r):
				out.append(r)
	return out


## تازه‌ترین اول است.
static func add(entry: Dictionary) -> void:
	if not _healthy(entry):
		return
	var list: Array[Dictionary] = all()
	list.push_front(entry)
	var best: Array[Dictionary] = best_of(list)
	var keep: Array[Dictionary] = []
	for i: int in list.size():
		if i < KEEP_RECENT or best.has(list[i]):
			keep.append(list[i])
	var tmp: String = path + ".tmp" # بستن بازی وسط نوشتن، نبردهای قبلی را پاک نمی‌کند
	var f: FileAccess = FileAccess.open_compressed(tmp, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f != null:
		f.store_string(JSON.stringify({"v": VERSION, "list": keep}))
		f.close()
		DirAccess.rename_absolute(tmp, path)


## بردهای بزرگ‌تر (اختلاف قدرت کل)، بزرگ‌ترین اول؛ برد با عقب‌نشینی حریف هنرنمایی نیست.
static func best_of(list: Array[Dictionary]) -> Array[Dictionary]:
	var won: Array[Dictionary] = list.filter(func(r: Dictionary) -> bool: return int(r["winner"]) == 0 and String(r.get("reason", "")) != "retreat")
	won.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["margin"]) > int(b["margin"]))
	return won.slice(0, KEEP_BEST)


static func _healthy(r: Dictionary) -> bool:
	return r.get("frames") is Array and not (r["frames"] as Array).is_empty() and r.get("final") is Dictionary \
		and [r.get("winner"), r.get("margin"), r.get("at")].all(func(n: Variant) -> bool: return n is float or n is int) \
		and (r["frames"] as Array).all(func(f: Variant) -> bool: return f is Dictionary and f.get("state") is Dictionary and f.get("moves") is Array and f.get("events") is Array)
