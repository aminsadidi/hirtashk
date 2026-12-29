class_name PlayerState
extends RefCounted
## وضعیت یک بازیکن. بالای deck = اندیس ۰.

var deck: Array[CardInstance] = []
var hand: Array[CardInstance] = []
var graveyard: Array[CardInstance] = []
var commander_id: String = ""
## نامه‌ی هیرتاشک؛ "" = فرمان پیش‌فرض. فقط وقتی پر باشد در to_dict می‌آید (خروجی قدیمی بدون تغییر).
var letter_id: String = ""
var farman_used: bool = false
## فرّ قابل خرج در نوبت جاری (begin_turn تنظیمش می‌کند).
var farr: int = 0
## فرّ اضافه برای نوبت بعد (add_farr با delay_turns)؛ begin_turn مصرفش می‌کند.
var farr_next: int = 0
## تخفیف فرّ که از نوبت پیش مانده (قائم‌مقام)؛ از اولین کارتی که می‌گذارد کم می‌شود.
var discount: int = 0


func to_dict() -> Dictionary:
	var d: Dictionary = {
		"deck": CardInstance.list_to_dicts(deck), "hand": CardInstance.list_to_dicts(hand),
		"graveyard": CardInstance.list_to_dicts(graveyard),
		"commander_id": commander_id, "farman_used": farman_used, "farr": farr, "farr_next": farr_next, "discount": discount,
	}
	if letter_id != "":
		d["letter_id"] = letter_id
	return d


static func from_dict(d: Dictionary) -> PlayerState:
	var p: PlayerState = PlayerState.new()
	p.deck = CardInstance.list_from_dicts(d["deck"])
	p.hand = CardInstance.list_from_dicts(d["hand"])
	p.graveyard = CardInstance.list_from_dicts(d["graveyard"])
	p.commander_id = d["commander_id"]
	p.farman_used = d["farman_used"]
	p.farr = int(d["farr"])
	p.farr_next = int(d["farr_next"])
	p.discount = int(d.get("discount", 0))
	p.letter_id = str(d.get("letter_id", ""))
	return p


func copy() -> PlayerState:
	var p: PlayerState = PlayerState.new()
	p.deck = CardInstance.copy_list(deck)
	p.hand = CardInstance.copy_list(hand)
	p.graveyard = CardInstance.copy_list(graveyard)
	p.commander_id = commander_id
	p.letter_id = letter_id
	p.farman_used = farman_used
	p.farr = farr
	p.farr_next = farr_next
	p.discount = discount
	return p
