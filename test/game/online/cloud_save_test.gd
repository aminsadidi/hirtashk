extends GdUnitTestSuite
## دارایی‌های بازیکن باید بی‌کم‌وکاست از یک گوشی به گوشی دیگر برسند.

const A: String = "user://cloud_a.json"
const B: String = "user://cloud_b.json"


func after_test() -> void:
	CloudSave.urgent = false
	OnlineHelper.set_account({})
	for p: String in [A, B]:
		for end: String in ["", ".bak", ".tmp", ".corrupt"]:
			DirAccess.remove_absolute(p + end)


## بازیکنی که همه‌چیز دارد؛ هیچ مقداری پیش‌فرض نیست.
func _rich() -> SaveData:
	var d: SaveData = PlayerData.load(A)
	var p: Profile = d.player
	for id: String in PlayerData.content().cards:
		p.collection.cards[id] = {"level": 3, "copies": 41}
	p.collection.coins = 98765
	p.gems = 432
	for i: int in ChestSlots.SIZE:
		p.chests.slots[i] = {"type": "pack_s", "state": "locked", "ready_at": 0}
	p.cycle_pos = 3
	p.pity = 7
	p.skip_day = 20000
	p.skip_count = 1
	p.card_until = 20030
	p.card_claimed = 20001
	p.skies.assign(Skies.ALL.keys() if typeof(Skies.ALL) == TYPE_DICTIONARY else Skies.ALL)
	p.sky = p.skies[-1]
	d.story_khan = 20
	d.story_stage = 2
	d.story_gold = 5
	Journey.state(d)["boons"] = ["jam", "join:simorgh"]
	d.wins = 150
	d.losses = 60
	d.tutorial_done = true
	d.deck_slot = 2
	d.commander = "simorgh"
	d.letter = "some_letter"
	d.login_day = 20000
	d.login_streak = 5
	d.puzzle_day = 20000
	d.puzzles_solved = 33
	d.story_skill = 1200
	d.story_streak = 4
	d.boss_losses = {"7": 2}
	for i: int in SaveData.MAX_GRANTED_TOKENS:
		d.add_granted("myket-token-%032d" % i)
	Missions.ensure(d.missions, 1766480000, 5)
	HeroBook.record(HeroBook.state(d.missions), true, PlayerData.content().cards.keys())
	Tales.earn(d.missions, TaleBook.total())
	return d


func test_everything_a_player_owns_reaches_the_other_phone() -> void:
	var rich: SaveData = _rich()
	assert_int(PlayerData.save(rich, A)).is_equal(OK)
	var blob: String = CloudSave.blob(A)
	assert_int(SaveStore.save(CloudSave.parse(blob), B)).is_equal(OK)
	assert_str(CloudSave.blob(B)).is_equal(blob)
	var plain: Dictionary = SaveData.new().to_dict()
	var sent: Dictionary = JSON.parse_string(blob)
	for key: String in plain: # میدان تازه‌ای به ذخیره اضافه شد؟ به _rich هم اضافه شود تا رسیدنش سنجیده شود
		if key not in ["version", "deck"]:
			assert_bool(str(sent[key]) != str(JSON.parse_string(JSON.stringify(plain[key])))).override_failure_message("%s was not filled" % key).is_true()


func test_a_full_collection_fits_in_the_cloud() -> void:
	PlayerData.save(_rich(), A)
	var bytes: int = CloudSave.blob(A).to_utf8_buffer().size()
	assert_int(bytes).is_less(CloudSave.MAX_BYTES / 2)


func test_a_purchase_does_not_wait() -> void:
	var now: int = CloudSave._last_try + 1000
	assert_bool(CloudSave.time_to_try(now)).is_false()
	CloudSave.urgent = true
	assert_bool(CloudSave.time_to_try(now)).is_true()
	CloudSave.urgent = false
	assert_bool(CloudSave.time_to_try(CloudSave._last_try + CloudSave.EVERY_MSEC)).is_true()


func test_a_code_from_an_older_version_turns_cloud_save_on() -> void:
	OnlineHelper.set_account({"pid": "abc123def456", "secret": "aa"})
	var client: OnlineClient = auto_free(OnlineClient.new())
	client.transport = FakeTransport.new()
	client.account_path = OnlineHelper.ACCOUNT_PATH
	client.load_account()
	client.handle_text('{"t":"welcome","v":1,"recoverable":true,"profile":{"pid":"abc123def456","name":"کاوه","rating":1000}}')
	assert_bool(AccountStore.load_from(OnlineHelper.ACCOUNT_PATH).auto_backup).is_true()
