class_name OccasionTest
extends GdUnitTestSuite
## مناسبت‌های فروشگاه: تاریخ خودکار هر سال، هدیه‌ی یک‌باره و بسته‌ای که دیر می‌رسد.


## ظهر تهران در روز شمسی.
static func at(year: int, month: int, day: int) -> int:
	var d: int = Jalali.ANCHOR_DAY
	while Jalali.from_day(d) != {"year": year, "month": month, "day": day}:
		d += 1
	return d * 86400 + 8 * 3600


func test_dates_come_back_every_year() -> void:
	for year: int in [1405, 1406, 1410]:
		assert_str(Occasion.today(at(year, 2, 25))["id"]).is_equal("shahnameh")
		assert_str(Occasion.today(at(year, 8, 7))["id"]).is_equal("kourosh")
		assert_str(Occasion.today(at(year, 8, 7))["key"]).is_equal("kourosh-%d" % year)
		assert_str(Occasion.today(at(year, 9, 30))["id"]).is_equal("yalda")
		assert_str(Occasion.today(at(year, 12, 5))["id"]).is_equal("esfandgan") # از ماه می‌گذرد
		assert_dict(Occasion.today(at(year, 8, 10))).is_empty()
	assert_int(Occasion.today(at(1406, 8, 5))["left"]).is_equal(5)
	assert_int(Occasion.today(at(1406, 8, 9))["left"]).is_equal(1)


func test_every_occasion_lasts_its_full_time_without_overlap() -> void:
	var seen: Dictionary = {}
	for i: int in 365:
		var o: Dictionary = Occasion.today(at(1406, 1, 1) + i * 86400)
		if not o.is_empty():
			seen[o["id"]] = int(seen.get(o["id"], 0)) + 1
	for o: Dictionary in Occasion.ALL:
		assert_int(seen.get(o["id"], 0)).is_equal(o["days"])
		assert_bool(PlayerData.content().cards.has(o["card"])).is_true()


func test_gift_once_per_occasion() -> void:
	var p: Profile = Profile.new_profile(1, PlayerData.content())
	assert_dict(Occasion.claim_gift(p, at(1406, 8, 1))).is_empty()
	assert_dict(Occasion.claim_gift(p, at(1406, 8, 5))).is_equal(Occasion.GIFT)
	p = Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())), PlayerData.content())
	assert_dict(Occasion.claim_gift(p, at(1406, 8, 6))).is_empty()
	assert_int(p.gems).is_equal(10)
	assert_bool(Occasion.gift_ready(p, at(1407, 8, 5))).is_true() # سال بعد دوباره


func test_a_purchase_that_arrives_late_still_gives_the_same_hero() -> void:
	var p: Profile = Profile.new_profile(1, PlayerData.content())
	assert_dict(Store.grant(Occasion.PACK_BIG, p, at(1406, 8, 20))).is_equal({"coins": 800, "gems": 400, "chest": "pack_l"})
	assert_int(p.collection.cards["kourosh"]["copies"]).is_equal(4)
	assert_bool(Occasion.bought(p, Occasion.PACK_BIG, at(1406, 8, 6))).is_true()
	assert_bool(Occasion.bought(p, Occasion.PACK, at(1406, 8, 6))).is_false()
	assert_bool(Occasion.bought(p, Occasion.PACK_BIG, at(1406, 9, 28))).is_false()
