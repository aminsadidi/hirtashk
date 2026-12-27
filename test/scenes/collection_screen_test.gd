extends GdUnitTestSuite
## صفحه‌ی مجموعه: ۳۹ خانه، حالت دارا/ندارا، ارتقا و ویرایش دسته.

const SCREEN: String = "res://scenes/collection/collection_screen.tscn"
const PATH: String = "user://collection_screen_test.json"
const SETTINGS: String = "user://collection_screen_test_settings.cfg"


func after_test() -> void:
	for p: String in [PATH, PATH + ".bak", PATH + ".tmp", SETTINGS]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _screen(coins: int = 120) -> GdUnitSceneRunner:
	var screen: Control = auto_free(load(SCREEN).instantiate())
	var save: SaveData = SaveData.new()
	save.player = Profile.new_profile(1, PlayerData.content())
	save.player.collection.coins = coins
	screen.set("save", save)
	screen.set("save_path", PATH)
	screen.set("settings_path", SETTINGS)
	return scene_runner(screen)


func test_grid_has_39_cells_with_owned_and_unowned_looks() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var cells: Dictionary = runner.scene().get("cells")
	assert_int(cells.size()).is_equal(39)
	assert_str((runner.find_child("Coins") as Label).text).is_equal("سکه: ۱۲۰")
	var owned: CardCell = cells["kaveh"]
	assert_str(owned.level_label.text).is_equal("سطح ۱")
	assert_str(owned.copies_label.text).is_equal("۰/۱")
	assert_bool(owned.disabled).is_false()
	assert_str((runner.find_child("OwnedCount", true, false) as Label).text).is_equal("۱۲ از ۳۹ کارت")
	assert_bool((runner.scene().get("cells")["simorgh"] as CardCell).lock.visible).is_true()
	assert_bool((runner.scene().get("cells")["simorgh"] as CardCell).face.show_front).is_true() # چهره‌ی کارت دیده می‌شود


func test_level_up_button_state_and_action() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var cells: Dictionary = runner.scene().get("cells")
	var up: Button = runner.find_child("LevelUpButton")
	(cells["kaveh"] as Button).pressed.emit()
	assert_bool(up.disabled).is_true()
	assert_str((runner.find_child("Reason") as Label).text).is_equal("کارت کافی نیست")
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	col.add_card("kaveh", 2)
	(cells["kaveh"] as Button).pressed.emit()
	assert_bool(up.disabled).is_false()
	up.pressed.emit()
	assert_int(col.level_of("kaveh")).is_equal(2)
	assert_int(col.coins).is_equal(100)
	assert_str((cells["kaveh"] as CardCell).level_label.text).is_equal("سطح ۲")
	assert_bool(FileAccess.file_exists(PATH)).is_true()


func test_not_enough_coins_reason() -> void:
	var runner: GdUnitSceneRunner = _screen(5)
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	col.add_card("rostam", 5)
	(runner.scene().get("cells")["rostam"] as Button).pressed.emit()
	assert_bool((runner.find_child("LevelUpButton") as Button).disabled).is_true()
	assert_str((runner.find_child("Reason") as Label).text).is_equal("سکه کافی نیست")


func _view(runner: GdUnitSceneRunner) -> DeckView:
	return runner.scene().get("deck_view")


func _edit(runner: GdUnitSceneRunner) -> DeckView:
	runner.scene().call("open_tab", "deck")
	_view(runner).edit_button.pressed.emit()
	return _view(runner)


## کارت id را بزن، «استفاده»، بعد کارت جای index را.
func _swap(runner: GdUnitSceneRunner, index: int, id: String) -> void:
	var view: DeckView = _edit(runner)
	view.choose_spare(id)
	view.use_chosen()
	view.choose_index(index)


## لمس واقعی، نه صدا زدن سیگنال: کارت روی دکمه یک بار لمس را می‌بلعید و هیچ تستی نفهمید.
func _touch(runner: GdUnitSceneRunner, node: Control) -> void:
	await await_idle_frame()
	runner.simulate_mouse_move(node.get_global_rect().get_center())
	await runner.await_input_processed()
	runner.simulate_mouse_button_press(MOUSE_BUTTON_LEFT)
	await runner.await_input_processed()
	runner.simulate_mouse_button_release(MOUSE_BUTTON_LEFT)
	await runner.await_input_processed()


func test_a_finger_can_swap_a_card() -> void:
	var runner: GdUnitSceneRunner = _screen()
	_owned_extra(runner, ["arash", "takhti"])
	runner.scene().call("open_tab", "deck")
	var view: DeckView = _view(runner)
	await _scroll_probe(runner)
	assert_bool(view.spare_scroll.is_visible_in_tree()).is_false() # تا ویرایش زده نشده، فقط دسته
	await _touch(runner, view.edit_button)
	await _scroll_probe(runner)
	var spare: DeckCell = view.spares["arash"]
	assert_bool(spare.use.visible).is_false()
	await _touch(runner, spare)
	assert_bool(spare.use.is_visible_in_tree()).is_true()
	await _touch(runner, spare.use)
	assert_bool(view.using).is_true()
	assert_str(view.hint.text).contains("آرش")
	await _touch(runner, view.cells[3])
	assert_bool(CardZoom.is_open(get_tree())).is_false()
	assert_str((runner.scene().get("deck") as Array)[3]).is_equal("arash")
	assert_bool(PlayerData.load(PATH).deck.has("arash")).is_true()
	assert_bool(view.editing).is_true() # می‌شود کارت بعدی را هم عوض کرد
	assert_bool((view.spares["rostam"] as DeckCell).visible).is_true()


func test_a_deck_card_can_be_dragged_onto_another() -> void:
	var runner: GdUnitSceneRunner = _screen()
	_owned_extra(runner, ["arash"])
	var view: DeckView = _edit(runner)
	await _scroll_probe(runner)
	await _scroll_probe(runner)
	runner.simulate_mouse_move(view.cells[5].get_global_rect().get_center())
	await runner.await_input_processed()
	runner.simulate_mouse_button_press(MOUSE_BUTTON_LEFT)
	await runner.simulate_mouse_move_absolute((view.spares["arash"] as Control).get_global_rect().get_center(), 0.3)
	runner.simulate_mouse_button_release(MOUSE_BUTTON_LEFT)
	await runner.await_input_processed()
	assert_str((runner.scene().get("deck") as Array)[5]).is_equal("arash")


## با کارت زیاد: چند ردیف زیر هم، و انگشت رو به بالا فهرست را می‌لغزاند بی آن‌که کارتی عوض شود.
func test_many_spare_cards_stand_in_rows_and_scroll_down() -> void:
	var runner: GdUnitSceneRunner = _screen()
	_owned_extra(runner, PlayerData.content().cards.keys())
	var before: Array = (runner.scene().get("deck") as Array).duplicate()
	var view: DeckView = _edit(runner)
	await _scroll_probe(runner)
	await _scroll_probe(runner)
	var ids: Array[String] = view.spare_ids()
	var first: Rect2 = (view.spares[ids[0]] as Control).get_global_rect()
	assert_float((view.spares[ids[4]] as Control).global_position.y).is_greater(first.end.y - 1.0)
	assert_float((view.spares[ids[3]] as Control).global_position.y).is_equal(first.position.y)
	assert_float(view.spare_scroll.size.y).is_greater(first.size.y) # بیش از یک ردیف دیده می‌شود
	var from: Vector2 = view.spare_scroll.get_global_rect().get_center()
	await runner.simulate_screen_touch_press(0, from)
	await runner.simulate_screen_touch_drag_absolute(0, from + Vector2(0, -260), 0.3)
	runner.simulate_screen_touch_release(0)
	await runner.await_input_processed()
	assert_int(view.spare_scroll.scroll_vertical).is_greater(100)
	assert_array(runner.scene().get("deck")).is_equal(before)
	assert_str(view.chosen_id).is_empty()


func test_outside_editing_a_touch_explains_the_card() -> void:
	var runner: GdUnitSceneRunner = _screen()
	runner.scene().call("open_tab", "deck")
	await _scroll_probe(runner)
	await _touch(runner, _view(runner).cells[0])
	assert_bool(CardZoom.is_open(get_tree())).is_true()
	assert_bool(runner.scene().call("close_layer")).is_true()
	await await_idle_frame()


func test_the_deck_card_can_be_chosen_first() -> void:
	var runner: GdUnitSceneRunner = _screen()
	_owned_extra(runner, ["arash"])
	var view: DeckView = _edit(runner)
	view.choose_index(2)
	assert_str(view.hint.text).contains("اسفندیار")
	view.choose_spare("arash")
	view.use_chosen()
	assert_str((runner.scene().get("deck") as Array)[2]).is_equal("arash")


func test_a_card_goes_to_the_deck_from_its_own_window() -> void:
	var runner: GdUnitSceneRunner = _screen()
	_owned_extra(runner, ["arash"])
	var detail: CardDetail = runner.scene().get("_detail")
	runner.scene().call("_on_cell", "kaveh")
	assert_bool(detail.deck_button.visible).is_false() # در دسته است
	runner.scene().call("_on_cell", "simorgh")
	assert_bool(detail.deck_button.visible).is_false() # قفل است
	runner.scene().call("_on_cell", "arash")
	assert_bool(detail.deck_button.visible).is_true()
	detail.deck_button.pressed.emit()
	assert_bool(_view(runner).using).is_true()
	_view(runner).choose_index(0)
	assert_str((runner.scene().get("deck") as Array)[0]).is_equal("arash")


func test_back_leaves_the_choice_then_the_editing() -> void:
	var runner: GdUnitSceneRunner = _screen()
	_owned_extra(runner, ["arash"])
	var view: DeckView = _edit(runner)
	view.choose_spare("arash")
	runner.scene().call("go_back")
	assert_bool(view.has_choice()).is_false()
	assert_bool(view.editing).is_true()
	runner.scene().call("go_back")
	assert_bool(view.editing).is_false()
	assert_array(runner.scene().get("deck")).is_equal(Profile.STARTER)


func test_without_a_spare_card_the_screen_says_so() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var view: DeckView = _edit(runner)
	assert_str(view.spare_note.text).is_equal(tr("COLLECTION_NO_SPARE"))
	assert_bool(view.spare_scroll.visible).is_false()


func test_deck_names_are_large_and_under_the_cards() -> void:
	var runner: GdUnitSceneRunner = _screen()
	runner.scene().call("open_tab", "deck")
	var view: DeckView = runner.scene().get("deck_view")
	assert_str(view.cells[3].title.text).is_equal("رستم")
	assert_int(view.cells[3].title.get_theme_font_size("font_size")).is_greater_equal(24)


func test_upgrade_road_gives_a_card_and_tells_the_home() -> void:
	var runner: GdUnitSceneRunner = _screen(5000)
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	var road: RoadBar = runner.scene().get("road")
	assert_bool(road.take.visible).is_false()
	col.cards["kaveh"]["level"] = 3
	runner.scene().call("_refresh")
	assert_bool(road.take.visible).is_true()
	var got: Array = []
	runner.scene().connect("road_taken", func(type: String, rewards: Dictionary) -> void: got.append([type, rewards]))
	road.take.pressed.emit()
	assert_str(got[0][0]).is_equal("pack_s")
	assert_int(col.cards.size()).is_equal(13)
	assert_int(PlayerData.load(PATH).player.collection.cards.size()).is_equal(13)


func _commander_screen(khan: int) -> GdUnitSceneRunner:
	var runner: GdUnitSceneRunner = _screen()
	(runner.scene().get("save") as SaveData).story_khan = khan
	(runner.find_child("CommanderTab", true, false) as Button).pressed.emit()
	return runner


func _room(runner: GdUnitSceneRunner) -> CommanderRoom:
	return runner.scene().get("room")


func test_commander_tab_lists_five_with_lock_state() -> void:
	var runner: GdUnitSceneRunner = _commander_screen(2)
	var room: CommanderRoom = _room(runner)
	assert_int(room.faces.size()).is_equal(5)
	assert_int((room.faces["zal"] as Node).find_children("*", "PadlockIcon", true, false).size()).is_equal(1)
	assert_int((room.faces["gordafarid"] as Node).find_children("*", "PadlockIcon", true, false).size()).is_equal(0)
	assert_str(room.seen).is_equal("hirtashk")
	assert_str(room._state.text).is_equal(tr("COMMANDER_MINE"))
	(room.faces["pourya_vali"] as Button).pressed.emit()
	assert_str(room._name.text).is_equal("پوریای ولی")
	assert_str(room._state.text).contains("پس از خوان ۴")
	assert_bool(room.choose.visible).is_false()
	assert_bool((runner.find_child("CommanderScroll") as Control).visible).is_true()
	assert_bool((runner.find_child("Scroll") as Control).visible).is_false()


func test_commander_selection_persists() -> void:
	var runner: GdUnitSceneRunner = _commander_screen(2)
	(_room(runner).faces["gordafarid"] as Button).pressed.emit()
	assert_str(SaveStore.load_from(PATH).commander).is_not_equal("gordafarid") # دیدن هنوز انتخاب نیست
	_room(runner).choose.pressed.emit()
	assert_str(SaveStore.load_from(PATH).commander).is_equal("gordafarid")
	assert_str(_room(runner).seen).is_equal("gordafarid")
	assert_bool(_room(runner)._letters_box.visible).is_false() # نامه فقط برای هیرتاشک
	runner.scene().call("_pick_commander", "zal") # قفل است
	assert_str(SaveStore.load_from(PATH).commander).is_equal("gordafarid")


func test_letters_shown_for_hirtashk_and_equip_persists() -> void:
	var runner: GdUnitSceneRunner = _commander_screen(3)
	assert_int(_room(runner).letters.size()).is_equal(3)
	(_room(runner).letters["rostam_letter"] as Button).pressed.emit() # بسته: فقط توضیح می‌دهد
	assert_str(_room(runner)._letter_note.text).contains("پس از خوان ۷")
	assert_str(SaveStore.load_from(PATH).letter).is_not_equal("rostam_letter")
	(_room(runner).letters["kaveh_letter"] as Button).pressed.emit()
	assert_str(SaveStore.load_from(PATH).letter).is_equal("kaveh_letter")
	assert_str(((_room(runner).letters["kaveh_letter"] as Node).find_child("Tag", true, false) as Label).text).is_equal(tr("COLLECTION_EQUIPPED"))
	assert_str(_room(runner)._power.text).is_equal(tr("LETTER_SHORT_KAVEH_LETTER"))


func test_age_label_in_header() -> void:
	var runner: GdUnitSceneRunner = _screen()
	assert_str((runner.find_child("Age") as Label).text).is_equal("سن هیرتاشک: نوزاد")


func test_cell_bar_shows_copies_and_card_follows_level() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var cells: Dictionary = runner.scene().get("cells")
	assert_bool((cells["simorgh"] as CardCell).bar.visible).is_false()
	var bar: ProgressBar = (cells["kaveh"] as CardCell).bar
	assert_bool(bar.visible).is_true()
	assert_float(bar.value).is_equal(0.0)
	assert_float(bar.max_value).is_equal(1.0)
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	col.add_card("kaveh", 2)
	runner.scene().call("_refresh")
	assert_float(bar.value).is_equal(1.0)
	col.level_up("kaveh")
	runner.scene().call("_refresh")
	assert_int(int((cells["kaveh"] as CardCell).face.card_info["level"])).is_equal(2)


func test_ready_cell_says_upgrade_in_gold_without_tinting_card() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var cells: Dictionary = runner.scene().get("cells")
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	col.add_card("kaveh", 2)
	runner.scene().call("_refresh")
	var cell: CardCell = cells["kaveh"]
	assert_str(cell.level_label.text).is_equal("ارتقا بده")
	assert_object(cell.modulate).is_equal(Color.WHITE)


func _tier_scenes(screen: Node) -> int:
	return screen.get_children().filter(func(c: Node) -> bool: return c is TierUpScene).size()


func test_level_up_into_new_tier_announces_new_art() -> void:
	var runner: GdUnitSceneRunner = _screen(5000)
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	col.cards["kaveh"]["level"] = 2
	col.cards["kaveh"]["copies"] = 50
	runner.scene().call("_on_cell", "kaveh")
	runner.scene().call("_do_level_up") # ۲ به ۳: هنوز همان رده
	assert_int(_tier_scenes(runner.scene())).is_equal(0)
	runner.scene().call("_do_level_up") # ۳ به ۴: رده‌ی ۲
	assert_int(col.level_of("kaveh")).is_equal(4)
	assert_int(_tier_scenes(runner.scene())).is_equal(1)


func test_saved_deck_with_unknown_card_does_not_crash() -> void:
	var screen: Control = auto_free(load(SCREEN).instantiate())
	var save: SaveData = SaveData.new()
	save.player = Profile.new_profile(1, PlayerData.content())
	save.deck = Profile.STARTER.duplicate()
	save.deck[3] = "removed_card_id"
	screen.set("save", save)
	screen.set("save_path", PATH)
	var runner: GdUnitSceneRunner = scene_runner(screen)
	assert_int((runner.scene().get("deck") as Array).size()).is_equal(11)
	runner.scene().call("open_tab", "deck")
	assert_str((runner.scene().get("deck_view") as DeckView).cells[11].text).is_equal("+")


func test_detail_shows_tier_path_with_unreached_tiers_dimmed() -> void:
	var runner: GdUnitSceneRunner = _screen(5000)
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	col.cards["kaveh"]["level"] = 5
	runner.scene().call("_on_cell", "kaveh")
	var cards: Array = (runner.scene().get("_detail") as CardDetail).tier_cards
	assert_int(cards.size()).is_equal(4)
	var levels: Array = cards.map(func(c: BoardCard) -> int: return int(c.card_info["level"]))
	assert_array(levels).is_equal([1, 4, 7, 10])
	var dimmed: Array = cards.map(func(c: BoardCard) -> bool: return (c.get_parent() as Control).modulate != Color.WHITE)
	assert_array(dimmed).is_equal([false, false, true, true])


func test_empty_copies_bar_has_a_visible_edge() -> void:
	var runner: GdUnitSceneRunner = _screen()
	runner.scene().call("_on_cell", "kaveh")
	var bar: ProgressBar = (runner.scene().get("_detail") as CardDetail).copies_bar
	var back: StyleBoxFlat = bar.get_theme_stylebox("background")
	assert_int(back.border_width_top).is_greater(0)
	assert_float(back.border_color.a).is_greater(0.3)


func test_detail_panel_fits_the_portrait_screen_for_the_longest_text() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var longest: String = ""
	var db: ContentDb = PlayerData.content()
	for id: String in db.cards:
		if longest == "" or (db.cards[id] as CardDef).text_fa.length() > (db.cards[longest] as CardDef).text_fa.length():
			longest = id
	runner.scene().call("_on_cell", longest)
	await await_idle_frame()
	var panel: Control = runner.scene().get_node("Overlay/Panel")
	assert_float(panel.get_combined_minimum_size().y).is_less_equal(1280.0 - 40.0)


func _scroll_probe(runner: GdUnitSceneRunner) -> ScrollContainer:
	await await_idle_frame()
	await await_idle_frame()
	return runner.find_child("Scroll") as ScrollContainer


func test_card_grid_scrolls_with_touch_drag_over_cells() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var scroll: ScrollContainer = await _scroll_probe(runner)
	var max_scroll: float = (scroll.get_v_scroll_bar().max_value - scroll.get_v_scroll_bar().page)
	assert_float(max_scroll).is_greater(200.0) # محتوا بلندتر از پنجره است
	var from: Vector2 = scroll.get_global_rect().get_center()
	runner.simulate_screen_touch_press(0, from)
	await runner.simulate_screen_touch_drag_absolute(0, from + Vector2(0, -400), 0.3)
	runner.simulate_screen_touch_release(0)
	await await_idle_frame()
	assert_int(scroll.scroll_vertical).is_greater(100)


func test_card_grid_scrolls_with_mouse_wheel() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var scroll: ScrollContainer = await _scroll_probe(runner)
	runner.simulate_mouse_move(scroll.get_global_rect().get_center())
	for i: int in 5:
		runner.simulate_mouse_button_pressed(MOUSE_BUTTON_WHEEL_DOWN)
		await runner.await_input_processed()
	await await_idle_frame()
	assert_int(scroll.scroll_vertical).is_greater(0)


func test_tap_on_a_cell_opens_detail_while_scroll_still_works() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var scroll: ScrollContainer = await _scroll_probe(runner)
	var cell: Button = runner.scene().get("cells")["kaveh"]
	var at: Vector2 = cell.get_global_rect().get_center()
	runner.simulate_mouse_move(at)
	runner.simulate_mouse_button_press(MOUSE_BUTTON_LEFT)
	await runner.await_input_processed()
	runner.simulate_mouse_button_release(MOUSE_BUTTON_LEFT)
	await runner.await_input_processed()
	assert_bool((runner.find_child("Overlay") as Control).visible).is_true()
	assert_int(scroll.scroll_vertical).is_equal(0)


func _owned_extra(runner: GdUnitSceneRunner, ids: Array, level: int = 1) -> Collection:
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	for id: String in ids:
		col.add_card(id)
		col.cards[id]["level"] = level
	return col


func _order(runner: GdUnitSceneRunner) -> Array:
	var grid: Control = runner.find_child("Grid")
	return grid.get_children().map(func(b: Node) -> String: return runner.scene().get("cells").find_key(b))


func test_locked_cards_are_shown_dimmed_with_how_to_get_and_stay_last() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var col: Collection = (runner.scene().get("save") as SaveData).player.collection
	var order: Array = _order(runner)
	assert_int(order.size()).is_equal(39)
	var first_locked: int = order.find_custom(func(id: String) -> bool: return not col.owns(id))
	assert_int(first_locked).is_equal(12) # ۱۲ کارت شروع بالا، بقیه قفل
	for i: int in order.size():
		assert_bool(col.owns(order[i])).is_equal(i < first_locked)
	var cell: Button = runner.scene().get("cells")["simorgh"]
	assert_bool(cell.visible).is_true()
	assert_float(cell.modulate.r).is_less(0.7) # کدر
	cell.pressed.emit() # جزئیات قفل‌شده
	assert_bool((runner.find_child("Overlay") as Control).visible).is_true()
	assert_str((runner.find_child("CardProgress") as Label).text).contains("بسته‌های کارت").contains("بی‌همتا")
	assert_bool((runner.find_child("LevelUpButton") as Button).visible).is_false()


func test_order_is_ready_first_then_level_and_one_button_changes_it_to_cost() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var db: ContentDb = PlayerData.content()
	var col: Collection = _owned_extra(runner, ["kaveh"], 5)
	runner.scene().call("_refresh")
	assert_str(_order(runner)[0]).is_equal("kaveh") # بالاترین سطح اول
	col.add_card("javidan", 2)
	runner.scene().call("_refresh")
	assert_array(_order(runner).slice(0, 2)).is_equal(["javidan", "kaveh"]) # آماده‌ی ارتقا جلوتر
	(runner.scene().get("sort_button") as Button).pressed.emit()
	var costs: Array = _order(runner).slice(0, 12).map(func(id: String) -> int: return db.cards[id].cost)
	var ascending: Array = costs.duplicate()
	ascending.sort()
	assert_array(costs).is_equal(ascending)
	(runner.scene().get("sort_button") as Button).pressed.emit()
	assert_str(_order(runner)[1]).is_equal("kaveh")
	for id: String in _order(runner).slice(12): # قفل‌ها همیشه آخر
		assert_bool(col.owns(id)).is_false()


func test_sort_choice_is_persisted_in_settings() -> void:
	var runner: GdUnitSceneRunner = _screen()
	(runner.scene().get("sort_button") as Button).pressed.emit()
	assert_str(SettingsStore.load_from(SETTINGS).collection_sort).is_equal("cost_asc")
	var again: GdUnitSceneRunner = _screen() # صفحه‌ی تازه همان ترتیب را می‌خواند
	var db: ContentDb = PlayerData.content()
	var first: int = db.cards[_order(again)[0]].cost
	var twelfth: int = db.cards[_order(again)[11]].cost
	assert_int(first).is_less_equal(twelfth)


func test_locked_card_cannot_be_added_to_the_deck() -> void:
	var runner: GdUnitSceneRunner = _screen()
	_owned_extra(runner, ["arash"])
	_swap(runner, 0, "simorgh")
	assert_array(runner.scene().get("deck")).is_equal(Profile.STARTER)


func test_swapping_a_card_saves_itself() -> void:
	var runner: GdUnitSceneRunner = _screen()
	_owned_extra(runner, ["arash"])
	runner.scene().call("open_tab", "deck")
	var out: String = (runner.scene().get("deck") as Array)[2]
	_swap(runner, 2, "arash")
	assert_str((runner.scene().get("deck") as Array)[2]).is_equal("arash")
	var saved: Array = PlayerData.load(PATH).deck
	assert_bool(saved.has("arash")).is_true()
	assert_bool(saved.has(out)).is_false()
	assert_array(saved).has_size(12)
	assert_str((runner.scene().get("deck_view") as DeckView).hint.text).is_equal(tr("COLLECTION_DECK_SAVED"))


func test_deck_page_fits_a_short_phone() -> void:
	var runner: GdUnitSceneRunner = _screen()
	runner.scene().set("size", Vector2(720, 1280))
	runner.scene().call("open_tab", "deck")
	await await_idle_frame()
	await await_idle_frame()
	var view: DeckView = runner.scene().get("deck_view")
	assert_float(view.suggest_button.get_global_rect().end.y).is_less_equal(1280.0)
	view.set_editing(true)
	await await_idle_frame()
	await await_idle_frame()
	assert_float(view.done_button.get_global_rect().end.y).is_less_equal(1280.0)


func test_locked_detail_panel_fits_the_portrait_screen() -> void:
	var runner: GdUnitSceneRunner = _screen()
	runner.scene().call("_on_cell", "simorgh") # افسانه‌ای: متن شانس و تضمین بلندتر است
	await await_idle_frame()
	var panel: Control = runner.scene().get_node("Overlay/Panel")
	assert_float(panel.get_combined_minimum_size().y).is_less_equal(1280.0 - 40.0)


func test_three_deck_slots_keep_their_own_cards() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var screen: Node = runner.scene()
	_owned_extra(runner, ["arash"])
	screen.call("open_tab", "deck")
	screen.call("_pick_slot", 1) # جای خالی: رونوشت دسته‌ی فعلی
	assert_array(screen.get("deck")).has_size(12)
	_swap(runner, 0, "arash")
	screen.call("_pick_slot", 0)
	assert_bool((screen.get("deck") as Array).has("arash")).is_false()
	var stored: SaveData = PlayerData.load(PATH)
	assert_int(stored.deck_slot).is_equal(0)
	assert_bool((stored.deck_slots[1] as Array).has("arash")).is_true()
	stored.select_deck(1)
	assert_bool(stored.deck.has("arash")).is_true()


func test_leaving_a_half_built_deck_restores_the_saved_one() -> void:
	var screen: Node = _screen().scene()
	screen.set("clipboard_read", func() -> String: return DeckCode.encode(Profile.STARTER.slice(0, 11) + ["simorgh"]))
	screen.call("open_tab", "deck")
	(screen.get("deck_view") as DeckView).paste_button.pressed.emit()
	assert_array(screen.get("deck")).has_size(11)
	screen.call("_pick_slot", 2)
	assert_array(screen.get("deck")).has_size(12)
	screen.call("_pick_slot", 0)
	assert_array(screen.get("deck")).contains_exactly_in_any_order(Profile.STARTER)


func test_suggest_fills_a_valid_deck_from_owned_cards() -> void:
	var runner: GdUnitSceneRunner = _screen()
	var screen: Node = runner.scene()
	_owned_extra(runner, ["shapur", "takhti"])
	screen.call("open_tab", "deck")
	(screen.get("deck_view") as DeckView).suggest_button.pressed.emit()
	var deck: Array[String] = screen.get("deck")
	assert_bool(PlayerData.deck_valid(deck, (screen.get("save") as SaveData).player.collection)).is_true()
	assert_bool(deck.has("shapur")).is_true()
	assert_array(PlayerData.load(PATH).deck).is_equal(deck)


func test_deck_code_goes_from_one_player_to_another() -> void:
	var box: Array[String] = [""]
	var first: Node = _screen().scene()
	first.set("clipboard_write", func(text: String) -> void: box[0] = text)
	first.call("open_tab", "deck")
	(first.get("deck_view") as DeckView).copy_button.pressed.emit()
	assert_str(box[0]).contains("HT-")
	var second: Node = _screen().scene()
	second.set("clipboard_read", func() -> String: return box[0])
	second.call("open_tab", "deck")
	(second.get("deck_view") as DeckView).paste_button.pressed.emit()
	assert_array(second.get("deck")).contains_exactly_in_any_order(Profile.STARTER)


func test_pasted_deck_leaves_out_cards_the_player_does_not_own() -> void:
	var ids: Array = Profile.STARTER.slice(0, 11) + ["simorgh"]
	var runner: GdUnitSceneRunner = _screen()
	var screen: Node = runner.scene()
	screen.set("clipboard_read", func() -> String: return DeckCode.encode(ids))
	screen.call("open_tab", "deck")
	(screen.get("deck_view") as DeckView).paste_button.pressed.emit()
	assert_array(screen.get("deck")).has_size(11).not_contains(["simorgh"])
	assert_str((screen.get("deck_view") as DeckView).hint.text).contains("سیمرغ")
	assert_bool(FileAccess.file_exists(PATH)).is_false() # ناقص است؛ ذخیره نمی‌شود


func test_wrong_clipboard_text_keeps_the_deck() -> void:
	var screen: Node = _screen().scene()
	screen.set("clipboard_read", func() -> String: return "سلام")
	screen.call("open_tab", "deck")
	(screen.get("deck_view") as DeckView).paste_button.pressed.emit()
	assert_array(screen.get("deck")).has_size(12)
