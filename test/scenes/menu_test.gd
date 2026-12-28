extends GdUnitTestSuite
## صحنه‌های منو بار می‌شوند، راست‌به‌چپ هستند و صفحه‌ها به هم راه دارند.

const MAIN_MENU: String = "res://scenes/menu/main_menu.tscn"
const SETTINGS: String = "res://scenes/menu/settings_menu.tscn"
const COLLECTION: String = "res://scenes/collection/collection_screen.tscn"
const CHESTS: String = "res://scenes/chests/chests_screen.tscn"
const SHOP: String = "res://scenes/shop/shop_screen.tscn"
const CONTACT: String = "res://scenes/menu/contact_screen.tscn"
const ABOUT: String = "res://scenes/menu/about_screen.tscn"
const SETTINGS_PATH: String = "user://menu_test_settings.cfg"


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))


func test_launch_is_the_start_scene_and_opens_the_main_menu() -> void:
	assert_str(ProjectSettings.get_setting("application/run/main_scene")).is_equal("res://scenes/launch/launch.tscn")
	assert_str(Launch.HOME).is_equal(MAIN_MENU)
	assert_bool(ProjectSettings.get_setting("application/config/quit_on_go_back")).is_false()


func test_all_screens_are_rtl() -> void:
	for path: String in [MAIN_MENU, SETTINGS, CONTACT, ABOUT, COLLECTION, CHESTS, SHOP]:
		var scene: PackedScene = load(path)
		assert_object(scene).is_not_null()
		var root: Control = auto_free(scene.instantiate())
		assert_int(root.layout_direction).is_equal(Control.LAYOUT_DIRECTION_RTL)


func test_main_menu_links_point_to_real_scenes() -> void:
	var menu_script: GDScript = load("res://scenes/menu/main_menu.gd")
	var constants: Dictionary = menu_script.get_script_constant_map()
	assert_bool(ResourceLoader.exists(constants["SETTINGS_SCENE"])).is_true()
	assert_bool(ResourceLoader.exists(constants["CONTACT_SCENE"])).is_true()
	assert_bool(ResourceLoader.exists(constants["COLLECTION_SCENE"])).is_true()
	assert_bool(ResourceLoader.exists(constants["CHESTS_SCENE"])).is_true()
	assert_bool(ResourceLoader.exists(constants["SHOP_SCENE"])).is_true()
	assert_bool(ResourceLoader.exists(SubScreen.MAIN_MENU_SCENE)).is_true()


func _menu() -> Control:
	var menu: Control = auto_free(load(MAIN_MENU).instantiate())
	var settings: SettingsStore = SettingsStore.new()
	settings.tutorial_offered = true
	settings.save_to(SETTINGS_PATH)
	menu.set("settings_path", SETTINGS_PATH)
	return menu


func test_main_menu_top_bar_has_menu_button_and_currency() -> void:
	var runner: GdUnitSceneRunner = scene_runner(_menu())
	var menu_button: Button = runner.find_child("MenuButton")
	assert_object(menu_button).is_not_null()
	assert_int(menu_button.pressed.get_connections().size()).is_equal(1)
	assert_object(runner.find_child("WalletLabel")).is_not_null()
	# منوی همبرگری در بالا-راست (شروع راست‌به‌چپ): اولین فرزند نوار بالا
	assert_str(runner.find_child("TopBar").get_child(0).name).is_equal("MenuButton")


func test_main_menu_buttons() -> void:
	var runner: GdUnitSceneRunner = scene_runner(_menu())
	for button_name: String in ["BattleButton", "MissionsButton", "ModeStory", "ModeOffline", "ModeOnline", "CardsTab", "HomeTab", "ShopTab", "MenuButton", "Chest0", "Chest3"]:
		var button: Button = runner.find_child(button_name)
		assert_bool(button.disabled).is_false()
		assert_int(button.pressed.get_connections().size()).is_greater_equal(1)


func test_contact_screen_shows_support_ways_without_network() -> void:
	var runner: GdUnitSceneRunner = scene_runner(CONTACT)
	var email: Label = runner.find_child("EmailValue")
	var phone: Label = runner.find_child("PhoneValue")
	assert_str(email.text).is_equal(SupportInfo.display(SupportInfo.EMAIL))
	assert_str(phone.text).is_equal(SupportInfo.display(SupportInfo.PHONE))
	assert_bool(phone.visible).is_equal(not SupportInfo.PHONE.is_empty())


func test_contact_email_row_opens_mail_app_and_empty_phone_does_not() -> void:
	assert_str(SupportInfo.link("tel:", "021 123")).is_equal("tel:021123")
	assert_str(SupportInfo.link("tel:", "")).is_empty()
	var runner: GdUnitSceneRunner = scene_runner(CONTACT)
	var mail: Control = runner.find_child("MailRow")
	assert_object(mail).is_not_null()
	assert_str(String(mail.get_meta("uri"))).is_equal("mailto:" + SupportInfo.EMAIL)
	assert_int(mail.gui_input.get_connections().size()).is_equal(1)
	if SupportInfo.PHONE.is_empty():
		assert_object(runner.find_child("PhoneRow")).is_null()


func test_contact_screen_links_to_about() -> void:
	var runner: GdUnitSceneRunner = scene_runner(CONTACT)
	var about: Button = runner.find_child("AboutButton")
	assert_int(about.pressed.get_connections().size()).is_equal(1)
	var constants: Dictionary = load("res://scenes/menu/contact_screen.gd").get_script_constant_map()
	assert_bool(ResourceLoader.exists(constants["ABOUT_SCENE"])).is_true()


func test_about_screen_shows_version_and_all_licenses() -> void:
	var runner: GdUnitSceneRunner = scene_runner(ABOUT)
	var version: Label = runner.find_child("Version")
	assert_str(version.text).contains(Fa.digits(str(ProjectSettings.get_setting("application/config/version"))))
	var licenses: String = (runner.find_child("Licenses") as Label).text
	for name: String in ["Godot Engine", "Card Framework", "Myket IAP", "maaacks_game_template", "Vazirmatn", "Lalezar", "Estedad"]:
		assert_str(licenses).contains(name)


func test_about_text_fade_hides_at_the_end() -> void:
	var runner: GdUnitSceneRunner = scene_runner(ABOUT)
	await await_millis(100)
	var scroll: ScrollContainer = runner.find_child("Scroll")
	var fade: TextureRect = scroll.get_parent().find_children("*", "TextureRect", false, false)[0]
	assert_bool(fade.visible).is_true() # متن لایسنس بلند است
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	bar.value = bar.max_value
	assert_bool(fade.visible).is_false()


func test_about_licenses_file_is_exported() -> void:
	var presets: ConfigFile = ConfigFile.new()
	assert_int(presets.load("res://export_presets.cfg")).is_equal(OK)
	assert_str(str(presets.get_value("preset.0", "include_filter"))).contains("assets/legal/")


func test_settings_slider_saves_value() -> void:
	var screen: Control = auto_free(load(SETTINGS).instantiate())
	screen.set("settings_path", SETTINGS_PATH)
	var runner: GdUnitSceneRunner = scene_runner(screen)
	var slider: HSlider = runner.find_child("MusicSlider")
	var label: Label = runner.find_child("MusicValue")
	assert_float(slider.value).is_equal(80.0)
	slider.value = 42
	assert_str(label.text).is_equal("۴۲")
	screen.flush()
	assert_int(SettingsStore.load_from(SETTINGS_PATH).music_volume).is_equal(42)
	SettingsStore.new().apply()


func test_settings_slider_drag_writes_once_after_the_delay() -> void:
	var screen: Control = auto_free(load(SETTINGS).instantiate())
	screen.set("settings_path", SETTINGS_PATH)
	var runner: GdUnitSceneRunner = scene_runner(screen)
	var slider: HSlider = runner.find_child("MusicSlider")
	for v: int in [60, 55, 50, 45]:
		slider.value = v
	assert_bool(FileAccess.file_exists(SETTINGS_PATH)).is_false() # هنوز روی دیسک نیست
	await await_millis(700)
	assert_int(SettingsStore.load_from(SETTINGS_PATH).music_volume).is_equal(45)
	SettingsStore.new().apply()


func test_settings_rows_have_their_icons() -> void:
	var screen: Control = auto_free(load(SETTINGS).instantiate())
	screen.set("settings_path", SETTINGS_PATH)
	var runner: GdUnitSceneRunner = scene_runner(screen)
	var kinds: Array[String] = []
	for icon: Node in screen.find_children("*", "SettingsIcon", true, false):
		kinds.append((icon as SettingsIcon).kind)
	kinds.sort()
	var expected: Array[String] = SettingsIcon.KINDS.duplicate()
	expected.sort()
	assert_array(kinds).is_equal(expected)
	assert_object(runner).is_not_null()


func test_persian_fonts_load() -> void:
	for path: String in [
		"res://assets/fonts/vazirmatn/Vazirmatn-Regular.ttf",
		"res://assets/fonts/lalezar/Lalezar-Regular.ttf",
		"res://assets/fonts/estedad/Estedad-Regular.ttf",
	]:
		var font: FontFile = load(path)
		assert_object(font).is_not_null()
		assert_bool(font.has_char("ه".unicode_at(0))).is_true()


func test_vibration_toggle_saves() -> void:
	var screen: Control = auto_free(load(SETTINGS).instantiate())
	screen.set("settings_path", SETTINGS_PATH)
	var runner: GdUnitSceneRunner = scene_runner(screen)
	var toggle: CheckButton = runner.find_child("VibrationToggle")
	assert_str(tr(toggle.text)).is_equal("لرزش")
	assert_bool(toggle.button_pressed).is_true()
	toggle.button_pressed = false
	assert_bool(SettingsStore.load_from(SETTINGS_PATH).vibration).is_false()


func test_error_reports_toggle_is_off_by_default_and_saves() -> void:
	var screen: Control = auto_free(load(SETTINGS).instantiate())
	screen.set("settings_path", SETTINGS_PATH)
	var runner: GdUnitSceneRunner = scene_runner(screen)
	var toggle: CheckButton = runner.find_child("ErrorReportsToggle")
	assert_bool(toggle.button_pressed).is_false() # فقط با رضایت بازیکن
	toggle.button_pressed = true
	assert_bool(SettingsStore.load_from(SETTINGS_PATH).error_reports).is_true()


func test_home_hero_is_highest_level_card() -> void:
	var db: ContentDb = PlayerData.content()
	var col: Collection = Collection.new()
	assert_str(HomeShowcase.hero_card(col, db)).is_empty() # خود هیرتاشک
	col.add_card("kaveh")
	col.add_card("arash")
	assert_str(HomeShowcase.hero_card(col, db)).is_empty() # همه سطح ۱
	col.cards["kaveh"]["level"] = 4
	assert_str(HomeShowcase.hero_card(col, db)).is_equal("kaveh")
	col.cards["arash"]["level"] = 7
	assert_str(HomeShowcase.hero_card(col, db)).is_equal("arash")


func test_about_uses_the_list_screen_margins() -> void:
	# مثل مأموریت‌ها و حساب: حاشیه‌ی بالای کم، تا متن حریم خصوصی جای بیشتری داشته باشد
	var about: Control = auto_free(load(ABOUT).instantiate())
	var column: Control = about.get_node("Column")
	assert_float(column.offset_top).is_equal(60.0)
	assert_float(column.offset_bottom).is_equal(-50.0)


## شبیه‌ساز اندروید: از منوی خانه که باز می‌شد، بازگشت به «تماس با ما» می‌رفت نه خانه.
func test_about_screen_goes_back_to_where_it_was_opened() -> void:
	assert_str(AboutScreen.back_scene).is_equal(SubScreen.MAIN_MENU_SCENE)
	var contact: Control = scene_runner(CONTACT).scene() as Control
	assert_str(contact.scene_file_path).is_equal(CONTACT)
	(contact.find_child("AboutButton") as Button).pressed.emit()
	assert_str(AboutScreen.back_scene).is_equal(CONTACT)
	AboutScreen.back_scene = SubScreen.MAIN_MENU_SCENE
	await get_tree().process_frame
	ScreenTransition._live.free() # خودِ رفتن به صفحه اینجا آزمایش نمی‌شود
	ScreenTransition._live = null
