class_name PlayAction
extends RefCounted
## یک حرکت بازیکن در فاز عمل: کارت card_uid از دست به سنگر location (اندیس ۰..۲).

var card_uid: int = 0
var location: int = 0


static func make(uid: int, loc: int) -> PlayAction:
	var a: PlayAction = PlayAction.new()
	a.card_uid = uid
	a.location = loc
	return a


func to_dict() -> Dictionary:
	return {"card_uid": card_uid, "location": location}


static func from_dict(d: Dictionary) -> PlayAction:
	return make(int(d["card_uid"]), int(d["location"]))
