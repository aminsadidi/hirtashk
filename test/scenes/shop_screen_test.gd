extends GdUnitTestSuite
## صفحه‌ی فروشگاه با درگاه آزمایشی: کارت‌ها، خرید موفق، لغو و بازیابی.

const SCREEN: String = "res://scenes/shop/shop_screen.tscn"
const SAVE: String = "user://shop_screen_test_save.json"
const LEDGER: String = "user://shop_screen_test_purchases.json"

## ظهر ۱۰ دی ۱۴۰۵ (بی مناسبت) و ظهر ۲۵ اردیبهشت ۱۴۰۶ (هفته‌ی شاهنامه).
const PLAIN_DAY: int = 1798704000
const SHAHNAMEH: int = 1810368000

var fake: FakeBackend


func before_test() -> void:
	_clean()


func after_test() -> void:
	_clean()


func _clean() -> void:
	for base: String in [SAVE, LEDGER]:
		for suffix: String in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(base + suffix):
				DirAccess.remove_absolute(base + suffix)


func _runner(available: bool = true, at: int = PLAIN_DAY) -> GdUnitSceneRunner:
	fake = FakeBackend.new()
	var backend: StoreBackend = fake if available else StoreBackend.new()
	var screen: Control = auto_free(load(SCREEN).instantiate())
	var store: Store = Store.new(backend, SAVE, LEDGER)
	store.now = at
	screen.set("store", store)
	screen.set("save_path", SAVE)
	return scene_runner(screen)


func _status(runner: GdUnitSceneRunner) -> String:
	return (runner.find_child("StatusLabel") as Label).text


func _button(runner: GdUnitSceneRunner, sku: String) -> Button:
	return (runner.scene().get("rows") as Dictionary)[sku]["button"]


func test_renders_all_products() -> void:
	var runner: GdUnitSceneRunner = _runner()
	var rows: Dictionary = runner.scene().get("rows")
	assert_int(rows.size()).is_equal(Store.ORDER.size() - 3) # دو بسته‌ی مناسبت فقط در روزهای خودشان؛ بازوبند در صفحه‌ی راه هفت‌خوان
	for sku: String in rows:
		assert_object(_button(runner, sku)).is_not_null()
	assert_str(_button(runner, Store.STARTER_PACK).text).is_equal("TEST")
	assert_str(_button(runner, Store.COINS_SMALL).text).is_equal("TEST")
	assert_bool(_button(runner, Store.COINS_SMALL).disabled).is_false()
	assert_str(tr((runner.find_child("RestoreButton") as Button).text)).is_equal("بازیابی خریدها")


func test_bigger_coin_offer_shows_a_taller_stack() -> void:
	var script: GDScript = load("res://scenes/shop/shop_screen.gd")
	assert_int(script.coin_count(100)).is_equal(1)
	assert_int(script.coin_count(300)).is_equal(2)
	assert_int(script.coin_count(600)).is_equal(3)
	assert_int(script.coin_count(2000)).is_equal(4)
	var runner: GdUnitSceneRunner = _runner()
	var line: Control = _button(runner, Store.COINS_LARGE).get_parent()
	var stack: Control = line.find_child("CoinStack", false, false)
	assert_int(stack.get_child_count()).is_equal(3)
	for coin: Control in stack.get_children():
		assert_bool(Rect2(Vector2.ZERO, stack.size).encloses(Rect2(coin.position, coin.size))).is_true()


func test_big_packs_show_the_real_saving_from_the_store_prices() -> void:
	var runner: GdUnitSceneRunner = _runner()
	var store: Store = runner.scene().get("store")
	assert_int(store.saving_percent(Store.GEMS_LARGE)).is_equal(0) # قیمت آزمایشی عدد ندارد
	store.prices = {Store.GEMS_SMALL: "۵۰٬۰۰۰ تومان", Store.GEMS_LARGE: "180,000 تومان"}
	assert_int(store.saving_percent(Store.GEMS_LARGE)).is_equal(20)
	store.prices[Store.GEMS_LARGE] = "۹۰۰٬۰۰۰ تومان" # گران‌تر از بسته‌ی کوچک: هیچ ادعایی نمی‌شود
	assert_int(store.saving_percent(Store.GEMS_LARGE)).is_equal(0)


func test_first_purchase_gift_is_shown_until_it_is_used() -> void:
	var runner: GdUnitSceneRunner = _runner()
	var note: Label = (runner.scene().get("rows") as Dictionary)[Store.GEMS_SMALL]["note"]
	assert_bool(note.visible).is_true()
	assert_str(note.text).is_equal("خرید اول دو برابر: ۱۲۰")
	_button(runner, Store.GEMS_SMALL).pressed.emit()
	assert_int(PlayerData.load(SAVE).player.gems).is_equal(120)
	assert_bool(note.visible).is_false()


func test_month_card_button_buys_then_gives_the_daily_gems() -> void:
	var runner: GdUnitSceneRunner = _runner()
	_button(runner, Store.MONTH_CARD).pressed.emit()
	await await_idle_frame()
	assert_int(PlayerData.load(SAVE).player.gems).is_equal(50)
	_button(runner, Store.MONTH_CARD).pressed.emit()
	assert_int(PlayerData.load(SAVE).player.gems).is_equal(60)
	assert_int(fake.purchase_calls).is_equal(1)


func test_chest_icon_keeps_its_size() -> void:
	var runner: GdUnitSceneRunner = _runner()
	await await_idle_frame()
	var holder: Control = _button(runner, Store.GOLD_CHEST).get_parent().find_child("ChestIcon", false, false)
	assert_vector(holder.size).is_equal(Vector2(110, 92))


func test_unavailable_shows_dash_and_message() -> void:
	var runner: GdUnitSceneRunner = _runner(false)
	assert_str(_button(runner, Store.COINS_SMALL).text).is_equal("—")
	assert_bool(_button(runner, Store.COINS_SMALL).disabled).is_true()
	assert_bool((runner.find_child("RestoreButton") as Button).disabled).is_true()
	assert_str(_status(runner)).is_equal("فروشگاه در دسترس نیست — مایکت نصب نیست")


func test_successful_purchase_updates_coins() -> void:
	var runner: GdUnitSceneRunner = _runner()
	_button(runner, Store.COINS_LARGE).pressed.emit()
	assert_str(_status(runner)).is_equal("خرید موفق")
	assert_str((runner.find_child("CoinsLabel") as Label).text).is_equal("سکه‌ها: ۱۴۴۰")
	assert_int(PlayerData.load(SAVE).player.collection.coins).is_equal(1440)


func test_cancelled_purchase() -> void:
	var runner: GdUnitSceneRunner = _runner()
	fake.mode = "cancel"
	_button(runner, Store.COINS_SMALL).pressed.emit()
	assert_str(_status(runner)).is_equal("لغو شد")
	assert_int(PlayerData.load(SAVE).player.collection.coins).is_equal(0)


func test_starter_pack_button_turns_into_owned() -> void:
	var runner: GdUnitSceneRunner = _runner()
	_button(runner, Store.STARTER_PACK).pressed.emit()
	assert_str(_button(runner, Store.STARTER_PACK).text).is_equal("خریداری شد")
	assert_bool(_button(runner, Store.STARTER_PACK).disabled).is_true()


func test_restore_button() -> void:
	var runner: GdUnitSceneRunner = _runner()
	var restore: Button = runner.find_child("RestoreButton")
	restore.pressed.emit()
	assert_str(_status(runner)).is_equal("خریدی برای بازیابی پیدا نشد")
	fake.owned = [{"sku": Store.STARTER_PACK, "token": "t"}]
	restore.pressed.emit()
	assert_str(_status(runner)).is_equal("خریدها بازیابی شد")
	assert_str(_button(runner, Store.STARTER_PACK).text).is_equal("خریداری شد")


func test_starter_pack_lists_each_item_on_its_own_line() -> void:
	var runner: GdUnitSceneRunner = _runner()
	await await_idle_frame()
	var row: Control = _button(runner, Store.STARTER_PACK).get_parent()
	var contents: Label = row.get_child(0).get_child(1)
	assert_str(contents.text).contains("\n+ ")
	assert_int(contents.get_line_count()).is_equal(2)


func test_short_product_list_sits_centred_on_tall_screens() -> void:
	var runner: GdUnitSceneRunner = _runner()
	var products: VBoxContainer = runner.find_child("Products")
	assert_int(products.alignment).is_equal(BoxContainer.ALIGNMENT_CENTER)
	assert_bool(products.size_flags_vertical & Control.SIZE_EXPAND != 0).is_true()


## در فارسی صندوق آینه می‌شد و روی نام محصول می‌افتاد؛ نمادها باید داخل قاب خودشان بمانند.
func test_product_icons_stay_inside_their_frame() -> void:
	var runner: GdUnitSceneRunner = _runner()
	await await_millis(100)
	var seen: int = 0
	for frame: Node in runner.scene().find_children("*", "Control", true, false):
		if not (frame.name.begins_with("ChestIcon") or frame.name.begins_with("CoinStack")):
			continue
		var box: Rect2 = (frame as Control).get_global_rect()
		for icon: Node in frame.get_children():
			var r: Rect2 = (icon as Control).get_global_rect()
			assert_float(r.position.x).is_greater_equal(box.position.x - 12.0)
			assert_float(r.end.x).is_less_equal(box.end.x + 12.0)
			seen += 1
	assert_int(seen).is_greater(2)


func test_sky_is_bought_with_gems_even_without_a_store() -> void:
	var data: SaveData = PlayerData.load(SAVE)
	data.player.gems = 60
	PlayerData.save(data, SAVE)
	var runner: GdUnitSceneRunner = _runner(false)
	var skies: Dictionary = runner.scene().get("sky_buttons")
	assert_int(skies.size()).is_equal(Skies.ALL.size())
	(skies["yalda"] as Button).pressed.emit()
	data = PlayerData.load(SAVE)
	assert_int(data.player.gems).is_equal(0)
	assert_str(data.player.sky).is_equal("yalda")
	assert_bool((skies["yalda"] as Button).disabled).is_true()
	SkyLook.set_current("")


func test_occasion_offers_appear_with_a_free_gift_and_one_purchase_each() -> void:
	assert_dict(Occasion.today(PLAIN_DAY)).is_empty()
	assert_object(_runner().find_child("OccasionTitle")).is_null()
	var runner: GdUnitSceneRunner = _runner(true, SHAHNAMEH)
	assert_str((runner.find_child("OccasionTitle") as Label).text).is_equal("هفته‌ی شاهنامه")
	var gift: Button = runner.scene().get("gift_button")
	gift.pressed.emit()
	assert_int(PlayerData.load(SAVE).player.gems).is_equal(10)
	assert_bool(gift.disabled).is_true()
	_button(runner, Occasion.PACK).pressed.emit()
	assert_str(_status(runner)).is_equal("خرید موفق")
	assert_int(PlayerData.load(SAVE).player.gems).is_equal(210)
	assert_int(PlayerData.load(SAVE).player.collection.cards["rostam"]["copies"]).is_equal(2)
	assert_str(_button(runner, Occasion.PACK).text).is_equal("خریداری شد")
	assert_bool(_button(runner, Occasion.PACK_BIG).disabled).is_false()
	# زمان تمام شد و صفحه هنوز باز است: خرید شروع نمی‌شود
	for days: int in [6, 10]: # روز بی مناسبت، و روزی که مناسبت بعدی شروع شده
		(runner.scene().get("store") as Store).now = SHAHNAMEH + 86400 * days
		_button(runner, Occasion.PACK_BIG).pressed.emit()
		assert_str(_status(runner)).is_equal("زمان این بسته تمام شده است")
	assert_int(fake.purchase_calls).is_equal(1)


func test_every_occasion_builds_its_offer() -> void:
	for o: Dictionary in Occasion.ALL:
		var runner: GdUnitSceneRunner = _runner(true, OccasionTest.at(1406, o["month"], o["day"]))
		assert_str((runner.scene().get("occasion") as Dictionary).get("id", "")).is_equal(o["id"])
		for sku: String in [Occasion.PACK, Occasion.PACK_BIG]:
			assert_str(runner.scene().call("_occasion_text", sku)).not_contains("OCCASION")
			assert_str(runner.scene().call("_title_of", sku)).not_contains("OCCASION").not_contains("%s")
		for label: String in ["OccasionTitle", "OccasionWhy"]:
			assert_str((runner.find_child(label) as Label).text).not_contains("OCCASION")
