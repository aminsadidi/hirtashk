class_name LocationState
extends RefCounted
## وضعیت یک سنگر در مسابقه. cards[i] = کارت‌های بازیکن i به ترتیب گذاشتن.

var def_id: String = ""
var revealed: bool = false
var cards: Array = [[] as Array[CardInstance], [] as Array[CardInstance]]
var extra_slots: Array[int] = [0, 0]


func to_dict() -> Dictionary:
	return {
		"def_id": def_id, "revealed": revealed,
		"cards": [CardInstance.list_to_dicts(cards[0]), CardInstance.list_to_dicts(cards[1])],
		"extra_slots": extra_slots.duplicate(),
	}


static func from_dict(d: Dictionary) -> LocationState:
	var l: LocationState = LocationState.new()
	l.def_id = d["def_id"]
	l.revealed = d["revealed"]
	l.cards = [CardInstance.list_from_dicts(d["cards"][0]), CardInstance.list_from_dicts(d["cards"][1])]
	l.extra_slots = [int(d["extra_slots"][0]), int(d["extra_slots"][1])]
	return l
