extends Control
## منوی اصلی بازی.

const STORY_SCENE: String = "res://scenes/story/story_map.tscn"
const COLLECTION_SCENE: String = "res://scenes/collection/collection_screen.tscn"
const CHESTS_SCENE: String = "res://scenes/chests/chests_screen.tscn"
const SHOP_SCENE: String = "res://scenes/shop/shop_screen.tscn"
const BOARD_SCENE: String = "res://scenes/board/board.tscn"
const MISSIONS_SCENE: String = "res://scenes/missions/missions_screen.tscn"
const TUTORIAL_SCENE: String = "res://scenes/tutorial/tutorial.tscn"
const SETTINGS_SCENE: String = "res://scenes/menu/settings_menu.tscn"
const MATCHMAKING_SCENE: String = "res://scenes/online/matchmaking.tscn"
const CONTACT_SCENE: String = "res://scenes/menu/contact_screen.tscn"
## کارت ویترین وسط منو؛ بزرگ، شناور و آرام چرخان (مثل نمایش قهرمان در بازی‌های کارتی).
const HERO_ID: String = "rostam"
const HERO_SCALE: float = 2.5
const FLOAT_PIXELS: float = 12.0
const FLOAT_SECONDS: float = 2.4
const WALLET_BG: Color = Color(0.05, 0.06, 0.16, 0.85)
const WALLET_BORDER: Color = Color(1.0, 0.78, 0.35, 0.8)
const WALLET_TEXT: Color = Color(1.0, 0.88, 0.5)
const WALLET_COIN: Vector2 = Vector2(44, 44)
const NAV_ICON_DIR: String = "res://assets/ui/icons/"
const NAV_HEIGHT: float = 118.0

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


func _ready() -> void:
	SettingsStore.load_from().apply()
	_story_button.pressed.connect(_open_story)
	_play_button.pressed.connect(_quick_match)
	_online_button.pressed.connect(_open.bind(MATCHMAKING_SCENE))
	_online_button.disabled = OnlineClient.server_url().is_empty()
	if _online_button.disabled:
		_online_button.text = tr("MENU_ONLINE_SOON")
	_collection_button.pressed.connect(_open.bind(COLLECTION_SCENE))
	_chests_button.pressed.connect(_open.bind(CHESTS_SCENE))
	_shop_button.pressed.connect(_open.bind(SHOP_SCENE))
	_missions_button.pressed.connect(_open.bind(MISSIONS_SCENE))
	_tutorial_button.pressed.connect(_open.bind(TUTORIAL_SCENE))
	_settings_button.pressed.connect(_open.bind(SETTINGS_SCENE))
	_contact_button.pressed.connect(_open.bind(CONTACT_SCENE))
	_quit_button.pressed.connect(_quit)
	for button: Button in [_story_button, _play_button, _online_button, _collection_button, _chests_button, _shop_button, _missions_button, _tutorial_button, _settings_button, _contact_button, _quit_button]:
		UiMotion.add_press_bounce(button)
	_event_label.text = event_text()
	UiMotion.play_intro([_title, _subtitle, _story_button, _play_button, _online_button, _collection_button, _chests_button, _shop_button, _missions_button, _tutorial_button, _settings_button, _contact_button, _quit_button])
	UiMotion.breathe.call_deferred(_title)
	_show_hero()
	_build_wallet()
	_add_nav_icons()
	_daily_button.pressed.connect(_on_daily_button)
	UiMotion.add_press_bounce(_daily_button)
	_maybe_show_daily()


## کارت قهرمان با هاله‌ی طلایی پشتش، که بالا و پایین می‌رود و آرام کج می‌شود (پارالاکس لایه‌ها).
func _show_hero() -> void:
	var def: CardDef = PlayerData.content().cards.get(HERO_ID) as CardDef
	if def == null:
		_hero.hide()
		return
	_hero.card_info = {"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power, "text_fa": def.text_fa, "rarity": def.rarity, "def": def}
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
	var card_size: Vector2 = _hero.size * HERO_SCALE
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


## کیف سکه بالای منو: سکه‌ی طلایی و موجودی (بعد از جایزه‌ی روزانه می‌تپد).
func _build_wallet() -> void:
	var pill: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = WALLET_BG
	style.border_color = WALLET_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(30)
	style.content_margin_left = 10
	style.content_margin_right = 18
	pill.add_theme_stylebox_override("panel", style)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var coin: Control = RewardTile.coin()
	coin.custom_minimum_size = WALLET_COIN
	_wallet_label = Label.new()
	_wallet_label.add_theme_font_size_override("font_size", 30)
	_wallet_label.add_theme_color_override("font_color", WALLET_TEXT)
	row.add_child(coin)
	row.add_child(_wallet_label)
	pill.add_child(row)
	var gap: Control = $Column/TopRow.get_node("TopGap")
	$Column/TopRow.add_child(pill)
	$Column/TopRow.move_child(pill, gap.get_index() + 1)
	_refresh_wallet(false)


func _refresh_wallet(bump: bool) -> void:
	var data: SaveData = save if save != null else PlayerData.load(save_path)
	_wallet_label.text = Fa.digits(data.player.collection.coins)
	if bump:
		var pill: Control = _wallet_label.get_parent().get_parent() as Control
		pill.pivot_offset = pill.size * 0.5
		var tween: Tween = pill.create_tween()
		tween.tween_property(pill, "scale", Vector2(1.25, 1.25), 0.15).set_trans(Tween.TRANS_BACK)
		tween.tween_property(pill, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## پنجره‌ی جایزه‌ی روزانه: فقط بعد از آموزش و وقتی امروز هنوز گرفته نشده.
func _maybe_show_daily() -> void:
	if not SaveStore.load_from(save_path).tutorial_done:
		return
	save = PlayerData.load(save_path)
	if not DailyLogin.can_claim(save, _now()):
		return
	var today: int = DailyLogin.next_streak(save, _now())
	for i: int in DailyLogin.CYCLE:
		_daily_days.add_child(_day_cell(i + 1, today))
	_daily_overlay.show()
	UiMotion.play_intro([_daily_panel])


func _day_cell(day: int, today: int) -> Control:
	var last: bool = day == DailyLogin.CYCLE
	var amount: String = tr("DAILY_CHEST") if last else tr("DAILY_COINS_FMT") % Fa.digits(DailyLogin.COINS[day - 1])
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
	_daily_days.hide()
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


## بار اول (آموزش دیده نشده) داستان با آموزش شروع می‌شود.
func _open_story() -> void:
	_open(_story_target())


func _story_target() -> String:
	return STORY_SCENE if SaveStore.load_from(save_path).tutorial_done else TUTORIAL_SCENE


## بازی سریع: حالت داستانی خاموش می‌شود.
func _quick_match() -> void:
	StoryRun.current_khan = -1
	_open(BOARD_SCENE)


func _open(scene_path: String) -> void:
	get_tree().change_scene_to_file(scene_path)


func _quit() -> void:
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _daily_overlay.visible:
			_daily_overlay.hide()
		else:
			_quit()
