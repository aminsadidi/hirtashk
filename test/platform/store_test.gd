extends GdUnitTestSuite
## فروشگاه با درگاه آزمایشی: جایزه‌ها، تکرار نشدن توکن، صندوق پر، بسته‌ی شروع و بازیابی.

const SAVE: String = "user://store_test_save.json"
const LEDGER: String = "user://store_test_purchases.json"

var fake: FakeBackend
var store: Store
var statuses: Array[String] = []


func before_test() -> void:
	_clean()
	fake = FakeBackend.new()
	store = Store.new(fake, SAVE, LEDGER)
	statuses = []
	store.status_changed.connect(func(code: String) -> void: statuses.append(code))
	var data: SaveData = SaveData.new()
	data.player = Profile.new_profile(3, PlayerData.content())
	PlayerData.save(data, SAVE)


func after_test() -> void:
	_clean()


func _clean() -> void:
	for base: String in [SAVE, LEDGER]:
		for suffix: String in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(base + suffix):
				DirAccess.remove_absolute(base + suffix)


func _profile() -> Profile:
	return PlayerData.load(SAVE).player


func _fill_chests() -> void:
	var data: SaveData = PlayerData.load(SAVE)
	while data.player.chests.add("wood"):
		pass
	PlayerData.save(data, SAVE)


func test_grant_per_sku() -> void:
	var p: Profile = Profile.new_profile(1, PlayerData.content())
	assert_dict(Store.grant(Store.COINS_SMALL, p)).is_equal({"coins": 100, "chest": ""})
	assert_dict(Store.grant(Store.COINS_LARGE, p)).is_equal({"coins": 600, "chest": ""})
	assert_int(p.collection.coins).is_equal(700)
	assert_dict(Store.grant(Store.GOLD_CHEST, p)).is_equal({"coins": 0, "chest": "gold"})
	assert_str(p.chests.slots[0]["type"]).is_equal("gold")
	assert_dict(Store.grant(Store.STARTER_PACK, p)).is_equal({"coins": 300, "chest": "silver"})
	assert_int(p.collection.coins).is_equal(1000)
	assert_str(p.chests.slots[1]["type"]).is_equal("silver")
	assert_dict(Store.grant("nope", p)).is_empty()


func test_grant_refuses_chest_when_full_without_changes() -> void:
	var p: Profile = Profile.new_profile(1, PlayerData.content())
	while p.chests.add("wood"):
		pass
	assert_dict(Store.grant(Store.GOLD_CHEST, p)).is_empty()
	assert_dict(Store.grant(Store.STARTER_PACK, p)).is_empty()
	assert_int(p.collection.coins).is_equal(0)
	assert_dict(Store.grant(Store.COINS_SMALL, p)).is_equal({"coins": 100, "chest": ""})


func test_buy_grants_and_consumes() -> void:
	store.buy(Store.COINS_LARGE)
	assert_array(statuses).is_equal(["purchasing", "success"])
	assert_int(_profile().collection.coins).is_equal(600)
	assert_int(fake.consumed.size()).is_equal(1)
	assert_array(fake.owned).is_empty()


func test_same_token_twice_grants_once() -> void:
	fake.fixed_token = "tok-1"
	store.buy(Store.COINS_SMALL)
	store.buy(Store.COINS_SMALL)
	assert_int(_profile().collection.coins).is_equal(100)
	assert_array(statuses).is_equal(["purchasing", "success", "purchasing", "success"])
	assert_bool(PurchaseLedger.load_from(LEDGER).has("tok-1")).is_true()


func test_gold_chest_refused_when_full_and_not_charged() -> void:
	_fill_chests()
	store.buy(Store.GOLD_CHEST)
	assert_array(statuses).is_equal(["full"])
	assert_int(fake.purchase_calls).is_equal(0)
	assert_int(_profile().collection.coins).is_equal(0)


func test_gold_chest_goes_into_free_slot() -> void:
	store.buy(Store.GOLD_CHEST)
	assert_str(_profile().chests.slots[0]["type"]).is_equal("gold")


func test_cancel_and_failure_grant_nothing() -> void:
	fake.mode = "cancel"
	store.buy(Store.COINS_SMALL)
	fake.mode = "fail"
	store.buy(Store.COINS_SMALL)
	assert_array(statuses).is_equal(["purchasing", "cancelled", "purchasing", "failed"])
	assert_int(_profile().collection.coins).is_equal(0)
	assert_bool(store.is_busy()).is_false()


func test_starter_pack_only_once() -> void:
	store.buy(Store.STARTER_PACK)
	assert_int(_profile().collection.coins).is_equal(300)
	assert_str(_profile().chests.slots[0]["type"]).is_equal("silver")
	assert_bool(PurchaseLedger.load_from(LEDGER).starter_pack).is_true()
	assert_int(fake.consumed.size()).is_equal(0) # دائمی است، مصرف نمی‌شود
	store.buy(Store.STARTER_PACK)
	assert_str(statuses[-1]).is_equal("owned")
	assert_int(fake.purchase_calls).is_equal(1)
	assert_int(_profile().collection.coins).is_equal(300)


func test_restore_with_unprocessed_starter_token_grants_once() -> void:
	# ریشه‌ی باگ: پرداخت شده ولی هیچ رکوردی نیست (نصب تازه) = جایزه باید برسد
	fake.owned = [{"sku": Store.STARTER_PACK, "token": "old-starter"}]
	store.restore()
	assert_bool(PurchaseLedger.load_from(LEDGER).starter_pack).is_true()
	assert_int(_profile().collection.coins).is_equal(300)
	assert_str(statuses[-1]).is_equal("restored")
	store.restore()
	assert_str(statuses[-1]).is_equal("nothing_to_restore")
	assert_int(_profile().collection.coins).is_equal(300)
	store.buy(Store.STARTER_PACK)
	assert_str(statuses[-1]).is_equal("owned")


func test_true_restore_with_granted_record_does_not_regrant() -> void:
	store.buy(Store.STARTER_PACK)
	fake.owned = [{"sku": Store.STARTER_PACK, "token": "other-token"}]
	store.restore()
	assert_int(_profile().collection.coins).is_equal(300)
	assert_str(statuses[-1]).is_equal("nothing_to_restore")


func test_lost_callback_starter_pack_is_granted_on_recovery() -> void:
	fake.mode = "lost"
	store.buy(Store.STARTER_PACK)
	assert_bool(PurchaseLedger.load_from(LEDGER).is_pending(Store.STARTER_PACK)).is_true()
	assert_int(_profile().collection.coins).is_equal(0)
	# برنامه مرده و دوباره باز شده: فروشگاه تازه با همان فایل‌ها
	var again: Store = Store.new(fake, SAVE, LEDGER)
	again.start()
	assert_int(_profile().collection.coins).is_equal(300)
	assert_str(_profile().chests.slots[0]["type"]).is_equal("silver")
	var ledger: PurchaseLedger = PurchaseLedger.load_from(LEDGER)
	assert_bool(ledger.starter_pack).is_true()
	assert_bool(ledger.is_pending(Store.STARTER_PACK)).is_false()
	again.restore()
	assert_int(_profile().collection.coins).is_equal(300)


func test_cancel_clears_pending_marker() -> void:
	fake.mode = "cancel"
	store.buy(Store.STARTER_PACK)
	assert_bool(PurchaseLedger.load_from(LEDGER).is_pending(Store.STARTER_PACK)).is_false()


func test_crash_between_profile_save_and_ledger_save_neither_double_grants_nor_loses() -> void:
	# شبیه‌سازی: پروفایل با جایزه نوشته شد ولی دفتر هنوز نه
	var data: SaveData = PlayerData.load(SAVE)
	Store.grant(Store.COINS_SMALL, data.player)
	data.add_granted("tok-crash")
	PlayerData.save(data, SAVE)
	assert_str(store.process(Store.COINS_SMALL, "tok-crash")).is_equal("success")
	assert_int(_profile().collection.coins).is_equal(100)
	assert_bool(PurchaseLedger.load_from(LEDGER).has("tok-crash")).is_true()
	# و خرابی پیش از ذخیره‌ی پروفایل: هیچ رکوردی نیست، جایزه بعداً کامل می‌رسد
	assert_str(store.process(Store.COINS_SMALL, "tok-fresh")).is_equal("success")
	assert_int(_profile().collection.coins).is_equal(200)


func test_busy_during_recovery_and_buy_is_not_started() -> void:
	var slow: SlowOwnedBackend = SlowOwnedBackend.new()
	var s: Store = Store.new(slow, SAVE, LEDGER)
	var got: Array[String] = []
	s.status_changed.connect(func(code: String) -> void: got.append(code))
	s.start()
	assert_bool(s.is_busy()).is_true()
	s.buy(Store.COINS_SMALL)
	assert_int(slow.purchase_calls).is_equal(0)
	assert_array(got).is_equal(["purchasing"])
	slow.finish()
	assert_bool(s.is_busy()).is_false()
	s.buy(Store.COINS_SMALL)
	assert_int(_profile().collection.coins).is_equal(100)


func test_restore_during_recovery_still_reports_a_status() -> void:
	var slow: SlowOwnedBackend = SlowOwnedBackend.new()
	var s: Store = Store.new(slow, SAVE, LEDGER)
	var got: Array[String] = []
	s.status_changed.connect(func(code: String) -> void: got.append(code))
	s.start()
	s.restore()
	assert_array(got).is_empty()
	slow.finish()
	assert_array(got).is_equal(["nothing_to_restore"])
	assert_bool(s.is_busy()).is_false()


class SlowOwnedBackend extends FakeBackend:
	func query_owned() -> void:
		pass

	func finish() -> void:
		owned_loaded.emit(owned.duplicate(true))


func test_restore_does_not_regrant_processed_consumable() -> void:
	fake.fixed_token = "tok-2"
	store.buy(Store.COINS_SMALL)
	fake.owned = [{"sku": Store.COINS_SMALL, "token": "tok-2"}] # مصرف نشده بود
	store.restore()
	assert_int(_profile().collection.coins).is_equal(100)
	assert_array(fake.owned).is_empty() # فقط مصرف شد
	assert_str(statuses[-1]).is_equal("nothing_to_restore")


func test_restore_grants_unprocessed_paid_consumable_once() -> void:
	fake.owned = [{"sku": Store.COINS_SMALL, "token": "pending-1"}]
	store.restore()
	store.restore()
	assert_int(_profile().collection.coins).is_equal(100)


func test_unavailable_backend() -> void:
	var s: Store = Store.new(StoreBackend.new(), SAVE, LEDGER)
	var got: Array[String] = []
	s.status_changed.connect(func(code: String) -> void: got.append(code))
	s.buy(Store.COINS_SMALL)
	s.restore()
	assert_array(got).is_equal(["unavailable", "unavailable"])
	assert_bool(s.is_available()).is_false()


func test_myket_backend_unavailable_off_android() -> void:
	var b: MyketBackend = MyketBackend.new()
	assert_bool(b.is_available()).is_false()
	assert_str(b.unavailable_reason()).is_equal("not_installed")
	assert_str(MyketBackend.public_key()).is_empty()


func test_prices_come_from_backend() -> void:
	assert_str(store.price_of(Store.COINS_SMALL)).is_empty()
	store.start()
	assert_str(store.price_of(Store.COINS_SMALL)).is_equal("TEST")
	assert_bool(store.ready).is_true()


func test_ledger_roundtrip_and_garbage() -> void:
	var l: PurchaseLedger = PurchaseLedger.new()
	l.add("a")
	l.add("a")
	l.starter_pack = true
	assert_int(l.save(LEDGER)).is_equal(OK)
	var back: PurchaseLedger = PurchaseLedger.load_from(LEDGER)
	assert_array(back.processed).is_equal(["a"])
	assert_bool(back.starter_pack).is_true()
	var f: FileAccess = FileAccess.open(LEDGER, FileAccess.WRITE)
	f.store_string("not json")
	f.close()
	assert_array(PurchaseLedger.load_from(LEDGER).processed).is_empty()
