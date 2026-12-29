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
	store = Store.new(fake, SAVE, LEDGER, PurchaseVerifier.new())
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
	while data.player.chests.add("pack_s"):
		pass
	PlayerData.save(data, SAVE)


func test_grant_per_sku() -> void:
	var p: Profile = Profile.new_profile(1, PlayerData.content())
	p.first_buys.assign(Store.ORDER) # هدیه‌ی خرید اول جدا آزموده می‌شود
	assert_dict(Store.grant(Store.COINS_SMALL, p)).is_equal({"coins": 150, "gems": 0, "chest": ""})
	assert_dict(Store.grant(Store.COINS_LARGE, p)).is_equal({"coins": 720, "gems": 0, "chest": ""})
	assert_int(p.collection.coins).is_equal(870)
	assert_dict(Store.grant(Store.GOLD_CHEST, p)).is_equal({"coins": 0, "gems": 0, "chest": "pack_l"})
	assert_str(p.chests.slots[0]["type"]).is_equal("pack_l")
	assert_dict(Store.grant(Store.STARTER_PACK, p)).is_equal({"coins": 300, "gems": 0, "chest": "pack_m"})
	assert_int(p.collection.coins).is_equal(1170)
	assert_str(p.chests.slots[1]["type"]).is_equal("pack_m")
	assert_dict(Store.grant("nope", p)).is_empty()
	var before: int = p.gems
	assert_dict(Store.grant(Store.GEMS_SMALL, p)).is_equal({"coins": 0, "gems": 60, "chest": ""})
	assert_dict(Store.grant(Store.GEMS_LARGE, p)).is_equal({"coins": 0, "gems": 270, "chest": ""})
	assert_int(p.gems).is_equal(before + 330)


func test_first_purchase_of_each_pack_is_doubled_once() -> void:
	store.buy(Store.GEMS_SMALL)
	assert_int(_profile().gems).is_equal(120)
	store.buy(Store.GEMS_SMALL)
	assert_int(_profile().gems).is_equal(180)
	store.buy(Store.GEMS_HUGE) # هر بسته خرید اول خودش را دارد
	assert_int(_profile().gems).is_equal(1580)
	store.buy(Store.STARTER_PACK)
	assert_int(_profile().collection.coins).is_equal(300)
	assert_array(_profile().first_buys).is_equal([Store.GEMS_SMALL, Store.GEMS_HUGE])
	# ذخیره‌ی قدیمی بی‌این فهرست هم خوانده می‌شود
	var old: Dictionary = _profile().to_dict()
	old.erase("first_buys")
	assert_array(Profile.from_dict(old, PlayerData.content()).first_buys).is_empty()


func test_bigger_packs_give_more_for_the_money() -> void:
	store.prices = {Store.GEMS_SMALL: "49900", Store.GEMS_MEDIUM: "99900", Store.GEMS_LARGE: "199000", Store.GEMS_HUGE: "489000",
		Store.COINS_SMALL: "49900", Store.COINS_MEDIUM: "99900", Store.COINS_LARGE: "199000", Store.COINS_HUGE: "489000"}
	for line: Array in [[Store.GEMS_MEDIUM, Store.GEMS_LARGE, Store.GEMS_HUGE], [Store.COINS_MEDIUM, Store.COINS_LARGE, Store.COINS_HUGE]]:
		var last: int = 0
		for sku: String in line:
			assert_int(store.saving_percent(sku)).is_greater(last)
			last = store.saving_percent(sku)


func test_grant_refuses_chest_when_full_without_changes() -> void:
	var p: Profile = Profile.new_profile(1, PlayerData.content())
	while p.chests.add("pack_s"):
		pass
	assert_dict(Store.grant(Store.GOLD_CHEST, p)).is_empty()
	assert_dict(Store.grant(Store.STARTER_PACK, p)).is_empty()
	assert_int(p.collection.coins).is_equal(0)
	assert_dict(Store.grant(Store.COINS_SMALL, p)).is_equal({"coins": 300, "gems": 0, "chest": ""})


func test_buy_grants_and_consumes() -> void:
	store.buy(Store.COINS_LARGE)
	assert_array(statuses).is_equal(["purchasing", "success"])
	assert_int(_profile().collection.coins).is_equal(1440)
	assert_int(fake.consumed.size()).is_equal(1)
	assert_array(fake.owned).is_empty()


func test_same_token_twice_grants_once() -> void:
	fake.fixed_token = "tok-1"
	store.buy(Store.COINS_SMALL)
	store.buy(Store.COINS_SMALL)
	assert_int(_profile().collection.coins).is_equal(300)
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
	assert_str(_profile().chests.slots[0]["type"]).is_equal("pack_l")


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
	assert_str(_profile().chests.slots[0]["type"]).is_equal("pack_m")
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
	assert_str(_profile().chests.slots[0]["type"]).is_equal("pack_m")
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
	assert_str(await store.process(Store.COINS_SMALL, "tok-crash")).is_equal("success")
	assert_int(_profile().collection.coins).is_equal(300)
	assert_bool(PurchaseLedger.load_from(LEDGER).has("tok-crash")).is_true()
	# و خرابی پیش از ذخیره‌ی پروفایل: هیچ رکوردی نیست، جایزه بعداً کامل می‌رسد
	assert_str(await store.process(Store.COINS_SMALL, "tok-fresh")).is_equal("success")
	assert_int(_profile().collection.coins).is_equal(450)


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
	assert_int(_profile().collection.coins).is_equal(300)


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
	assert_int(_profile().collection.coins).is_equal(300)
	assert_array(fake.owned).is_empty() # فقط مصرف شد
	assert_str(statuses[-1]).is_equal("nothing_to_restore")


func test_restore_grants_unprocessed_paid_consumable_once() -> void:
	fake.owned = [{"sku": Store.COINS_SMALL, "token": "pending-1"}]
	store.restore()
	store.restore()
	assert_int(_profile().collection.coins).is_equal(300)


## verifier آزمایشی: حکم هر توکن از verdicts (پیش‌فرض default)، ثبت فراخوانی‌ها و در صورت gated بودن انتظار برای release.
class ScriptedVerifier extends PurchaseVerifier:
	signal release
	var verdicts: Dictionary = {}
	var default: String = PurchaseVerifier.UNKNOWN
	var gated: bool = false
	var calls: Array[String] = []

	func verify(sku: String, token: String) -> String:
		calls.append("%s:%s" % [sku, token])
		if gated:
			await release
		return str(verdicts.get(token, default))


func _store_with(verdict: String) -> ScriptedVerifier:
	var v: ScriptedVerifier = ScriptedVerifier.new()
	v.default = verdict
	store = Store.new(fake, SAVE, LEDGER, v)
	statuses = []
	store.status_changed.connect(func(code: String) -> void: statuses.append(code))
	return v


func test_valid_verdict_grants_and_consumes() -> void:
	var v: ScriptedVerifier = _store_with(PurchaseVerifier.VALID)
	store.buy(Store.COINS_LARGE)
	assert_array(statuses).is_equal(["purchasing", "success"])
	assert_array(v.calls).is_equal(["coins_large:fake-1"])
	assert_int(_profile().collection.coins).is_equal(1440)
	assert_int(fake.consumed.size()).is_equal(1)


func test_unknown_verdict_still_grants() -> void:
	_store_with(PurchaseVerifier.UNKNOWN)
	store.buy(Store.COINS_SMALL)
	assert_array(statuses).is_equal(["purchasing", "success"])
	assert_int(_profile().collection.coins).is_equal(300)
	assert_int(fake.consumed.size()).is_equal(1)


func test_invalid_verdict_rejects_without_grant_ledger_or_consume() -> void:
	_store_with(PurchaseVerifier.INVALID)
	store.buy(Store.COINS_SMALL)
	assert_array(statuses).is_equal(["purchasing", "rejected"])
	assert_int(_profile().collection.coins).is_equal(0)
	assert_bool(PurchaseLedger.load_from(LEDGER).has("fake-1")).is_false()
	assert_bool(_profile().chests.is_full()).is_false()
	assert_array(PlayerData.load(SAVE).granted_tokens).is_empty()
	assert_array(fake.consumed).is_empty()
	assert_int(fake.owned.size()).is_equal(1) # حالت مایکت دست‌نخورده
	assert_bool(PurchaseLedger.load_from(LEDGER).is_pending(Store.COINS_SMALL)).is_false()
	assert_bool(store.is_busy()).is_false()


func test_invalid_starter_pack_is_not_marked_owned() -> void:
	_store_with(PurchaseVerifier.INVALID)
	store.buy(Store.STARTER_PACK)
	assert_str(statuses[-1]).is_equal("rejected")
	assert_bool(PurchaseLedger.load_from(LEDGER).starter_pack).is_false()
	assert_str(store.block_reason(Store.STARTER_PACK)).is_equal("")


func test_already_granted_token_skips_the_server() -> void:
	var v: ScriptedVerifier = _store_with(PurchaseVerifier.VALID)
	fake.fixed_token = "tok-1"
	store.buy(Store.COINS_SMALL)
	store.buy(Store.COINS_SMALL)
	assert_array(v.calls).is_equal(["coins_small:tok-1"])
	assert_int(_profile().collection.coins).is_equal(300)
	# توکنِ فقط در پروفایل ثبت‌شده (خرابی پیش از دفتر) هم به سرور نمی‌رود
	var data: SaveData = PlayerData.load(SAVE)
	Store.grant(Store.COINS_SMALL, data.player)
	data.add_granted("tok-crash")
	PlayerData.save(data, SAVE)
	v.default = PurchaseVerifier.INVALID
	assert_str(await store.process(Store.COINS_SMALL, "tok-crash")).is_equal("success")
	assert_array(v.calls).is_equal(["coins_small:tok-1"])


func test_busy_while_verifying_blocks_buy_and_restore() -> void:
	var v: ScriptedVerifier = _store_with(PurchaseVerifier.VALID)
	v.gated = true
	store.buy(Store.COINS_SMALL)
	assert_bool(store.is_busy()).is_true()
	assert_array(statuses).is_equal(["purchasing"])
	store.buy(Store.COINS_LARGE)
	store.restore()
	assert_int(fake.purchase_calls).is_equal(1)
	assert_int(_profile().collection.coins).is_equal(0)
	v.release.emit()
	assert_array(statuses).is_equal(["purchasing", "success"])
	assert_bool(store.is_busy()).is_false()
	assert_int(_profile().collection.coins).is_equal(300)


func test_recover_verifies_owned_items_one_by_one() -> void:
	var v: ScriptedVerifier = _store_with(PurchaseVerifier.VALID)
	v.gated = true
	v.verdicts = {"b": PurchaseVerifier.INVALID}
	fake.owned = [
		{"sku": Store.COINS_SMALL, "token": "a"},
		{"sku": Store.COINS_SMALL, "token": "b"},
		{"sku": Store.COINS_LARGE, "token": "c"},
	]
	store.start()
	assert_bool(store.is_busy()).is_true()
	assert_array(v.calls).is_equal(["coins_small:a"])
	store.buy(Store.COINS_SMALL)
	assert_array(statuses).is_equal(["purchasing"]) # «منتظر بمان»، خرید شروع نمی‌شود
	assert_int(fake.purchase_calls).is_equal(0)
	v.release.emit()
	assert_array(v.calls).is_equal(["coins_small:a", "coins_small:b"])
	v.release.emit()
	assert_array(v.calls).is_equal(["coins_small:a", "coins_small:b", "coins_large:c"])
	assert_bool(store.is_busy()).is_true()
	v.release.emit()
	assert_bool(store.is_busy()).is_false()
	assert_int(_profile().collection.coins).is_equal(1740)
	assert_str(statuses[-1]).is_equal("restored")
	assert_int(fake.consumed.size()).is_equal(2)
	assert_int(fake.owned.size()).is_equal(1) # توکن رد‌شده در مایکت می‌ماند
	assert_bool(PurchaseLedger.load_from(LEDGER).has("b")).is_false()


func test_restore_with_only_invalid_items_reports_rejected() -> void:
	var v: ScriptedVerifier = _store_with(PurchaseVerifier.INVALID)
	fake.owned = [{"sku": Store.COINS_SMALL, "token": "x"}]
	store.restore()
	assert_array(statuses).is_equal(["rejected"])
	assert_array(v.calls).is_equal(["coins_small:x"])
	assert_int(_profile().collection.coins).is_equal(0)
	assert_array(fake.consumed).is_empty()


func test_restore_pressed_while_verifying_recovery_still_reports() -> void:
	var v: ScriptedVerifier = _store_with(PurchaseVerifier.VALID)
	v.gated = true
	fake.owned = [{"sku": Store.COINS_SMALL, "token": "z"}]
	store.start()
	store.restore()
	assert_array(statuses).is_empty()
	v.release.emit()
	assert_array(statuses).is_equal(["restored"])
	assert_bool(store.is_busy()).is_false()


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
