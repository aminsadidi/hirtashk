class_name Collection
extends RefCounted
## کلکسیون کارت‌ها و سکه؛ سطح کارت فقط ظاهری است و قدرت را عوض نمی‌کند.

const MAX_LEVEL: int = 10
const COPIES: Array[int] = [0, 2, 4, 8, 16, 30, 50, 80, 120, 200]
const COINS: Array[int] = [0, 10, 25, 50, 100, 200, 400, 800, 1500, 3000]

var cards: Dictionary = {}  # id -> {"level": int, "copies": int}
var coins: int = 0


func owns(id: String) -> bool:
	return cards.has(id)


func add_card(id: String, copies: int = 0) -> void:
	if not cards.has(id):
		cards[id] = {"level": 1, "copies": 0}
	cards[id]["copies"] += copies


func level_of(id: String) -> int:
	return cards[id]["level"] if cards.has(id) else 0


## کد خطا یا "" اگر ارتقا ممکن باشد.
func check_level_up(id: String) -> String:
	if not cards.has(id):
		return "not_owned"
	var lv: int = cards[id]["level"]
	if lv >= MAX_LEVEL:
		return "max_level"
	if cards[id]["copies"] < COPIES[lv]:
		return "not_enough_copies"
	if coins < COINS[lv]:
		return "not_enough_coins"
	return ""


func can_level_up(id: String) -> bool:
	return check_level_up(id) == ""


func level_up(id: String) -> String:
	var err: String = check_level_up(id)
	if err != "":
		return err
	var lv: int = cards[id]["level"]
	cards[id]["copies"] -= COPIES[lv]
	coins -= COINS[lv]
	cards[id]["level"] = lv + 1
	return ""


func to_dict() -> Dictionary:
	return {"cards": cards.duplicate(true), "coins": coins}


static func from_dict(d: Dictionary) -> Collection:
	var c: Collection = Collection.new()
	c.coins = int(d["coins"])
	for id: String in d["cards"]:
		c.cards[id] = {"level": int(d["cards"][id]["level"]), "copies": int(d["cards"][id]["copies"])}
	return c
