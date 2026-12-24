extends GdUnitTestSuite
## M3-d: دراپ، باز کردن صندوق، pity و تعیین‌پذیری.


func _p(seed_value: int = 7) -> Profile:
	return Profile.new_profile(seed_value, TestFixture.db())


func _open(p: Profile, type: String) -> Dictionary:
	return ChestRoll.open(p, type, p.rng)


func test_new_profile_has_starter() -> void:
	var p: Profile = _p()
	assert_int(p.collection.cards.size()).is_equal(12)
	assert_int(p.collection.level_of("topchi")).is_equal(1)


## هدیه‌ی آغاز: شش برد نخست جایزه‌ی بی‌انتظار می‌دهند و همه‌ی کارت‌هایش تازه‌اند، با یک بی‌همتای حتمی.
func test_welcome_gifts_are_ready_and_bring_only_new_cards() -> void:
	for seed_value: int in 12:
		var p: Profile = Profile.new_profile(seed_value, _p().db)
		var legendary: bool = false
		for type: String in Profile.WELCOME:
			assert_str(Profile.on_win(p)).is_equal(type)
			assert_str(p.chests.status(0, 0)).is_equal("ready")
			var rewards: Dictionary = Profile.open_ready(p, 0, 0)
			for card: Dictionary in rewards["cards"]:
				assert_bool(card["new"]).is_true()
				legendary = legendary or (type == "pack_l" and p.db.cards[card["id"]].rarity == "legendary")
		assert_bool(legendary).is_true()
		assert_int(p.collection.cards.size()).is_greater(Profile.STARTER.size() + 12)
		assert_str(Profile.on_win(p)).is_equal(Profile.CYCLE[0])
		assert_str(p.chests.status(0, 0)).is_not_equal("ready")


## هدیه‌ی آغازِ بازنشده و شمارنده‌اش با ذخیره می‌ماند؛ بازیکن قدیمیِ پرکارت آن را دوباره نمی‌گیرد.
func test_welcome_survives_the_save_and_skips_old_players() -> void:
	var p: Profile = _p()
	Profile.on_win(p)
	var again: Profile = Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())), p.db)
	assert_int(again.welcome).is_equal(1)
	for card: Dictionary in Profile.open_ready(again, 0, 0)["cards"]:
		assert_bool(card["new"]).is_true()
	var old: Dictionary = p.to_dict()
	old.erase("welcome")
	assert_int(Profile.from_dict(old, p.db).welcome).is_equal(0)
	for id: String in p.db.cards.keys().slice(0, 25):
		if not p.collection.owns(id):
			p.collection.add_card(id, 1)
	old = p.to_dict()
	old.erase("welcome")
	assert_int(Profile.from_dict(old, p.db).welcome).is_equal(Profile.WELCOME.size())


func test_drop_cycle_order() -> void:
	var p: Profile = _p()
	p.welcome = Profile.WELCOME.size()
	var got: Array[String] = []
	for i: int in 12:
		got.append(Profile.on_win(p))
		p.chests.take(0)
		for j: int in 4:
			p.chests.take(j)
	assert_array(got).is_equal(Profile.CYCLE)
	assert_str(Profile.on_win(p)).is_equal(Profile.CYCLE[0])


func test_no_advance_when_full() -> void:
	var p: Profile = _p()
	p.welcome = Profile.WELCOME.size()
	for i: int in 4:
		Profile.on_win(p)
	assert_int(p.cycle_pos).is_equal(4)
	assert_str(Profile.on_win(p)).is_equal("")
	assert_int(p.cycle_pos).is_equal(4)


func test_packs_give_only_different_cards() -> void:
	var p: Profile = _p()
	for type: String in ChestRoll.PACKS:
		var cfg: Dictionary = ChestRoll.PACKS[type]
		for i: int in 40:
			var coins: int = p.collection.coins
			var r: Dictionary = _open(p, type)
			assert_int(r["coins"]).is_equal(0)
			assert_int(p.collection.coins).is_equal(coins)
			assert_int(r["cards"].size()).is_equal(cfg["picks"])
			var ids: Dictionary = {}
			for c: Dictionary in r["cards"]:
				assert_int(c["copies"]).is_equal(cfg["copies"][TestFixture.db().cards[c["id"]].rarity])
				ids[c["id"]] = true
			assert_int(ids.size()).is_equal(cfg["picks"])


func test_pouches_give_no_cards_and_leave_pity_alone() -> void:
	var p: Profile = _p()
	p.pity = 12
	for type: String in ChestRoll.POUCHES:
		var cfg: Dictionary = ChestRoll.POUCHES[type]
		for i: int in 40:
			var before: int = p.collection.coins
			var r: Dictionary = _open(p, type)
			assert_array(r["cards"]).is_empty()
			if r["gems"] == 0: # کیسه‌ی جم‌دار سکه ندارد
				assert_int(r["coins"]).is_between(cfg["min"], cfg["max"])
			assert_int(p.collection.coins).is_equal(before + r["coins"])
	assert_int(p.pity).is_equal(12)


func test_bigger_packs_end_with_a_guaranteed_rarity() -> void:
	var p: Profile = _p()
	for type: String in ["pack_m", "pack_l"]:
		var floor_rank: int = ChestRoll.RARITIES.find(ChestRoll.PACKS[type]["floor"])
		for i: int in 40:
			var last: Dictionary = _open(p, type)["cards"].back()
			assert_int(ChestRoll.RARITIES.find(TestFixture.db().cards[last["id"]].rarity)).is_greater_equal(floor_rank)


## خریدار بی‌حساب: صف باز شدن روزی فقط ۳ بسته‌ی بزرگ جا دارد؛ در ۶ ماه با سکه‌ی نامحدود هیچ کارتی به سطح آخر نمی‌رسد.
func test_no_card_is_maxed_in_six_months_of_buying() -> void:
	assert_int(3 * ChestSlots.UNLOCK_SECONDS["pack_l"]).is_equal(86400)
	var db: ContentDb = PlayerData.content()
	for seed_value: int in [1, 2, 3]:
		var p: Profile = Profile.new_profile(seed_value, db)
		p.collection.coins = 100000000
		var best: int = 1
		for i: int in 180 * 3:
			ChestRoll.open(p, "pack_l", p.rng)
			if i == 20: # یک هفته: کارت زیاد می‌آید ولی ارتقا کم‌کم سخت می‌شود
				best = _level_all(p)
				assert_int(best).is_between(4, 6)
		best = _level_all(p)
		assert_int(best).is_between(8, Collection.MAX_LEVEL - 1)


func _level_all(p: Profile) -> int:
	var best: int = 1
	for id: String in p.collection.cards:
		while p.collection.level_up(id) == "":
			pass
		best = maxi(best, p.collection.level_of(id))
	return best


func test_same_seed_same_rewards() -> void:
	var a: Profile = _p(99)
	var b: Profile = _p(99)
	for t: String in ["pack_s", "pouch_m", "pack_m", "pack_l"]:
		assert_dict(_open(a, t)).is_equal(_open(b, t))
	assert_dict(a.to_dict()).is_equal(b.to_dict())


func test_round_trip_mid_way_same_next_rewards() -> void:
	var a: Profile = _p(5)
	_open(a, "pack_l")
	_open(a, "pouch_m")
	var b: Profile = Profile.from_dict(a.to_dict(), TestFixture.db())
	for t: String in ["pack_l", "pouch_s", "pack_m"]:
		assert_dict(_open(a, t)).is_equal(_open(b, t))
	assert_dict(a.to_dict()).is_equal(b.to_dict())


func test_pity_forces_legendary_and_resets() -> void:
	var p: Profile = _p()
	p.pity = 30
	var r: Dictionary = _open(p, "pack_s")
	assert_str(TestFixture.db().cards[r["cards"][0]["id"]].rarity).is_equal("legendary")
	assert_int(p.pity).is_equal(0)


func test_pity_counts_up_without_legendary() -> void:
	var p: Profile = _p()
	var streak: int = 0
	for i: int in 60:
		var had: bool = false
		var r: Dictionary = _open(p, "pack_s")
		for c: Dictionary in r["cards"]:
			had = had or TestFixture.db().cards[c["id"]].rarity == "legendary"
		streak = 0 if had else streak + 1
		assert_int(p.pity).is_equal(streak)
		assert_int(p.pity).is_less(31)


func test_new_cards_become_owned() -> void:
	var p: Profile = _p()
	var owned_before: int = p.collection.cards.size()
	var seen_new: bool = false
	for i: int in 30:
		for c: Dictionary in _open(p, "pack_l")["cards"]:
			assert_bool(p.collection.owns(c["id"])).is_true()
			seen_new = seen_new or c["new"]
	assert_bool(seen_new).is_true()
	assert_int(p.collection.cards.size()).is_greater(owned_before)


func test_open_ready() -> void:
	var p: Profile = _p()
	p.welcome = Profile.WELCOME.size()
	Profile.on_win(p)
	assert_dict(Profile.open_ready(p, 0, 0)).is_empty()
	p.chests.start_unlock(0, 100)
	assert_dict(Profile.open_ready(p, 0, 999)).is_empty()
	var r: Dictionary = Profile.open_ready(p, 0, 1000)
	assert_int(r["cards"].size()).is_equal(3)
	assert_bool(p.chests.slots[0] == null).is_true()
	assert_int(p.collection.coins).is_equal(r["coins"])


## جدول شانسی که فروشگاه نشان می‌دهد همان چیزی است که واقعاً از بسته درمی‌آید.
func test_shown_odds_match_what_packs_really_give() -> void:
	var db: ContentDb = TestFixture.db()
	for type: String in ChestRoll.PACKS:
		var seen: Array[Dictionary] = [{}, {}]
		var picks: int = ChestRoll.PACKS[type]["picks"]
		var rounds: int = 3000
		for i: int in rounds:
			var p: Profile = Profile.new_profile(i + 1, db)
			var cards: Array = ChestRoll.open(p, type, p.rng)["cards"]
			for k: int in [0, picks - 1]:
				var rarity: String = db.cards[cards[k]["id"]].rarity
				var bucket: Dictionary = seen[0 if k == 0 else 1]
				bucket[rarity] = int(bucket.get(rarity, 0)) + 1
		for last: int in 2:
			var shown: Dictionary = ChestRoll.odds_of(type, last == 1)
			var sum: int = 0
			for rarity: String in ChestRoll.RARITIES:
				sum += int(shown.get(rarity, 0))
				var real: float = float(seen[last].get(rarity, 0)) / rounds * 1000.0
				assert_float(real).is_between(int(shown.get(rarity, 0)) - 35.0, int(shown.get(rarity, 0)) + 35.0)
			assert_int(sum).is_equal(1000)
