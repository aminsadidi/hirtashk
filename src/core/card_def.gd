class_name CardDef
extends RefCounted
## تعریف ثابت یک کارت (داده‌ی خالص، بدون وضعیت بازی).

const KINDS: Array[String] = ["hero", "soldier"]
const RARITIES: Array[String] = ["common", "rare", "epic", "legendary"]
const ERAS: Array[String] = ["myth", "kings", "modern"]

var id: String = ""
var name_fa: String = ""
var kind: String = ""
var rarity: String = ""
var era: String = ""
var cost: int = 0
var power: int = 0
var abilities: Array[Dictionary] = []
## همان abilities جدا شده بر پایه‌ی زمان اجرا (این‌ها در هر شبیه‌سازی ربات هزاران بار خوانده می‌شوند).
var on_reveal: Array[Dictionary] = []
## پایدار و پیوندهایی که در قدرت شریک‌اند (Ongoing.POWER_EFFECTS).
var passive_power: Array[Dictionary] = []
## متن کوتاه توانایی برای نمایش روی کارت (اختیاری؛ خالی = بدون توانایی).
var text_fa: String = ""


func to_dict() -> Dictionary:
	return {
		"id": id, "name_fa": name_fa, "kind": kind, "rarity": rarity, "era": era,
		"cost": cost, "power": power, "abilities": abilities.duplicate(true), "text_fa": text_fa,
	}


static func from_dict(d: Dictionary) -> CardDef:
	var c: CardDef = CardDef.new()
	c.id = d["id"]
	c.name_fa = d["name_fa"]
	c.kind = d["kind"]
	c.rarity = d["rarity"]
	c.era = d["era"]
	c.cost = int(d["cost"])
	c.power = int(d["power"])
	c.text_fa = String(d.get("text_fa", ""))
	for a: Variant in d["abilities"]:
		c.abilities.append((a as Dictionary).duplicate(true))
	for ab: Dictionary in c.abilities:
		if ab["trigger"] == "on_reveal":
			c.on_reveal.append(ab)
		elif (ab["trigger"] == "ongoing" or ab["trigger"] == "bond") and Ongoing.POWER_EFFECTS.has(ab["effect"]):
			c.passive_power.append(ab)
	return c
