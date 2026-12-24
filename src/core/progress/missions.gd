class_name Missions
extends RefCounted
## مأموریت‌های روزانه: سه مأموریت در هر روز، انتخاب قطعی از روی روز تهران (DayClock) و بذر بازیکن.
## حالت یک Dictionary ساده است: {"day", "seed", "list": [{"id", "progress", "claimed"}]}.

const COUNT: int = 3
## id، متن، هدف، پاداش سکه (۲۰ تا ۵۰).
const POOL: Array[Dictionary] = [
	{"id": "win2", "text": "۲ مسابقه ببر", "goal": 2, "reward": 30},
	{"id": "win3", "text": "۳ مسابقه ببر", "goal": 3, "reward": 50},
	{"id": "kings3", "text": "با ۳ کارت شاهان در یک سنگر ببر", "goal": 1, "reward": 40},
	{"id": "rajaz_win", "text": "یک بار رجز بخوان و ببر", "goal": 1, "reward": 30},
	{"id": "myth5", "text": "۵ کارت اسطوره بازی کن", "goal": 5, "reward": 25},
	{"id": "modern5", "text": "۵ کارت معاصر بازی کن", "goal": 5, "reward": 25},
	{"id": "big10", "text": "یک سنگر را با ۱۰+ قدرت ببر", "goal": 1, "reward": 35},
	{"id": "play12", "text": "۱۲ کارت بازی کن", "goal": 12, "reward": 20},
]


static func day_of(now: int) -> int:
	return DayClock.day_of(now)


## ثانیه‌های مانده تا مأموریت‌های تازه (نیمه‌شب تهران).
static func seconds_left(now: int) -> int:
	return DayClock.seconds_left(now)


static func def_of(id: String) -> Dictionary:
	for m: Dictionary in POOL:
		if m["id"] == id:
			return m
	return {}


## مأموریت‌های امروز را می‌سازد؛ اگر روز عوض شده یا حالت خراب است از نو شروع می‌شود. d را درجا تغییر می‌دهد و برمی‌گرداند.
## (JSON عددها را اعشاری می‌خواند، پس همه‌چیز اینجا به عدد صحیح برمی‌گردد.)
static func ensure(d: Dictionary, now: int, seed_value: int = 0) -> Dictionary:
	d["seed"] = _num(d.get("seed"), seed_value)
	var list: Array = _clean(d.get("list"))
	var saved_day: int = _num(d.get("day"), -1)
	# ساعت عقب‌رفته (روز ذخیره‌شده در آینده): همان مأموریت‌ها می‌مانند تا با برگشتن ساعت دوباره ساخته و جایزه‌اش دوباره داده نشود.
	if saved_day >= day_of(now) and not list.is_empty():
		d["day"] = saved_day
		d["list"] = list
		return d
	d["day"] = day_of(now)
	d["list"] = _pick(int(d["seed"]), day_of(now))
	return d


static func _num(v: Variant, fallback: int) -> int:
	return int(v) if v is int or v is float else fallback


## فهرست سالم با عدد صحیح، یا [] اگر ساختار نامعتبر باشد.
static func _clean(list: Variant) -> Array:
	var out: Array = []
	if not list is Array or (list as Array).size() != COUNT:
		return out
	for m: Variant in list:
		if not m is Dictionary or def_of(str((m as Dictionary).get("id", ""))).is_empty():
			return []
		out.append({"id": m["id"], "progress": maxi(_num(m.get("progress"), 0), 0), "claimed": m.get("claimed") is bool and m["claimed"]})
	return out


static func _pick(seed_value: int, day: int) -> Array:
	var idx: Array = range(POOL.size())
	Pcg32.new(seed_value + day).shuffle(idx)
	var list: Array = []
	for i: int in COUNT:
		list.append({"id": POOL[idx[i]]["id"], "progress": 0, "claimed": false})
	return list


## نتیجه‌ی یک مسابقه را روی مأموریت‌های امروز اعمال می‌کند (d درجا تغییر می‌کند).
## summary: {won, rajaz_used, cards_played_by_era, max_location_power_won, kings_in_one_location}.
static func record(d: Dictionary, summary: Dictionary, now: int) -> Dictionary:
	ensure(d, now)
	for m: Dictionary in d["list"]:
		var def: Dictionary = def_of(m["id"])
		m["progress"] = mini(int(m["progress"]) + _gain(m["id"], summary), int(def["goal"]))
	return d


static func _gain(id: String, s: Dictionary) -> int:
	var won: bool = bool(s.get("won", false))
	var eras: Dictionary = s.get("cards_played_by_era", {})
	match id:
		"win2", "win3":
			return 1 if won else 0
		"kings3":
			return 1 if won and int(s.get("kings_in_one_location", 0)) >= 3 else 0
		"rajaz_win":
			return 1 if won and bool(s.get("rajaz_used", false)) else 0
		"myth5":
			return int(eras.get("myth", 0))
		"modern5":
			return int(eras.get("modern", 0))
		"big10":
			return 1 if won and int(s.get("max_location_power_won", 0)) >= 10 else 0
		"play12":
			return int(eras.get("myth", 0)) + int(eras.get("kings", 0)) + int(eras.get("modern", 0))
	return 0


static func is_complete(m: Dictionary) -> bool:
	return int(m["progress"]) >= int(def_of(m["id"])["goal"])


## سکه‌ی مأموریت i را یک‌بار به کلکسیون می‌دهد؛ مقدار سکه یا ۰ (ناتمام یا گرفته‌شده).
static func claim(d: Dictionary, i: int, collection: Collection) -> int:
	if i < 0 or i >= (d["list"] as Array).size():
		return 0
	var m: Dictionary = d["list"][i]
	if m["claimed"] or not is_complete(m):
		return 0
	m["claimed"] = true
	var coins: int = int(def_of(m["id"])["reward"])
	collection.coins += coins
	return coins


## خلاصه‌ی مسابقه‌ی تمام‌شده برای بازیکن player. رجز در MatchState فقط برای نوبت جاری می‌ماند،
## پس تخته آن را از رویداد «rajaz» (data.player == player) می‌گیرد و در rajaz_used می‌دهد.
## کارت‌های بازی‌شده = کارت‌های روی تخته در پایان و کارت‌های نابودشده (آن‌ها هم بازی شده بودند).
static func summarize(state: MatchState, player: int, rajaz_used: bool = false) -> Dictionary:
	var eras: Dictionary = {"myth": 0, "kings": 0, "modern": 0}
	var cards: Array[String] = []
	var best_power: int = 0
	var kings_max: int = 0
	for i: int in state.locations.size():
		var kings: int = 0
		for c: CardInstance in (state.locations[i] as LocationState).cards[player]:
			if not cards.has(c.def_id):
				cards.append(c.def_id)
			var era: String = (state.db.cards[c.def_id] as CardDef).era
			eras[era] = int(eras.get(era, 0)) + 1
			kings += 1 if era == "kings" else 0
		kings_max = maxi(kings_max, kings)
		var mine: int = RulesEngine.location_power(state, i, player)
		if mine > RulesEngine.location_power(state, i, 1 - player):
			best_power = maxi(best_power, mine)
	for c: CardInstance in state.players[player].graveyard:
		var era: String = (state.db.cards[c.def_id] as CardDef).era
		eras[era] = int(eras.get(era, 0)) + 1
	return {"won": state.winner == player, "rajaz_used": rajaz_used, "cards_played_by_era": eras,
		"max_location_power_won": best_power, "kings_in_one_location": kings_max, "cards": cards}
