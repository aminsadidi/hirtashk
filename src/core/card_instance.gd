class_name CardInstance
extends RefCounted
## یک کارت مشخص در مسابقه. uid در هر مسابقه یکتاست.

var uid: int = 0
var def_id: String = ""
var owner: int = 0
var power_base: int = 0
var power_mods: int = 0
## تغییر هزینه (مثلاً از cost_mod)؛ هزینه‌ی نهایی هیچ‌وقت زیر ۰ نمی‌رود.
var cost_mod: int = 0
## سهم اثرهای پایدار/پیوند در قدرت؛ فقط Ongoing.recompute آن را می‌نویسد.
var power_ongoing: int = 0
## تا پایان این نوبت پنهان است (فرمان گردآفرید): قدرتش حساب نمی‌شود، توانایی‌اش خاموش است و هدف نمی‌شود.
var hidden_until: int = 0
## توانایی یک‌بارمصرف این کارت (بازگشت جاویدان، سیمرغ) مصرف شده است.
var used: bool = false


func is_hidden(turn: int) -> bool:
	return turn <= hidden_until


func power() -> int:
	return power_base + power_mods + power_ongoing


func to_dict() -> Dictionary:
	return {"uid": uid, "def_id": def_id, "owner": owner, "power_base": power_base, "power_mods": power_mods, "cost_mod": cost_mod, "power_ongoing": power_ongoing, "hidden_until": hidden_until, "used": used}


static func from_dict(d: Dictionary) -> CardInstance:
	var c: CardInstance = CardInstance.new()
	c.uid = int(d["uid"])
	c.def_id = d["def_id"]
	c.owner = int(d["owner"])
	c.power_base = int(d["power_base"])
	c.power_mods = int(d["power_mods"])
	c.cost_mod = int(d["cost_mod"])
	c.power_ongoing = int(d["power_ongoing"])
	c.hidden_until = int(d.get("hidden_until", 0))
	c.used = bool(d.get("used", false))
	return c


static func list_to_dicts(cards: Array[CardInstance]) -> Array:
	var out: Array = []
	for c: CardInstance in cards:
		out.append(c.to_dict())
	return out


static func list_from_dicts(items: Array) -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	for d: Variant in items:
		out.append(CardInstance.from_dict(d))
	return out


func copy() -> CardInstance:
	var c: CardInstance = CardInstance.new()
	c.uid = uid
	c.def_id = def_id
	c.owner = owner
	c.power_base = power_base
	c.power_mods = power_mods
	c.cost_mod = cost_mod
	c.power_ongoing = power_ongoing
	c.hidden_until = hidden_until
	c.used = used
	return c


static func copy_list(cards: Array[CardInstance]) -> Array[CardInstance]:
	var out: Array[CardInstance] = []
	for c: CardInstance in cards:
		out.append(c.copy())
	return out
