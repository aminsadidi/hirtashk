class_name BotCollection
extends RefCounted
## کلکسیونی که بازیکن واقعی با matches_played بازی احتمالاً دارد: کارت‌های شروع + صندوق‌های یک بازیکن معمولی،
## با همان ChestRoll. قطعی و فقط صحیح.

## نرخ برد بازیکن معمولی (permille)؛ فقط برد صندوق می‌آورد.
const WIN_PERMILLE: int = 550
## چرخه‌ی صندوق بات‌ها؛ با سرور یکی است و با جایزه‌های بازیکن عوض نمی‌شود.
const CYCLE: Array[String] = ["wood", "wood", "silver", "wood", "wood", "silver", "wood", "gold", "wood", "silver", "wood", "silver"]


## کارت‌های محتمل (مرتب). matches_played = ۰ فقط STARTER.
static func simulate(matches_played: int, seed_value: int, db: ContentDb) -> Array[String]:
	var p: Profile = Profile.new_profile(seed_value, db)
	@warning_ignore("integer_division")
	var wins: int = maxi(0, matches_played) * WIN_PERMILLE / 1000
	for i: int in wins:
		ChestRoll.open(p, CYCLE[i % CYCLE.size()], p.rng)
	var out: Array[String] = []
	for id: String in p.collection.cards:
		out.append(id)
	out.sort()
	return out
