class_name Looks
extends RefCounted
## ظاهرهای کلکسیونی: پشت کارت و فرش میدان، با نقش‌های ایرانی. فقط ظاهر است و هیچ قدرتی نمی‌دهد.
## شناسه: «back_۱» تا «back_۱۲» و «board_۱» تا «board_۱۲» (شماره‌ی ماه شمسی)، و ویژه‌ها (SPECIAL).

const KINDS: Array[String] = ["back", "board"]
const MONTHS: int = 12
const SPECIAL: Array[String] = ["back_witness", "back_nowruz"]


static func of_month(kind: String, month: int) -> String:
	return "%s_%d" % [kind, clampi(month, 1, MONTHS)]


static func kind_of(id: String) -> String:
	return id.get_slice("_", 0)


static func known(id: String) -> bool:
	if SPECIAL.has(id):
		return true
	var n: String = id.trim_prefix(kind_of(id) + "_")
	return KINDS.has(kind_of(id)) and n.is_valid_int() and int(n) >= 1 and int(n) <= MONTHS and id == of_month(kind_of(id), int(n))


## false اگر از قبل داشت یا شناخته نبود.
static func give(p: Profile, id: String) -> bool:
	if not known(id) or p.looks.has(id):
		return false
	p.looks.append(id)
	return true


## ظاهرهای بازیکن از یک نوع، به ترتیب گرفتن.
static func owned(p: Profile, kind: String) -> Array[String]:
	return p.looks.filter(func(id: String) -> bool: return kind_of(id) == kind)


## ظاهری که بازیکن گذاشته؛ "" = ساده.
static func worn(p: Profile, kind: String) -> String:
	var id: String = p.card_back if kind == "back" else p.board
	return id if p.looks.has(id) and kind_of(id) == kind else ""


## id خالی = برگشت به ظاهر ساده. false اگر مال بازیکن نیست.
static func wear(p: Profile, kind: String, id: String) -> bool:
	if id != "" and not (p.looks.has(id) and kind_of(id) == kind):
		return false
	if kind == "back":
		p.card_back = id
	else:
		p.board = id
	return true
