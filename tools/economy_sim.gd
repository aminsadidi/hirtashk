extends SceneTree
## چند روز طول می‌کشد تا اولین کارت به هر سطح برسد؟ با همان ChestRoll/Collection/ChestSlots بازی.
## godot --headless --path . -s res://tools/economy_sim.gd -- [runs] [player]
## casual = ۳ برد در روز، active = ۸ برد، payer = ۸ برد + ۱۰۰ جم خریده در روز + بسته‌ی بزرگ خریدنی در هر جای خالی و سکه‌ی بی‌حساب،
## whale = بدترین حالت ممکن: ۲۴ ساعت بیدار، هر روز ۱۰۰۰ جم می‌خرد، صف باز شدن هرگز خالی نمی‌ماند (ارتقا فقط روی یک کارت پیش‌رو).

const PLAYERS: Dictionary = {
	"casual": {"gems": 0, "wins": 3, "checks": 3, "buys": false, "days": 1500},
	"active": {"gems": 0, "wins": 8, "checks": 6, "buys": false, "days": 1100},
	"payer": {"gems": 100, "wins": 8, "checks": 8, "buys": true, "days": 900},
	"whale": {"gems": 1000, "wins": 30, "checks": 96, "buys": true, "days": 500},
}
const DAY: int = 86400
const FREE_COINS_PER_DAY: int = 90  # ورود روزانه و حدود دو مأموریت


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var runs: int = int(args[0]) if args.size() > 0 else 20
	var names: Array = [args[1]] if args.size() > 1 else PLAYERS.keys()
	var db: ContentDb = ContentDb.new()
	db.load_all()
	for who: String in names:
		var reached: Array[Array] = []
		for lv: int in Collection.MAX_LEVEL + 1:
			reached.append([])
		var by_rarity: Dictionary = {}
		for r: int in runs:
			_play(PLAYERS[who], 1000 + r, db, reached, by_rarity)
		var line: String = "%-7s" % who
		for lv: int in range(2, Collection.MAX_LEVEL + 1):
			var days: Array = reached[lv]
			days.sort()
			line += "  L%d:%s" % [lv, "-" if days.size() < runs / 2.0 else str(days[days.size() / 2])]
		var top: Array = reached[Collection.MAX_LEVEL]
		print(line, "  | min L10: ", top[0] if not top.is_empty() else "-", "  first max: ", by_rarity)
	quit()


func _play(who: Dictionary, seed_value: int, db: ContentDb, reached: Array[Array], by_rarity: Dictionary) -> void:
	var p: Profile = Profile.new_profile(seed_value, db)
	var best: int = 1
	var missions: Dictionary = {}
	var checks: int = who["checks"]
	var step: int = (DAY if checks > 24 else 16 * 3600) / checks
	for day: int in int(who["days"]):
		p.collection.coins += FREE_COINS_PER_DAY
		p.gems += int(who["gems"])
		if day % 30 == 29: # لیگ: بدترین حالت، هر ماه بالاترین رده
			p.collection.coins += int(League.RANKS.back()["coins"])
			p.gems += int(League.RANKS.back()["gems"])
		if day < 25: # دفتر یاد: روزی یک نام زنده
			p.collection.coins += HeroBook.COINS
			p.gems += int(HeroBook.GEMS.get(day + 1, 0))
		var wins: int = 0
		for c: int in checks:
			var now: int = day * DAY + c * step
			while wins * checks < int(who["wins"]) * (c + 1):
				Profile.on_win(p)
				wins += 1
				# راه ماهانه: هر برد با یک باخت و روزی سه مأموریت (بدترین حالت برای سرعت)
				var walk: Dictionary = MonthPath.state(missions, p, now)
				MonthPath.earn(walk, true, 3 if wins == 1 else 0)
				MonthPath.earn(walk, false, 0)
				for reward: int in MonthPath.REWARDS.size():
					MonthPath.claim(walk, reward, p)
			if who["buys"]:
				p.collection.coins += 100000
				_fill(p)
			_tend(p, now)
			while _skip_one(p, now): # هر وقت جمش برسد
				if who["buys"]:
					_fill(p)
				_tend(p, now)
			for id: String in p.collection.cards:
				while p.collection.level_up(id) == "":
					var lv: int = p.collection.level_of(id)
					while best < lv:
						best += 1
						reached[best].append(day + 1)
						if best == Collection.MAX_LEVEL:
							var rarity: String = db.cards[id].rarity
							by_rarity[rarity] = int(by_rarity.get(rarity, 0)) + 1
							return
			while not UpgradeRoad.claim(missions, p).is_empty(): # راه ارتقا: هر جایزه همان لحظه
				pass


func _fill(p: Profile) -> void:
	while p.chests.add("pack_l"):
		pass


func _skip_one(p: Profile, now: int) -> bool:
	for i: int in ChestSlots.SIZE:
		if GemSkip.apply(p, i, now) == "":
			return true
	return false


## آماده‌ها را باز می‌کند و کوتاه‌ترین قفل را شروع می‌کند.
func _tend(p: Profile, now: int) -> void:
	var busy: bool = false
	for i: int in ChestSlots.SIZE:
		Profile.open_ready(p, i, now)
		busy = busy or p.chests.status(i, now) == "unlocking"
	if busy:
		return
	var pick: int = -1
	for i: int in ChestSlots.SIZE:
		if p.chests.status(i, now) == "locked" and (pick < 0 or ChestSlots.UNLOCK_SECONDS[p.chests.slots[i]["type"]] < ChestSlots.UNLOCK_SECONDS[p.chests.slots[pick]["type"]]):
			pick = i
	if pick >= 0:
		p.chests.start_unlock(pick, now)
