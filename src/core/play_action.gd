class_name PlayAction
extends RefCounted
## یک حرکت بازیکن در فاز عمل: کارت card_uid از دست به سنگر location (اندیس ۰..۲).
## farman = true: فرمان فرمانده؛ card_uid = کارت هدف (۰ = بی‌هدف) و location = مقصد جابه‌جایی (آرتمیس).

var card_uid: int = 0
var location: int = 0
var farman: bool = false


static func make(uid: int, loc: int) -> PlayAction:
	var a: PlayAction = PlayAction.new()
	a.card_uid = uid
	a.location = loc
	return a


static func make_farman(target_uid: int = 0, to_location: int = 0) -> PlayAction:
	var a: PlayAction = make(target_uid, to_location)
	a.farman = true
	return a


func to_dict() -> Dictionary:
	var d: Dictionary = {"card_uid": card_uid, "location": location}
	if farman:
		d["farman"] = true
	return d


static func from_dict(d: Dictionary) -> PlayAction:
	var a: PlayAction = make(int(d["card_uid"]), int(d["location"]))
	a.farman = bool(d.get("farman", false))
	return a
