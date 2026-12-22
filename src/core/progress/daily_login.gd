class_name DailyLogin
extends RefCounted
## جایزه‌ی ورود روزانه: چرخه‌ی ۷ روزه. روز = روز به وقت تهران (DayClock)؛ زمان از بیرون می‌آید.

const CYCLE: int = 7
const COINS: Array[int] = [10, 15, 20, 25, 30, 40]
const GEMS: Array[int] = [5, 5, 8, 8, 10, 10, 20]
const CHEST_TYPE: String = "pack_m"
## جای خالی برای صندوق روز هفتم نبود.
const FULL_SLOTS_COINS: int = 60


static func day_of(now: int) -> int:
	return DayClock.day_of(now)


## امروز می‌شود گرفت؟ (نه دوبار در یک روز، نه با ساعتِ عقب‌رفته)
static func can_claim(data: SaveData, now: int) -> bool:
	return day_of(now) > data.login_day


## شماره‌ی روز چرخه (۱ تا ۷) که با گرفتن در لحظه‌ی now به دست می‌آید.
static func next_streak(data: SaveData, now: int) -> int:
	if data.login_day >= 0 and day_of(now) - data.login_day == 1:
		return data.login_streak % CYCLE + 1
	return 1


## {} اگر نمی‌شود گرفت، وگرنه {"day", "coins", "gems", "chest" ("" یا نوع), "chest_full"}.
static func claim(data: SaveData, now: int) -> Dictionary:
	if not can_claim(data, now):
		return {}
	var streak: int = next_streak(data, now)
	var result: Dictionary = {"day": streak, "coins": 0, "gems": GEMS[streak - 1], "chest": "", "chest_full": false}
	if streak < CYCLE:
		result["coins"] = COINS[streak - 1]
	elif data.player.chests.add(CHEST_TYPE):
		result["chest"] = CHEST_TYPE
	else:
		result["coins"] = FULL_SLOTS_COINS
		result["chest_full"] = true
	data.player.collection.coins += int(result["coins"])
	data.player.gems += int(result["gems"])
	data.login_day = day_of(now)
	data.login_streak = streak
	return result
