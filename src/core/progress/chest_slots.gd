class_name ChestSlots
extends RefCounted
## چهار جایگاه صندوق؛ همزمان فقط یکی در حال باز شدن است. زمان از بیرون (ثانیه‌ی یونیکس) می‌آید.

const SIZE: int = 4
const STATES: Array[String] = ["locked", "unlocking", "ready"]
const UNLOCK_SECONDS: Dictionary = {"wood": 900, "silver": 10800, "gold": 28800}

var slots: Array = []  # عضو خالی = null، وگرنه {"type","state","ready_at"}


func _init() -> void:
	slots.resize(SIZE)


func add(type: String) -> bool:
	for i: int in SIZE:
		if slots[i] == null:
			slots[i] = {"type": type, "state": "locked", "ready_at": 0}
			return true
	return false


func is_full() -> bool:
	return not slots.has(null)


## "" یا یکی از: empty، busy، not_locked.
func start_unlock(slot: int, now: int) -> String:
	if slots[slot] == null:
		return "empty"
	for i: int in SIZE:
		if slots[i] != null and slots[i]["state"] == "unlocking" and now < slots[i]["ready_at"]:
			return "busy"
	if slots[slot]["state"] != "locked":
		return "not_locked"
	slots[slot]["state"] = "unlocking"
	slots[slot]["ready_at"] = now + int(UNLOCK_SECONDS[slots[slot]["type"]])
	return ""


## "empty" | "locked" | "unlocking" | "ready"
func status(slot: int, now: int) -> String:
	if slots[slot] == null:
		return "empty"
	var s: Dictionary = slots[slot]
	if s["state"] == "unlocking":
		_clamp_ready_at(s, now)
		if now >= s["ready_at"]:
			s["state"] = "ready"
	return s["state"]


func seconds_left(slot: int, now: int) -> int:
	if slots[slot] == null or slots[slot]["state"] == "locked":
		return 0
	if slots[slot]["state"] == "unlocking":
		_clamp_ready_at(slots[slot], now)
	return maxi(0, int(slots[slot]["ready_at"]) - now)


## ساعت دستگاه که روزی جلو بوده و بعد برگشته نباید صندوق را سال‌ها قفل نگه دارد: انتظار هیچ‌وقت از زمان کامل باز شدن بیشتر نمی‌شود.
func _clamp_ready_at(s: Dictionary, now: int) -> void:
	s["ready_at"] = mini(int(s["ready_at"]), now + int(UNLOCK_SECONDS[s["type"]]))


func take(slot: int) -> void:
	slots[slot] = null


func to_dict() -> Dictionary:
	return {"slots": slots.duplicate(true)}


static func from_dict(d: Dictionary) -> ChestSlots:
	var c: ChestSlots = ChestSlots.new()
	var raw: Variant = d.get("slots")
	if not raw is Array:
		return c
	for i: int in mini(SIZE, (raw as Array).size()):
		var s: Variant = raw[i]
		# نوع ناشناخته یا ورودی خراب = جایگاه خالی؛ وضعیت نامعتبر = قفل‌شده
		if not s is Dictionary or not UNLOCK_SECONDS.has(s.get("type")):
			continue
		var state: Variant = s.get("state")
		c.slots[i] = {"type": String(s["type"]), "state": state if state is String and STATES.has(state) else "locked",
			"ready_at": maxi(Lenient.int_or(s.get("ready_at"), 0), 0)}
	return c
