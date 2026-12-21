class_name HomeMenu
extends Control
## منوی اصلی بازی.

const STORY_SCENE: String = "res://scenes/story/story_map.tscn"
const COLLECTION_SCENE: String = "res://scenes/collection/collection_screen.tscn"
const CHESTS_SCENE: String = "res://scenes/chests/chests_screen.tscn"
const GRAND_EDGE: Color = Color(1.0, 0.78, 0.35, 0.85)
const GRAND_CHEST: Vector2 = Vector2(208, 160)
const SHOP_SCENE: String = "res://scenes/shop/shop_screen.tscn"
const BOARD_SCENE: String = "res://scenes/board/board.tscn"
const MISSIONS_SCENE: String = "res://scenes/missions/missions_screen.tscn"
const TUTORIAL_SCENE: String = "res://scenes/tutorial/tutorial.tscn"
const SETTINGS_SCENE: String = "res://scenes/menu/settings_menu.tscn"
const MATCHMAKING_SCENE: String = "res://scenes/online/matchmaking.tscn"
const CONTACT_SCENE: String = "res://scenes/menu/contact_screen.tscn"
const ACCOUNT_SCENE: String = "res://scenes/menu/account_screen.tscn"
## کارت ویترین وسط منو؛ بزرگ، شناور و آرام چرخان (مثل نمایش قهرمان در بازی‌های کارتی).
const HERO_ID: String = "rostam"
const HERO_SCALE: float = 2.5
const HERO_SCALE_MAX: float = 3.2
## فضای آزاد بالا و پایین کارت قهرمان در ویترین (برای بالا و پایین رفتنش و نشان سطح).
const HERO_ROOM: float = 90.0
const FLOAT_PIXELS: float = 12.0
const FLOAT_SECONDS: float = 2.4
const NAV_ICON_DIR: String = "res://assets/ui/icons/"
const NAV_HEIGHT: float = 118.0
const TOP_ICON: int = 30
const TOP_ICON_ONLY: int = 38
const TOP_ICON_BUTTON: float = 72.0
## اندازه‌ی منظره‌ی سنگر در بنر رویداد هفته.
const EVENT_SCENERY: Vector2 = Vector2(150, 84)
const EVENT_FONT: int = 23
## برچسب «به‌زودی» روی دکمه‌ی آنلاین (رنگ‌های مات).
const SOON_BG: Color = Color(0.55, 0.12, 0.1)
const SOON_EDGE: Color = Color(0.96, 0.74, 0.32)
const SOON_TEXT: Color = Color(1.0, 0.92, 0.78)
const SOON_TILT: float = 8.0

@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _story_button: Button = %StoryButton
@onready var _play_button: Button = %PlayButton
@onready var _online_button: Button = %OnlineButton
@onready var _collection_button: Button = %CollectionButton
@onready var _chests_button: Button = %ChestsButton
@onready var _shop_button: Button = %ShopButton
@onready var _missions_button: Button = %MissionsButton
@onready var _tutorial_button: Button = %TutorialButton
@onready var _event_label: Label = %EventLabel
@onready var _settings_button: Button = %SettingsButton
@onready var _contact_button: Button = %ContactButton
@onready var _account_button: Button = %AccountButton
@onready var _quit_button: Button = %QuitButton
@onready var _daily_overlay: Control = %DailyOverlay
@onready var _daily_panel: PanelContainer = %Panel
@onready var _daily_days: GridContainer = %Days
@onready var _daily_result: Label = %Result
@onready var _daily_button: Button = %ClaimButton
@onready var _showcase: Control = %Showcase
@onready var _hero: BoardCard = %HeroCard


## مسیر ذخیره و زمان (ثانیه‌ی یونیکس، منفی = ساعت سیستم)؛ تست‌ها عوض می‌کنند.
var save_path: String = StoryRun.save_path
var now: int = -1
## پیشرفت بازیکن برای جایزه‌ی روزانه؛ فقط وقتی پنجره باز است ساخته می‌شود.
var save: SaveData
var _wallet_label: Label
var _claimed: bool = false
var _grand_prize: Control


func _ready() -> void:
	SettingsStore.load_from().apply()
	_story_button.pressed.connect(_open_story)
	_play_button.pressed.connect(_quick_match)
	_online_button.pressed.connect(_open.bind(MATCHMAKING_SCENE))
	_online_button.disabled = OnlineClient.server_url().is_empty()
	if _online_button.disabled:
		_add_soon_tag.call_deferred()
	_collection_button.pressed.connect(_open.bind(COLLECTION_SCENE))
	_chests_button.pressed.connect(_open.bind(CHESTS_SCENE))
	_shop_button.pressed.connect(_open.bind(SHOP_SCENE))
	_missions_button.pressed.connect(_open.bind(MISSIONS_SCENE))
	_tutorial_button.pressed.connect(_open.bind(TUTORIAL_SCENE))
	_settings_button.pressed.connect(_open.bind(SETTINGS_SCENE))
	_contact_button.pressed.connect(_open.bind(CONTACT_SCENE))
	_account_button.pressed.connect(_open.bind(ACCOUNT_SCENE))
	_quit_button.pressed.connect(_quit)
	for button: Button in [_story_button, _play_button, _online_button, _collection_button, _chests_button, _shop_button, _missions_button, _tutorial_button, _settings_button, _contact_button, _account_button, _quit_button]:
		UiMotion.add_press_bounce(button)
	_event_label.text = event_text()
	_add_event_scenery()
	UiMotion.play_intro([_title, _subtitle, _story_button, _play_button, _online_button, _collection_button, _chests_button, _shop_button, _missions_button, _tutorial_button, _settings_button, _contact_button, _account_button, _quit_button])
	UiMotion.breathe.call_deferred(_title)
	_show_hero()
	_build_wallet()
	_add_nav_icons()
	_add_top_icons()
	_daily_button.pressed.connect(_on_daily_button)
	UiMotion.add_press_bounce(_daily_button)
	_maybe_show_daily()


## پرسطح‌ترین کارت بازیکن (برابری: کارت پرقدرت‌تر، بعد شناسه)؛ بی‌کارت یا همه سطح ۱: رستم.
static func hero_card(collection: Collection, db: ContentDb) -> String:
	var best: String = HERO_ID
	var best_level: int = 1
	var ids: Array = collection.cards.keys()
	ids.sort()
	for id: String in ids:
		var def: CardDef = db.cards.get(id) as CardDef
		if def == null:
			continue
		var lv: int = collection.level_of(id)
		var best_def: CardDef = db.cards.get(best) as CardDef
		if lv > best_level or (lv == best_level and lv > 1 and best_def != null and def.power > best_def.power):
			best = id
			best_level = lv
	return best


## کارت قهرمان (پرسطح‌ترین کارت بازیکن، با تصویر رده‌اش) با هاله‌ی طلایی پشتش، که بالا و پایین می‌رود و آرام کج می‌شود.
func _show_hero() -> void:
	var db: ContentDb = PlayerData.content()
	var collection: Collection = (save if save != null else PlayerData.load(save_path)).player.collection
	var hero_id: String = hero_card(collection, db)
	var def: CardDef = db.cards.get(hero_id) as CardDef
	if def == null:
		_hero.hide()
		return
	_hero.card_info = {"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power, "text_fa": def.text_fa, "rarity": def.rarity, "def": def, "level": maxi(1, collection.level_of(hero_id))}
	_hero.show_info()
	_hero.can_be_interacted_with = false
	_hero.scale = Vector2.ONE * HERO_SCALE
	var halo: TextureRect = TextureRect.new()
	halo.texture = _halo_texture()
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.size = Vector2(520, 520)
	halo.pivot_offset = halo.size / 2.0
	_showcase.add_child(halo)
	_showcase.move_child(halo, 0)
	_showcase.resized.connect(_place_hero.bind(halo))
	_place_hero(halo)
	var pulse: Tween = halo.create_tween().set_loops()
	pulse.tween_property(halo, "modulate:a", 0.55, FLOAT_SECONDS).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(halo, "modulate:a", 1.0, FLOAT_SECONDS).set_trans(Tween.TRANS_SINE)
	var sway: Tween = _hero.create_tween().set_loops()
	sway.tween_property(_hero, "idle_tilt", Vector2(0.6, -0.3), FLOAT_SECONDS * 1.5).set_trans(Tween.TRANS_SINE)
	sway.tween_property(_hero, "idle_tilt", Vector2(-0.6, 0.3), FLOAT_SECONDS * 1.5).set_trans(Tween.TRANS_SINE)


func _place_hero(halo: Control) -> void:
	# گوشی بلند (۲۰:۹): ویترین بلندتر است و کارت قهرمان بزرگ‌تر می‌شود تا جای خالی نماند؛ در ۱۲۸۰ همان ۲٫۵.
	var hero_scale: float = hero_scale_for(_showcase.size.y, _hero.size.y)
	_hero.scale = Vector2.ONE * hero_scale
	halo.scale = Vector2.ONE * (hero_scale / HERO_SCALE)
	var card_size: Vector2 = _hero.size * hero_scale
	var top_left: Vector2 = (_showcase.size - card_size) / 2.0
	halo.position = _showcase.size / 2.0 - halo.size / 2.0
	var bob: Tween = _hero.get_meta("bob") as Tween if _hero.has_meta("bob") else null
	if bob != null:
		bob.kill()
	_hero.position = top_left
	bob = _hero.create_tween().set_loops()
	bob.tween_property(_hero, "position:y", top_left.y - FLOAT_PIXELS, FLOAT_SECONDS).set_trans(Tween.TRANS_SINE)
	bob.tween_property(_hero, "position:y", top_left.y + FLOAT_PIXELS, FLOAT_SECONDS).set_trans(Tween.TRANS_SINE)
	_hero.set_meta("bob", bob)


static func hero_scale_for(showcase_height: float, card_height: float) -> float:
	if card_height <= 0.0:
		return HERO_SCALE
	return clampf((showcase_height - HERO_ROOM) / card_height, HERO_SCALE, HERO_SCALE_MAX)


static func _halo_texture() -> Texture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1.0, 0.8, 0.4, 0.55))
	gradient.add_point(0.45, Color(0.45, 0.45, 1.0, 0.18))
	gradient.set_color(gradient.get_point_count() - 1, Color(0.3, 0.3, 1.0, 0.0))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 256
	tex.height = 256
	return tex


func _now() -> int:
	return now if now >= 0 else int(Time.get_unix_time_from_system())


## آیکن بالای متن هر دکمه‌ی نوار پایین.
func _add_nav_icons() -> void:
	var icons: Dictionary = {_shop_button: "shop", _chests_button: "chests", _collection_button: "collection", _missions_button: "missions", _tutorial_button: "tutorial"}
	for button: Button in [_shop_button, _chests_button, _collection_button, _missions_button, _tutorial_button]:
		button.icon = load(NAV_ICON_DIR + String(icons[button]) + ".png")
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.custom_minimum_size.y = NAV_HEIGHT


## آیکن کوچک کنار متن دکمه‌های نوار بالا، هم‌سبک نوار پایین.
func _add_top_icons() -> void:
	var icons: Dictionary = {_settings_button: "settings", _contact_button: "mail", _account_button: "account", _quit_button: "quit"}
	for button: Button in icons:
		button.icon = load(NAV_ICON_DIR + String(icons[button]) + ".png")
		button.add_theme_constant_override("icon_max_width", TOP_ICON)
		button.add_theme_constant_override("h_separation", 6)
	# تنظیمات و خروج نماد جهانی دارند: فقط آیکن، تا نوار بالا در ۷۲۰ پیکسل جا شود
	for button: Button in [_settings_button, _quit_button]:
		button.tooltip_text = button.text
		button.text = ""
		button.add_theme_constant_override("icon_max_width", TOP_ICON_ONLY)
		button.custom_minimum_size.x = TOP_ICON_BUTTON
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER


## کیف سکه بالای منو: سکه‌ی طلایی و موجودی (بعد از جایزه‌ی روزانه می‌تپد).
func _build_wallet() -> void:
	_wallet_label = Label.new()
	var pill: PanelContainer = WalletPill.wrap(_wallet_label)
	var gap: Control = $Column/TopRow.get_node("TopGap")
	$Column/TopRow.add_child(pill)
	$Column/TopRow.move_child(pill, gap.get_index() + 1)
	_refresh_wallet(false)


func _refresh_wallet(bump: bool) -> void:
	var data: SaveData = save if save != null else PlayerData.load(save_path)
	_wallet_label.text = Fa.digits(data.player.collection.coins)
	if bump:
		WalletPill.bump(_wallet_label.get_parent().get_parent() as Control)


## پنجره‌ی جایزه‌ی روزانه: فقط بعد از آموزش و وقتی امروز هنوز گرفته نشده.
func _maybe_show_daily() -> void:
	if not SaveStore.load_from(save_path).tutorial_done:
		return
	save = PlayerData.load(save_path)
	if not DailyLogin.can_claim(save, _now()):
		return
	var today: int = DailyLogin.next_streak(save, _now())
	_daily_days.columns = 3 # شش روز در دو ردیف سه‌تایی، روز هفتم پهن زیرشان
	for i: int in DailyLogin.CYCLE - 1:
		_daily_days.add_child(_day_cell(i + 1, today))
	_add_grand_prize(today)
	_daily_overlay.show()
	UiMotion.play_intro([_daily_panel])


## روز آخر (صندوق) جایزه‌ی بزرگ است: ردیف پهن جدا زیر جدول، با قاب طلایی، نه یک خانه‌ی کنار جای خالی.
func _add_grand_prize(today: int) -> void:
	_grand_prize = _day_cell(DailyLogin.CYCLE, today)
	_grand_prize.name = "GrandPrize"
	var style: StyleBoxFlat = _grand_prize.get_theme_stylebox("panel") as StyleBoxFlat
	if today != DailyLogin.CYCLE:
		style.border_color = GRAND_EDGE
		style.set_border_width_all(3)
	# صندوق درشت‌تر در ردیف پهن (همان نسبت ۱٫۳ نماد کاشی، پس aspect شیدر عوض نمی‌شود)
	var chest: Control = _grand_prize.get_child(0).get_child(1) as Control
	chest.custom_minimum_size = GRAND_CHEST
	# پرتوهای صندوق از همین حالا: جایزه‌ی بزرگ باید وسوسه کند، نه خاموش بماند.
	ChestLook.style(chest as ColorRect, DailyLogin.CHEST_TYPE, "ready")
	var parent: Node = _daily_days.get_parent()
	parent.add_child(_grand_prize)
	parent.move_child(_grand_prize, _daily_days.get_index() + 1)
	_grand_prize.owner = self


func _day_cell(day: int, today: int) -> Control:
	var last: bool = day == DailyLogin.CYCLE
	var amount: String = tr("DAILY_CHEST_FMT") % tr("CHEST_" + DailyLogin.CHEST_TYPE.to_upper()) if last else tr("DAILY_COINS_FMT") % Fa.digits(DailyLogin.COINS[day - 1])
	var state: String = "claimed" if day < today else ("today" if day == today else "later")
	return RewardTile.make(tr("DAILY_DAY_FMT") % Fa.digits(day), amount, DailyLogin.CHEST_TYPE if last else "", state)


func _on_daily_button() -> void:
	if _claimed:
		_daily_overlay.hide()
		return
	var result: Dictionary = DailyLogin.claim(save, _now())
	if result.is_empty():
		_daily_overlay.hide()
		return
	PlayerData.save(save, save_path)
	_claimed = true
	Sfx.play("reward")
	_daily_days.hide()
	_grand_prize.hide()
	_daily_result.text = _result_text(result)
	_refresh_wallet(true)
	_daily_result.show()
	_daily_button.text = tr("CHESTS_GREAT")


func _result_text(result: Dictionary) -> String:
	if result["chest"] != "":
		return tr("DAILY_GOT_CHEST_FMT") % tr("CHEST_" + String(result["chest"]).to_upper())
	if result["chest_full"]:
		return tr("DAILY_CHEST_FULL_FMT") % Fa.digits(result["coins"])
	return tr("DAILY_GOT_COINS_FMT") % Fa.digits(result["coins"])


## «رویداد هفته: دماوند — +۲۰ سکه برای برد»
func event_text() -> String:
	var t: int = _now()
	var db: ContentDb = PlayerData.content()
	var loc: LocationDef = db.locations[WeeklyEvent.location_for(t, db)]
	return tr("MENU_EVENT_FMT") % [loc.name_fa, Fa.digits(WeeklyEvent.BONUS_COINS)]


## روی دکمه‌ی آنلاینِ هنوز بسته نام حالت می‌ماند و برچسب کج «به‌زودی» گوشه‌اش می‌نشیند.
func _add_soon_tag() -> void:
	var tag: Label = Label.new()
	tag.name = "SoonTag"
	tag.text = tr("MENU_ONLINE_SOON")
	tag.add_theme_font_size_override("font_size", 20)
	tag.add_theme_color_override("font_color", SOON_TEXT)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_online_button.add_child(tag)
	var pill: PanelContainer = Pill.wrap(tag, SOON_BG, SOON_EDGE)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.owner = self
	pill.owner = self
	pill.reset_size()
	pill.pivot_offset = pill.size / 2.0
	pill.rotation_degrees = SOON_TILT
	pill.position = Vector2(_online_button.size.x - pill.size.x - 14.0, -pill.size.y * 0.45)


## منظره‌ی کوچک سنگر رویداد کنار متن بنر، تا رویداد هفته دیدنی باشد نه فقط یک خط نوشته.
func _add_event_scenery() -> void:
	var db: ContentDb = PlayerData.content()
	var scenery: ColorRect = ColorRect.new()
	var mat: ShaderMaterial = LocationLook.tile_material(WeeklyEvent.location_for(_now(), db))
	mat.set_shader_parameter("gems", false)
	mat.set_shader_parameter("tile_size", EVENT_SCENERY)
	mat.set_shader_parameter("margin", 4.0)
	scenery.material = mat
	scenery.custom_minimum_size = EVENT_SCENERY
	scenery.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	scenery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var banner: Node = _event_label.get_parent()
	banner.add_child(row)
	row.add_child(scenery)
	_event_label.reparent(row, false)
	_event_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_event_label.add_theme_font_size_override("font_size", EVENT_FONT)
	for node: Node in [row, scenery, _event_label]:
		node.owner = self # find_child فقط گره‌های دارای owner را می‌یابد


## بار اول (آموزش دیده نشده) داستان با آموزش شروع می‌شود.
func _open_story() -> void:
	_open(_story_target())


func _story_target() -> String:
	return STORY_SCENE if SaveStore.load_from(save_path).tutorial_done else TUTORIAL_SCENE


## بازی سریع: حالت داستانی خاموش می‌شود.
func _quick_match() -> void:
	StoryRun.reset()
	_open(BOARD_SCENE)


func _open(scene_path: String) -> void:
	ScreenTransition.go(get_tree(), scene_path)


func _quit() -> void:
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _daily_overlay.visible:
			_daily_overlay.hide()
		else:
			_quit()
