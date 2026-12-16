class_name MatchConfig
extends RefCounted
## ورودی ساخت مسابقه. db فقط مرجع محتواست و در to_dict نمی‌آید.

const DECK_SIZE: int = 12
const LOCATION_COUNT: int = 3

var db: ContentDb
var decks: Array = [[] as Array[String], [] as Array[String]]
var commanders: Array[String] = ["hirtashk", "hirtashk"]
## اگر خالی باشد، همه‌ی سنگرهای db (مرتب‌شده) کاندیدند.
var location_pool: Array[String] = []
var start_hand: int = 3


func to_dict() -> Dictionary:
	return {"decks": [decks[0].duplicate(), decks[1].duplicate()], "commanders": commanders.duplicate(),
		"location_pool": location_pool.duplicate(), "start_hand": start_hand}
