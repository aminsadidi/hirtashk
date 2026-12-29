class_name LocationState
extends RefCounted
## وضعیت یک سنگر در مسابقه. cards[i] = کارت‌های بازیکن i به ترتیب گذاشتن.

var def_id: String = ""
var revealed: bool = false
var cards: Array = [[] as Array[CardInstance], [] as Array[CardInstance]]
var extra_slots: Array[int] = [0, 0]
## قدرت اضافه برای «کارت بعدی» هر بازیکن اینجا (مثل کاوه): [{"owner": int, "amount": int}] به ترتیب ثبت.
var next_card_buffs: Array[Dictionary] = []
## تعداد کارتی که هر بازیکن تا حالا اینجا گذاشته (برای «اولین کارت هر طرف»).
var played: Array[int] = [0, 0]


func to_dict() -> Dictionary:
	return {
		"def_id": def_id, "revealed": revealed,
		"cards": [CardInstance.list_to_dicts(cards[0]), CardInstance.list_to_dicts(cards[1])],
		"extra_slots": extra_slots.duplicate(), "next_card_buffs": next_card_buffs.duplicate(true),
		"played": played.duplicate(),
	}


static func from_dict(d: Dictionary) -> LocationState:
	var l: LocationState = LocationState.new()
	l.def_id = d["def_id"]
	l.revealed = d["revealed"]
	l.cards = [CardInstance.list_from_dicts(d["cards"][0]), CardInstance.list_from_dicts(d["cards"][1])]
	l.extra_slots = [int(d["extra_slots"][0]), int(d["extra_slots"][1])]
	l.played = [int(d["played"][0]), int(d["played"][1])]
	for b: Variant in d["next_card_buffs"]:
		l.next_card_buffs.append({"owner": int(b["owner"]), "amount": int(b["amount"])})
	return l


func copy() -> LocationState:
	var l: LocationState = LocationState.new()
	l.def_id = def_id
	l.revealed = revealed
	l.cards = [CardInstance.copy_list(cards[0]), CardInstance.copy_list(cards[1])]
	l.extra_slots = extra_slots.duplicate()
	l.next_card_buffs = next_card_buffs.duplicate(true)
	l.played = played.duplicate()
	return l
