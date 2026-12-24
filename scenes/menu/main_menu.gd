class_name HomeMenu
extends Control
## منوی اصلی: نوار بالا (سکه، امتیاز، منو)، سه صفحه‌ی کشیدنی (کارت‌ها | خانه | فروشگاه)، دکمه‌ی بزرگ نبرد با انتخاب حالت،
## نوار صندوق‌ها و نوار تب پایین. پنجره‌ها (منو، جایزه‌ی صندوق، مأموریت‌ها) روی همین صفحه باز می‌شوند، نه صفحه‌ی جدا.

const PUZZLE_MEDAL: float = 116.0
const PUZZLE_SIZE: Vector2 = Vector2(136.0, 156.0)
const STORY_SCENE: String = "res://scenes/story/story_map.tscn"
const COLLECTION_SCENE: String = "res://scenes/collection/collection_screen.tscn"
const CHESTS_SCENE: String = "res://scenes/chests/chests_screen.tscn"
const SHOP_SCENE: String = "res://scenes/shop/shop_screen.tscn"
const BOARD_SCENE: String = "res://scenes/board/board.tscn"
const MISSIONS_SCENE: String = "res://scenes/missions/missions_screen.tscn"
const PROLOGUE_SCENE: String = "res://scenes/prologue/prologue.tscn"
const TUTORIAL_SCENE: String = "res://scenes/tutorial/tutorial.tscn"
const SETTINGS_SCENE: String = "res://scenes/menu/settings_menu.tscn"
const MATCHMAKING_SCENE: String = "res://scenes/online/matchmaking.tscn"
const CONTACT_SCENE: String = "res://scenes/menu/contact_screen.tscn"
const ACCOUNT_SCENE: String = "res://scenes/menu/account_screen.tscn"
const LEADERBOARD_SCENE: String = "res://scenes/menu/leaderboard_screen.tscn"
const ABOUT_SCENE: String = "res://scenes/menu/about_screen.tscn"
const BOARD_CARD: PackedScene = preload("res://scenes/board/board_card.tscn")
const CARD_THEME: Theme = preload("res://assets/theme/board_theme.tres")

## ترتیب صفحه‌ها از چپ به راست روی صفحه: کارت‌ها، خانه، فروشگاه (فروشگاه سمت راست = شروع در راست‌به‌چپ).
enum Page { CARDS, HOME, SHOP }

## کارت ویترین وسط خانه؛ بزرگ، شناور و آرام چرخان.
## تا کارتی ارتقا نگرفته، خود هیرتاشک میزبان خانه است.
const HOST: Texture2D = preload("res://assets/brand/home_hirtashk.webp")
const HERO_SCALE: float = 2.5
const HERO_SCALE_MAX: float = 3.2
## فضای آزاد بالا و پایین کارت قهرمان در ویترین.
const HERO_ROOM: float = 90.0
const HERO_MIN_FIT: float = 1.6
const HERO_MAX_FIT: float = 3.8
const FLOAT_PIXELS: float = 10.0
const FLOAT_SECONDS: float = 2.4
const NAV_ICON_DIR: String = "res://assets/ui/icons/"
const RENDER_ICON_DIR: String = "res://assets/ui/nav/"
const GRAND_EDGE: Color = Color(1.0, 0.78, 0.35, 0.85)
const GRAND_CHEST: Vector2 = Vector2(208, 160)
## رنگ‌ها: طلایی = کنش اصلی و جایزه، سبز = کنش دوم (انتخاب)، قرمز = فقط هشدار و نشان.
const GOLD: Color = Color(1.0, 0.78, 0.3)
const GREEN: Color = Color(0.3, 0.78, 0.5)
const RED: Color = Color(0.92, 0.22, 0.2)
const CALM: Color = Color(0.07, 0.09, 0.24, 0.92)
const CALM_EDGE: Color = Color(0.45, 0.88, 0.86, 0.45)
const GREY: Color = Color(0.6, 0.62, 0.7)
const TEAL: Color = Color(0.45, 0.88, 0.86)
const MARGIN: int = 24
const TOP_HEIGHT: float = 76.0
const TAB_HEIGHT: float = 124.0
const BATTLE_HEIGHT: float = 148.0
const BATTLE_WIDTH: float = 590.0
const MODE_HEIGHT: float = 76.0
const MODE_SLIDE: float = 0.22
const CHEST_TILE: Vector2 = Vector2(0, 196)
const CHEST_ART: Vector2 = Vector2(126, 114)
const TITLE_FONT: FontFile = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const CREAM: Color = Color(1.0, 0.97, 0.88)
const INFO_HEIGHT: float = 104.0
const SWIPE_START: float = 22.0
const SWIPE_FRACTION: float = 0.18
const SNAP_SECONDS: float = 0.26
const PRELOAD_SECONDS: float = 0.7
const STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "focus"]
const RARITY_ORDER: Array[String] = ["common", "rare", "epic", "legendary"]
const RARITY_FX: Array[Color] = [Color(0.95, 0.72, 0.55), Color(0.55, 0.82, 1.0), Color(0.78, 0.52, 1.0), Color(1.0, 0.72, 0.25)]
const MODE_KEYS: Dictionary = {"story": "HOME_MODE_STORY", "offline": "HOME_MODE_OFFLINE", "online": "HOME_MODE_ONLINE"}
const BATTLE_KEYS: Dictionary = {"story": "HOME_BATTLE_STORY", "offline": "HOME_BATTLE_OFFLINE", "online": "HOME_BATTLE_ONLINE"}
const REWARD_CARD: Vector2 = Vector2(100, 140)
const REWARD_SCALE: float = 1.7
const CHARGE_SECONDS: float = 0.7
const OPEN_SECONDS: float = 0.4
const REVEAL_STEP: float = 0.4
const COUNT_SECONDS: float = 0.8

## مسیرها و زمان (ثانیه‌ی یونیکس؛ منفی = ساعت سیستم)؛ تست‌ها عوض می‌کنند.
var _light_offer: LightOffer
var report_path: String = ErrorReportQueue.DEFAULT_PATH
var _book_button: Button
var _puzzle_button: Button
var _puzzle_label: Label
var _puzzle_dot: Control
var save_path: String = StoryRun.save_path
var settings_path: String = SettingsStore.DEFAULT_PATH
var account_path: String = AccountStore.DEFAULT_PATH
var now: int = -1
## پیشرفت بازیکن؛ فقط با رویدادها دوباره از فایل خوانده می‌شود (نه هر ثانیه).
var save: SaveData
var mode: String = "story"
var page: Page = Page.HOME
var last_rewards: Dictionary = {}
var chest_tiles: Array[Dictionary] = []
## تست‌ها به‌جای رفتن به صحنه‌ی دیگر مسیر را اینجا می‌گیرند.
var on_open: Callable = Callable()

var _layout: VBoxContainer
var _host: Control
var _pages_root: Control
var _page_roots: Array[Control] = []
var _cards: Control # صفحه‌ی کارت‌های جاسازی‌شده
var _seen_writes: int = PlayerData.writes
var _friend_news: Dictionary = {}
var _page_dirty: Array[bool] = [false, false, false]
var _pos: float = 1.0
var _snap: Tween
var _press: Vector2 = Vector2.ZERO
var _pressing: bool = false
var _swiping: bool = false
var _tab_buttons: Array[Button] = []
var _tab_dots: Array[Control] = []
var _wallet_label: Label
var _wallet_pill: Control
var _gems_label: Label
var _gems_pill: Control
var _skip: SkipPopup
var _rating_pill: PanelContainer
var _rating_label: Label
var _medal: TextureRect
var _menu_button: Button
var _missions_button: Button
var _missions_badge: Label
var _missions_dot: Control
var _event_panel: Control
var _event_label: Label
var _event_available: bool = true
var _showcase: Control
var _hero: BoardCard
var _battle_button: Button
var _battle_sub: Label
var _mode_tray: Control
var _mode_mark: Plaque
var _mode_slide: Tween
var _dock: Control
var _tab_mark: Plaque
var _tab_icons: Array[Control] = []
var _event_title: Label
var _event_sub: Label
var _mode_buttons: Dictionary = {}
var _timer: Timer
var _claimed: bool = false
## روزی که صفحه با آن ساخته شده و روزی که جایزه‌اش پیشنهاد شده؛ بازی شاید شب تا صبح باز بماند.
var _day: int = -1
var _daily_day: int = -1
var _grand_prize: Control
var _menu_popup: Control
var _menu_tiles: Dictionary = {}
var _menu_art: ArtWarmup
var _quit_popup: Control
var _missions_popup: Control
var _missions_holder: Control
var _chest_popup: Control
var _chest_big: RewardArt
var _chest_coins: Label
var _chest_cards: HFlowContainer
var _chest_hint: Label
var _chest_close: Button
var _chest_deck: Button
var _chest_tween: Tween
var _chest_busy: bool = false
var _pack_opening: PackOpening
var _opened_type: String = ""

@onready var _daily_overlay: Control = %DailyOverlay
@onready var _daily_panel: PanelContainer = %Panel
@onready var _daily_days: GridContainer = %Days
@onready var _daily_result: Label = %Result
@onready var _daily_button: Button = %ClaimButton


func _ready() -> void:
	var settings: SettingsStore = SettingsStore.load_from(settings_path)
	settings.apply()
	mode = settings.play_mode
	if mode == "online" and OnlineClient.server_url().is_empty():
		mode = "offline"
	_day = DayClock.day_of(_now())
	save = PlayerData.load(save_path)
	Missions.ensure(save.missions, _now(), int(save.player.rng.state))
	_build_layout()
	_build_popups()
	_refresh_all()
	_layout_pages()
	_daily_button.pressed.connect(_on_daily_button)
	UiMotion.add_press_bounce(_daily_button)
	_adopt(self)
	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.autostart = true
	_timer.timeout.connect(_tick)
	add_child(_timer)
	get_tree().create_timer(PRELOAD_SECONDS).timeout.connect(_preload_pages)
	if _first_start(settings):
		settings.tutorial_offered = true
		settings.save_to(settings_path)
		_open.call_deferred(PROLOGUE_SCENE)
		return
	CloudSave.watch(self, save_path)
	ReportSender.watch(self, settings_path)
	FriendWatch.watch(self, account_path, _on_friend_news)
	if GoogleReturn.reopened(account_path):
		_open.call_deferred(ACCOUNT_SCENE)
	ClockSync.synced.connect(_on_clock_synced)
	if LightOffer.wanted(settings):
		_show_offer(LightOffer.new())
		return
	if ErrorOffer.due(settings, ErrorReportQueue.load_from(report_path)):
		_show_offer(ErrorOffer.new())
		return
	if AccountOffer.due(settings, AccountStore.load_from(account_path), save, DayClock.day_of(_now())):
		var offer: AccountOffer = AccountOffer.new()
		offer.open_account = _open.bind(ACCOUNT_SCENE)
		_show_offer(offer)
		return
	_maybe_show_daily()


## هر بار فقط یک پیشنهاد؛ با بسته شدنش ذخیره‌ی تازه و جایزه‌ی روزانه می‌آید.
func _show_offer(offer: LightOffer) -> void:
	_light_offer = offer
	offer.settings_path = settings_path
	offer.tree_exited.connect(func() -> void:
		_light_offer = null
		if is_inside_tree():
			_on_clock_synced())
	add_child(offer)


## درخواست دوستی: نقطه روی منو و کاشی دوستان. دعوت به نبرد: پرسش، اگر پنجره‌ی دیگری باز نیست.
func _on_friend_news(msg: Dictionary) -> void:
	var asks: int = FriendsScreen.entries(msg, "asks").size()
	(_menu_tiles["MenuFriends"] as MenuTile).get_node("Dot").visible = asks > 0
	_menu_button.get_node("Dot").visible = asks > 0
	_friend_news = msg
	_ask_friend_call()


## دعوت دوست پرسیده می‌شود؛ اگر پنجره‌ای باز است، پس از بسته شدنش (_tick).
func _ask_friend_call() -> void:
	if _friend_news.is_empty() or _popup_open():
		return
	var friend_call: Dictionary = FriendWatch.fresh_call(_friend_news)
	if friend_call.is_empty():
		_friend_news = {}
		return
	Sfx.play("select")
	_show_offer(AskCard.make("FRIENDS_CALL_TITLE", tr("FRIENDS_CALL_FMT") % String(friend_call["name"]), "FRIENDS_JOIN", "FRIENDS_CALL_LATER", func(yes: bool) -> void:
		if yes:
			Matchmaking.answer_code = friend_call["code"]
			_open(MATCHMAKING_SCENE)))


## ساعت واقعی رسید: شمارش‌ها درست می‌شوند و اگر روز تازه است جایزه‌ی روزانه پیشنهاد می‌شود.
func _on_clock_synced() -> void:
	if _popup_open():
		return # پنجره‌ی باز به‌هم نمی‌خورد؛ با بستنش ذخیره دوباره خوانده می‌شود
	_reload_save()
	if _daily_day != _day:
		_maybe_show_daily()


## بار اولِ اجرا (آموزش هنوز دیده یا رد نشده و پیشنهاد نشده): یک‌بار مستقیم به مقدمه‌ی داستان و بعد آموزش می‌رود.
func _first_start(settings: SettingsStore) -> bool:
	return first_start(settings, SaveStore.load_from(save_path).tutorial_done)


static func first_start(settings: SettingsStore, tutorial_done: bool) -> bool:
	return not settings.tutorial_offered and not tutorial_done


func _now() -> int:
	return now if now >= 0 else GameClock.now()


## گره‌های بی‌مالک را به منو نسبت می‌دهد تا find_child آن‌ها را بیابد.
func _adopt(node: Node) -> void:
	for child: Node in node.get_children():
		if child.owner == null:
			child.owner = self
		_adopt(child)


# ───────────────────────── ساخت صفحه ─────────────────────────

func _build_layout() -> void:
	_layout = VBoxContainer.new()
	_layout.name = "Layout"
	add_child(_layout)
	move_child(_layout, 1)
	_layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layout.offset_top = 14
	_layout.add_theme_constant_override("separation", 8)
	var top: MarginContainer = MarginContainer.new()
	top.add_theme_constant_override("margin_left", MARGIN)
	top.add_theme_constant_override("margin_right", MARGIN)
	top.add_child(_build_top_bar())
	_layout.add_child(top)
	_host = Control.new()
	_host.name = "PageHost"
	# بدون بریدن: سایه و پرش دکمه‌ها تا لبه‌ی گوشی جا دارند (صفحه‌های کناری بیرون از گوشی‌اند)
	_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_host.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_host.resized.connect(_layout_pages)
	_layout.add_child(_host)
	_pages_root = Control.new()
	_pages_root.name = "Pages"
	_pages_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(_pages_root)
	for i: int in 3:
		var root: Control = Control.new()
		root.name = ["CardsPage", "HomePage", "ShopPage"][i]
		root.mouse_filter = Control.MOUSE_FILTER_PASS
		_pages_root.add_child(root)
		_page_roots.append(root)
	_build_home_page(_page_roots[Page.HOME])
	_layout.add_child(_build_tab_bar())


func _build_top_bar() -> Control:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.name = "TopBar"
	bar.custom_minimum_size = Vector2(0, TOP_HEIGHT)
	bar.add_theme_constant_override("separation", 10)
	_menu_button = Button.new()
	_menu_button.name = "MenuButton"
	_menu_button.custom_minimum_size = Vector2(TOP_HEIGHT, TOP_HEIGHT)
	_menu_button.tooltip_text = "HOME_MENU_TITLE"
	_menu_button.pressed.connect(_show_menu)
	Plaque.attach(_menu_button, Plaque.Kind.LAPIS, {"motif": 0.0, "scoop": 11.0, "depth": 6.0})
	_button_content(_menu_button, [_menu_glyph()])
	UiMotion.add_press_bounce(_menu_button)
	bar.add_child(_menu_button)
	_dot(_menu_button)
	_wallet_label = Label.new()
	_wallet_label.name = "WalletLabel"
	_wallet_pill = WalletPill.wrap(_wallet_label)
	_wallet_pill.name = "WalletPill"
	bar.add_child(_wallet_pill)
	_gems_label = Label.new()
	_gems_label.name = "GemsLabel"
	_gems_pill = WalletPill.wrap(_gems_label, RewardTile.gem())
	_gems_pill.name = "GemsPill"
	bar.add_child(_gems_pill)
	_rating_pill = PanelContainer.new()
	_rating_pill.name = "RatingPill"
	_rating_pill.add_theme_stylebox_override("panel", _box(CALM, CALM_EDGE, 30, 2))
	_rating_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rating_label = _label("", 26, TEAL)
	_rating_label.name = "RatingLabel"
	var league: HBoxContainer = HBoxContainer.new()
	league.add_theme_constant_override("separation", 6)
	_medal = TextureRect.new()
	_medal.custom_minimum_size = Vector2(44, 44)
	_medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	league.add_child(_medal)
	league.add_child(_rating_label)
	_rating_pill.add_child(league)
	_rating_pill.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and not (event as InputEventMouseButton).pressed:
			_open(LEADERBOARD_SCENE))
	bar.add_child(_rating_pill)
	return bar


func _build_home_page(root: Control) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "HomeColumn"
	root.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.layout_direction = Control.LAYOUT_DIRECTION_RTL
	column.add_theme_constant_override("separation", 10)
	column.add_child(_build_info_row())
	_showcase = Control.new()
	_showcase.name = "Showcase"
	_showcase.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_showcase.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_showcase)
	_hero = BOARD_CARD.instantiate()
	_hero.name = "HeroCard"
	_hero.theme = CARD_THEME
	_hero.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase.add_child(_hero)
	_show_hero()
	_build_puzzle_button()
	_battle_button = Button.new()
	_battle_button.name = "BattleButton"
	_battle_button.custom_minimum_size = Vector2(BATTLE_WIDTH, BATTLE_HEIGHT)
	_battle_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Plaque.attach(_battle_button, Plaque.Kind.GOLD, {"scoop": 20.0, "tip": 24.0, "depth": 12.0, "rim": 6.0, "motif_size": 46.0, "shine": 1.0})
	_carve(_battle_button, 62, 12)
	for state: String in STATES:
		var room: StyleBoxEmpty = StyleBoxEmpty.new()
		room.content_margin_bottom = 46.0 # جای زیرنویس و ضخامت لوح
		_battle_button.add_theme_stylebox_override(state, room)
	_battle_sub = _label("", 26, Color(0.33, 0.13, 0.02))
	_battle_sub.name = "BattleSub"
	_battle_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_button.add_child(_battle_sub)
	_battle_sub.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_battle_sub.offset_top = -62.0
	_battle_sub.offset_bottom = -24.0
	_battle_button.pressed.connect(_on_battle)
	UiMotion.add_press_bounce(_battle_button)
	column.add_child(_battle_button)
	column.add_child(_build_mode_selector())
	column.add_child(_build_chest_strip())


## مدال سیمرغ کنار پهلوان: معمای روز؛ نقطه‌ی سرخ یعنی امروز هنوز حل نشده.
func _build_puzzle_button() -> void:
	_puzzle_button = Button.new()
	_puzzle_button.name = "PuzzleButton"
	_puzzle_button.layout_direction = Control.LAYOUT_DIRECTION_LTR
	for state: String in STATES:
		_puzzle_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_showcase.add_child(_puzzle_button)
	_puzzle_button.size = PUZZLE_SIZE
	var medal: CommanderMedallion = CommanderMedallion.make(PUZZLE_MEDAL)
	medal.set_portrait(load("res://assets/art/prologue/simorgh_face.webp"))
	_puzzle_button.add_child(medal)
	medal.position = Vector2((PUZZLE_SIZE.x - PUZZLE_MEDAL) * 0.5, 0.0)
	_puzzle_label = _label("", 24, CREAM)
	_puzzle_label.name = "PuzzleLabel"
	_puzzle_label.add_theme_font_override("font", TITLE_FONT)
	_puzzle_label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.12))
	_puzzle_label.add_theme_constant_override("outline_size", 8)
	_puzzle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_puzzle_button.add_child(_puzzle_label)
	_puzzle_label.position = Vector2(0.0, PUZZLE_MEDAL - 4.0)
	_puzzle_label.size = Vector2(PUZZLE_SIZE.x, PUZZLE_SIZE.y - PUZZLE_MEDAL)
	_puzzle_dot = _dot(_puzzle_button)
	_puzzle_button.pressed.connect(_on_puzzle)
	UiMotion.add_press_bounce(_puzzle_button)
	_showcase.resized.connect(func() -> void:
		_puzzle_button.position = Vector2(0.0, (_showcase.size.y - PUZZLE_SIZE.y) * 0.5))


func _on_puzzle() -> void:
	PuzzleRun.begin(_now())
	_open(BOARD_SCENE)


func _refresh_puzzle() -> void:
	var solved: bool = PuzzleRun.solved_today(save, _now())
	_puzzle_button.visible = save.tutorial_done
	_puzzle_dot.visible = not solved
	_puzzle_label.text = tr("PUZZLE_DONE") if solved else tr("PUZZLE_TITLE")
	_puzzle_label.add_theme_color_override("font_color", TEAL if solved else CREAM)


func _build_info_row() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "InfoRow"
	row.custom_minimum_size = Vector2(0, INFO_HEIGHT)
	row.add_theme_constant_override("separation", 10)
	_missions_button = Button.new()
	_missions_button.name = "MissionsButton"
	_missions_button.custom_minimum_size = Vector2(250, INFO_HEIGHT)
	_missions_button.pressed.connect(_show_missions)
	UiMotion.add_press_bounce(_missions_button)
	var inner: HBoxContainer = HBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	inner.add_child(_render_icon("missions", 74))
	var text: VBoxContainer = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", -4)
	var title: Label = _label(tr("HOME_MISSIONS_SHORT"), 30, CREAM)
	title.add_theme_font_override("font", TITLE_FONT)
	_missions_badge = _label("", 26, TEAL)
	_missions_badge.name = "MissionsBadge"
	text.add_child(title)
	text.add_child(_missions_badge)
	inner.add_child(text)
	Plaque.attach(_missions_button, Plaque.Kind.LAPIS)
	_button_content(_missions_button, [inner])
	inner.offset_left = 18
	inner.offset_right = -18
	inner.offset_bottom = -10
	_missions_dot = _dot(_missions_button)
	row.add_child(_missions_button)
	_event_panel = Control.new()
	_event_panel.name = "EventPanel"
	_event_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Plaque.attach(_event_panel, Plaque.Kind.TRAY)
	_event_panel.gui_input.connect(_on_event_input)
	var event_text_box: VBoxContainer = VBoxContainer.new()
	event_text_box.alignment = BoxContainer.ALIGNMENT_CENTER
	event_text_box.add_theme_constant_override("separation", -9)
	event_text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_title = _label("", 19, TEAL)
	_event_label = _label("", 30, GOLD)
	_event_label.name = "EventLabel"
	_event_label.add_theme_font_override("font", TITLE_FONT)
	_event_sub = _label("", 19, Color(0.86, 0.86, 0.94))
	for l: Label in [_event_title, _event_label, _event_sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		event_text_box.add_child(l)
	_event_panel.add_child(event_text_box)
	event_text_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_child(_event_panel)
	return row


## انتخاب حالت: سه خانه در یک سینی فرورفته؛ لوح فیروزه‌ای روی انتخاب می‌لغزد.
func _build_mode_selector() -> Control:
	_mode_tray = Control.new()
	_mode_tray.name = "ModeTray"
	_mode_tray.custom_minimum_size = Vector2(0, MODE_HEIGHT)
	Plaque.attach(_mode_tray, Plaque.Kind.TRAY, {"scoop": 12.0})
	_mode_mark = Plaque.make(Plaque.Kind.TURQUOISE, {"scoop": 9.0, "depth": 5.0, "rim": 3.0, "inner_line": 0.0, "motif_size": 30.0})
	_mode_tray.add_child(_mode_mark)
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Modes"
	row.add_theme_constant_override("separation", 0)
	_mode_tray.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var group: ButtonGroup = ButtonGroup.new()
	for key: String in SettingsStore.MODES:
		var button: Button = Button.new()
		button.name = "Mode" + key.capitalize()
		button.toggle_mode = true
		button.button_group = group
		button.text = MODE_KEYS[key]
		button.custom_minimum_size = Vector2(0, MODE_HEIGHT)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for state: String in STATES:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		_carve(button, 32, 8)
		button.pressed.connect(_on_mode_pressed.bind(key))
		UiMotion.add_press_bounce(button)
		row.add_child(button)
		_mode_buttons[key] = button
	row.sort_children.connect(_place_mode_mark.bind(false), CONNECT_DEFERRED)
	return _mode_tray


func _place_mode_mark(animate: bool) -> void:
	var button: Button = _mode_buttons.get(mode)
	if button == null or button.size.x <= 0.0:
		return
	var grow: float = Plaque.PAD - 7.0
	var at: Vector2 = Vector2(button.position.x - grow, -grow)
	_mode_mark.size = button.size + Vector2(grow, grow) * 2.0
	if _mode_slide != null and _mode_slide.is_valid():
		_mode_slide.kill()
	if animate and not SettingsStore.light():
		_mode_slide = _mode_mark.create_tween()
		_mode_slide.tween_property(_mode_mark, "position", at, MODE_SLIDE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_mode_mark.position = at


func _build_chest_strip() -> Control:
	var strip: HBoxContainer = HBoxContainer.new()
	strip.name = "ChestStrip"
	strip.add_theme_constant_override("separation", 10)
	for i: int in ChestSlots.SIZE:
		var tile: Button = Button.new()
		tile.name = "Chest%d" % i
		tile.custom_minimum_size = CHEST_TILE
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.pressed.connect(_on_chest.bind(i))
		UiMotion.add_press_bounce(tile)
		var plaque: Plaque = Plaque.attach(tile, Plaque.Kind.LAPIS, {"niche": 1.0, "motif_size": 32.0, "inner_line": 0.0})
		var art: RewardArt = RewardArt.make(CHEST_ART)
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var caption: Label = _label("", 25, Color.WHITE)
		caption.add_theme_font_override("font", TITLE_FONT)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var state: Label = _label("", 22, Color.WHITE)
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var inner: VBoxContainer = VBoxContainer.new()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", -6)
		inner.add_child(art)
		inner.add_child(caption)
		inner.add_child(state)
		_button_content(tile, [inner])
		inner.offset_bottom = -16
		var dot: Control = _dot(tile)
		strip.add_child(tile)
		chest_tiles.append({"button": tile, "art": art, "caption": caption, "state": state, "dot": dot, "plaque": plaque})
	return strip


func _build_tab_bar() -> Control:
	_dock = Control.new()
	_dock.name = "TabBar"
	_dock.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_dock.custom_minimum_size = Vector2(0, TAB_HEIGHT)
	# کف یکپارچه تا لبه‌ی گوشی؛ گوشه‌هایش بیرون از صفحه‌اند و فقط خط طلایی بالا دیده می‌شود
	var ground: Plaque = Plaque.attach(_dock, Plaque.Kind.TRAY, {"scoop": 0.0, "rim": 3.0, "motif": 0.1})
	ground.offset_left = -40.0
	ground.offset_right = 40.0
	ground.offset_bottom = 60.0
	_tab_mark = Plaque.make(Plaque.Kind.LAPIS, {"scoop": 15.0, "motif_size": 34.0})
	_dock.add_child(_tab_mark)
	var bar: HBoxContainer = HBoxContainer.new()
	bar.name = "Tabs"
	bar.add_theme_constant_override("separation", 0)
	_dock.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dock.resized.connect(_place_tab_indicator)
	var defs: Array = [[Page.CARDS, "HOME_TAB_CARDS", "cards", "CardsTab"], [Page.HOME, "HOME_TAB_HOME", "home", "HomeTab"], [Page.SHOP, "HOME_TAB_SHOP", "shop", "ShopTab"]]
	for d: Array in defs:
		var button: Button = Button.new()
		button.name = d[3]
		for state: String in STATES:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.custom_minimum_size = Vector2(0, TAB_HEIGHT)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(go_to_page.bind(d[0]))
		UiMotion.add_press_bounce(button)
		var inner: VBoxContainer = VBoxContainer.new()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", 0)
		var icon: Control = _render_icon(d[2], 74)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inner.add_child(icon)
		icon.pivot_offset = Vector2(37, 60)
		_tab_icons.append(icon)
		inner.add_theme_constant_override("separation", -8)
		var text: Label = _label(tr(d[1]), 28, CREAM)
		text.add_theme_font_override("font", TITLE_FONT)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inner.add_child(text)
		_button_content(button, [inner])
		_tab_dots.append(_dot(button))
		bar.add_child(button)
		_tab_buttons.append(button)
	return _dock


## لوح زبانه با انگشت بین صفحه‌ها می‌لغزد و نماد صفحه‌ی باز بزرگ می‌شود.
func _place_tab_indicator() -> void:
	if _tab_mark == null or _dock.size.x <= 0.0:
		return
	var cell: float = _dock.size.x / 3.0
	_tab_mark.size = Vector2(cell + 8.0, TAB_HEIGHT + 22.0)
	_tab_mark.position = Vector2(_pos * cell - 4.0, -16.0)
	for i: int in _tab_icons.size():
		var near: float = clampf(1.0 - absf(_pos - float(i)), 0.0, 1.0)
		_tab_icons[i].scale = Vector2.ONE * lerpf(0.86, 1.16, near)


func _build_popups() -> void:
	_menu_popup = _popup("MenuPopup", _close_menu)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_menu_popup.get_node("Center/Panel").add_child(box)
	box.add_child(_popup_heading("HOME_MENU_TITLE"))
	_build_menu_tiles(box)
	var small: GridContainer = GridContainer.new()
	small.columns = 2
	small.add_theme_constant_override("h_separation", 12)
	small.add_theme_constant_override("v_separation", 10)
	box.add_child(small)
	var items: Array = [
		["MenuSettings", "MENU_SETTINGS", "settings", _open.bind(SETTINGS_SCENE)],
		["MenuAccount", "MENU_ACCOUNT", "account", _open.bind(ACCOUNT_SCENE)],
		["MenuContact", "MENU_CONTACT", "mail", _open.bind(CONTACT_SCENE)],
		["MenuAbout", "HOME_MENU_ABOUT", "tutorial", _open.bind(ABOUT_SCENE)],
		["MenuRestore", "HOME_MENU_RESTORE", "shop", _restore_purchases],
		["MenuQuit", "MENU_QUIT", "quit", _show_quit],
	]
	for item: Array in items:
		var button: Button = Button.new()
		button.name = item[0]
		button.text = item[1]
		button.icon = load(NAV_ICON_DIR + String(item[2]) + ".png")
		button.add_theme_constant_override("icon_max_width", 34)
		button.add_theme_constant_override("h_separation", 6)
		button.custom_minimum_size = Vector2(0, 74)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 26)
		button.pressed.connect(item[3])
		UiMotion.add_press_bounce(button)
		small.add_child(button)
	_quit_popup = _popup("QuitPopup", _close_quit)
	var qbox: VBoxContainer = VBoxContainer.new()
	qbox.add_theme_constant_override("separation", 18)
	_quit_popup.get_node("Center/Panel").add_child(qbox)
	var ask: Label = _label(tr("HOME_QUIT_CONFIRM"), 38, Color.WHITE)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	qbox.add_child(ask)
	var qrow: HBoxContainer = HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 14)
	var yes: Button = Button.new()
	yes.name = "QuitYes"
	yes.text = "COMMON_YES"
	var no: Button = Button.new()
	no.name = "QuitNo"
	no.text = "COMMON_NO"
	no.theme_type_variation = &"PrimaryButton"
	for b: Button in [yes, no]:
		b.custom_minimum_size = Vector2(0, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiMotion.add_press_bounce(b)
		qrow.add_child(b)
	yes.pressed.connect(_quit)
	no.pressed.connect(_close_quit)
	qbox.add_child(qrow)
	_missions_popup = _popup("MissionsPopup", _close_missions, 660.0)
	var mbox: VBoxContainer = VBoxContainer.new()
	mbox.add_theme_constant_override("separation", 8)
	_missions_popup.get_node("Center/Panel").add_child(mbox)
	mbox.add_child(_popup_heading("HOME_MISSIONS_TITLE"))
	_missions_holder = Control.new()
	_missions_holder.name = "MissionsHolder"
	_missions_holder.custom_minimum_size = Vector2(0, 1010)
	mbox.add_child(_missions_holder)
	var mclose: Button = Button.new()
	mclose.name = "MissionsClose"
	mclose.text = "COMMON_CLOSE"
	mclose.custom_minimum_size = Vector2(0, 76)
	mclose.pressed.connect(_close_missions)
	UiMotion.add_press_bounce(mclose)
	mbox.add_child(mclose)
	_build_chest_popup()
	_skip = SkipPopup.new()
	_skip.clock = _now
	_skip.can_shop = true
	add_child(_skip)
	_skip.accepted.connect(_on_skip)
	_skip.shop_wanted.connect(func() -> void: go_to_page(Page.SHOP))
	move_child(_daily_overlay, get_child_count() - 1)


func _popup_heading(key: String) -> Label:
	var heading: Label = _label(tr(key), 48, GOLD)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", TITLE_FONT)
	return heading


## کاشی‌های نقاشی‌دار منو: قصه‌ها سراسری، بقیه دو به دو.
func _build_menu_tiles(box: VBoxContainer) -> void:
	var tales: MenuTile = _menu_tile("MenuTales", "TALES_TITLE", "locations/tange_pars.jpg", TalesScreen.PATH, 170.0)
	box.add_child(tales)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	grid.add_child(_menu_tile("MenuFriends", "FRIENDS_TITLE", "locations/zurkhaneh.jpg", FriendsScreen.PATH, 190.0))
	grid.add_child(_menu_tile("MenuHall", "HALL_TITLE", "locations/ivan_madain.jpg", HallScreen.PATH, 190.0))
	grid.add_child(_menu_tile("MenuPath", "PATH_TITLE", "story/c1_khan_2.jpg", PathScreen.PATH, 190.0))
	grid.add_child(_menu_tile("MenuBook", "BOOK_TITLE", "prologue/book.webp", BookScreen.PATH, 190.0))
	grid.add_child(_menu_tile("MenuLeaderboard", "HOME_MENU_LEAGUE", "locations/takht_jamshid.jpg", LEADERBOARD_SCENE, 190.0, LeagueCard.medal_art("clay")))
	grid.add_child(_menu_tile("MenuChests", "MENU_CHESTS", "locations/persian_gulf.jpg", CHESTS_SCENE, 190.0, load(NAV_ICON_DIR + "chests.png")))


func _menu_tile(id: String, title: String, art: String, target: String, height: float, figure: Texture2D = null) -> MenuTile:
	var tile: MenuTile = MenuTile.new(TaleReader.ART_DIR + art, title, height, figure)
	tile.name = id
	tile.pressed.connect(_open.bind(target))
	UiMotion.add_press_bounce(tile)
	_dot(tile)
	_menu_tiles[id] = tile
	return tile


## پنجره‌ی شناور: پس‌زمینه‌ی تیره‌ی نیمه‌شفاف (لمسش می‌بندد) و قاب وسط؛ هرگز تمام‌صفحه نیست.
func _popup(popup_name: String, on_dim: Callable, width: float = 600.0) -> Control:
	var root: Control = Control.new()
	root.name = popup_name
	root.visible = false
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.03, 0.1, 0.72)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			on_dim.call())
	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(width, 0)
	center.add_child(panel)
	return root


func _build_chest_popup() -> void:
	_chest_popup = _popup("ChestPopup", _on_chest_dim, 640.0)
	# باز کردن جایزه تمام‌صفحه است: بدون کادر، روی شبی تیره تا فقط نور بسته و کارت‌ها دیده شوند
	(_chest_popup.get_node("Dim") as ColorRect).color = Color(0.015, 0.015, 0.06, 0.93)
	(_chest_popup.get_node("Center/Panel") as PanelContainer).add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_chest_popup.get_node("Center/Panel").add_child(box)
	_chest_big = RewardArt.make(Vector2(320, 300))
	_chest_big.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_chest_big)
	_chest_coins = _label(" ", 44, Color(1, 0.85, 0.35))
	_chest_coins.name = "RewardCoins"
	_chest_coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_chest_coins)
	_chest_cards = HFlowContainer.new()
	_chest_cards.name = "RewardCards"
	_chest_cards.alignment = FlowContainer.ALIGNMENT_CENTER
	_chest_cards.last_wrap_alignment = FlowContainer.LAST_WRAP_ALIGNMENT_CENTER
	_chest_cards.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_chest_cards.add_theme_constant_override("h_separation", 26)
	_chest_cards.add_theme_constant_override("v_separation", 14)
	box.add_child(_chest_cards)
	_chest_hint = _label(tr("HOME_REWARD_SKIP"), 24, GREY)
	_chest_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_chest_hint)
	_chest_close = Button.new()
	_chest_close.name = "RewardClose"
	_chest_close.text = "CHESTS_GREAT"
	_chest_close.theme_type_variation = &"PrimaryButton"
	_chest_close.custom_minimum_size = Vector2(0, 92)
	_chest_close.pressed.connect(_close_chest)
	UiMotion.add_press_bounce(_chest_close)
	_chest_deck = Button.new()
	_chest_deck.name = "RewardDeck"
	_chest_deck.text = "CHESTS_BUILD_DECK"
	_chest_deck.custom_minimum_size = Vector2(0, 84)
	_chest_deck.pressed.connect(_build_deck_with_rewards)
	UiMotion.add_press_bounce(_chest_deck)
	box.add_child(_chest_deck)
	box.add_child(_chest_close)
	_pack_opening = PackOpening.new()
	_chest_popup.add_child(_pack_opening)
	_pack_opening.finished.connect(_on_pack_opened)


# ───────────────────────── ابزارهای ساخت ─────────────────────────

static func _box(bg: Color, edge: Color, radius: int, border: int = 2) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(border)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


func _label(text: String, size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _icon(icon_name: String, size: int) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = load(NAV_ICON_DIR + icon_name + ".png")
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## محتوای ظاهری دکمه: گره‌هایی که روی کل دکمه کشیده می‌شوند و لمس را به دکمه می‌سپارند.
func _button_content(button: Button, nodes: Array) -> void:
	for n: Control in nodes:
		button.add_child(n)
		n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		n.offset_left = 8
		n.offset_right = -8
		n.offset_top = 4
		n.offset_bottom = -4
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(n)


func _ignore_mouse(node: Node) -> void:
	for c: Node in node.get_children():
		if c is Control:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(c)


## نقطه‌ی قرمز اعلان گوشه‌ی بالای دکمه (فقط برای نشان و هشدار).
func _dot(parent: Control) -> Control:
	var dot: Panel = Panel.new()
	dot.name = "Dot"
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.add_theme_stylebox_override("panel", _box(RED, Color(1, 1, 1, 0.9), 12, 3))
	parent.add_child(dot)
	dot.anchor_left = 1.0
	dot.anchor_right = 1.0
	dot.offset_left = -32
	dot.offset_right = -8
	dot.offset_top = 8
	dot.offset_bottom = 32
	dot.visible = false
	return dot


func _menu_glyph() -> Control:
	var glyph: Control = Control.new()
	glyph.draw.connect(func() -> void:
		var c: Vector2 = glyph.size / 2.0
		for y: float in [-14.0, -3.0, 8.0]:
			glyph.draw_line(c + Vector2(-14, y + 2), c + Vector2(14, y + 2), Color(0.02, 0.03, 0.12, 0.7), 6.0)
			glyph.draw_line(c + Vector2(-14, y), c + Vector2(14, y), CREAM, 5.0))
	glyph.resized.connect(glyph.queue_redraw)
	return glyph


## نماد رندرشده‌ی سه‌بعدی (tools/icons3d).
func _render_icon(icon_name: String, side: int) -> TextureRect:
	var t: TextureRect = _icon("missions", side)
	t.texture = load(RENDER_ICON_DIR + icon_name + ".webp")
	return t


## نوشته‌ی دکمه‌ی لوحی: کرم با دورخط تیره و سایه، در همه‌ی حالت‌ها یک رنگ.
static func _carve(button: Button, font_size: int, outline: int) -> void:
	button.add_theme_font_override("font", TITLE_FONT)
	button.add_theme_font_size_override("font_size", font_size)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, CREAM)
	button.add_theme_color_override("font_outline_color", Color(0.22, 0.08, 0.02) if font_size > 40 else Color(0.02, 0.04, 0.14))
	button.add_theme_constant_override("outline_size", outline)


# ───────────────────────── صفحه‌ها و کشیدن ─────────────────────────

func _layout_pages() -> void:
	if _host == null:
		return
	var w: float = _host.size.x
	_pages_root.size = Vector2(w * 3.0, _host.size.y)
	for i: int in _page_roots.size():
		_page_roots[i].size = Vector2(w - MARGIN * 2.0, _host.size.y)
	_apply_pos()


func _apply_pos() -> void:
	var w: float = _host.size.x
	_pages_root.position.x = -_pos * w
	for i: int in _page_roots.size():
		_page_roots[i].position = Vector2(i * w + MARGIN, 0)
		_page_roots[i].visible = absf(_pos - float(i)) < 1.0 or i == int(page)
	_place_tab_indicator()


func go_to_page(target: Page, animate: bool = true) -> void:
	if page == Page.CARDS and target != Page.CARDS:
		_keep_deck()
	page = target
	_ensure_page(target)
	if target == Page.CARDS and is_instance_valid(_cards):
		_cards.call("reload")
	if _snap != null and _snap.is_valid():
		_snap.kill()
	if animate and is_inside_tree() and not SettingsStore.light():
		_snap = create_tween()
		_snap.tween_method(_set_pos, _pos, float(target), SNAP_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_set_pos(float(target))
	if target == Page.HOME:
		_reload_save()
	elif target == Page.CARDS:
		_mark_cards_seen()
		_tab_dots[Page.CARDS].visible = false
	_refresh_tabs()


func _set_pos(value: float) -> void:
	_pos = value
	_apply_pos()


func _refresh_tabs() -> void:
	for i: int in _tab_buttons.size():
		_tab_buttons[i].modulate = Color.WHITE if i == int(page) else Color(0.7, 0.73, 0.86)


func _input(event: InputEvent) -> void:
	if _host == null:
		return
	if _popup_open():
		if _swiping: # پنجره وسط ورق زدن باز شد؛ صفحه نباید نیمه‌راه بماند
			_end_swipe(0.0)
		_pressing = false
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = (event as InputEventMouseButton).global_position
		if (event as InputEventMouseButton).pressed:
			_pressing = _host.get_global_rect().has_point(at)
			_press = at
			_swiping = false
		else:
			if _swiping:
				_end_swipe(at.x - _press.x)
				get_viewport().set_input_as_handled() # رها کردن انگشت پس از کشیدن، دکمه‌ی زیرش را نمی‌زند
			_pressing = false
	elif event is InputEventMouseMotion and _pressing:
		var delta: Vector2 = (event as InputEventMouseMotion).global_position - _press
		if not _swiping and absf(delta.x) > SWIPE_START and absf(delta.x) > absf(delta.y) * 1.5:
			_begin_swipe()
		if _swiping:
			# کشیدن انگشت به چپ، صفحه‌ی سمت راست (فروشگاه) را می‌آورد
			_pos = clampf(float(page) - delta.x / _host.size.x, 0.0, 2.0)
			_apply_pos()
			get_viewport().set_input_as_handled()


func _begin_swipe() -> void:
	_swiping = true
	if _snap != null and _snap.is_valid():
		_snap.kill()
	for i: int in 3:
		if absi(i - int(page)) == 1:
			_ensure_page(i as Page)


func _end_swipe(dx: float) -> void:
	_swiping = false
	var target: int = int(page)
	if absf(dx) > _host.size.x * SWIPE_FRACTION:
		target = clampi(int(page) + (1 if dx < 0.0 else -1), 0, 2)
	go_to_page(target as Page)


## صفحه‌ی فروشگاه و کارت‌ها کمی بعد از شروع، آرام ساخته می‌شوند تا کشیدن روان باشد.
func _preload_pages() -> void:
	if not is_inside_tree():
		return
	_ensure_page(Page.SHOP)
	var warmup: ArtWarmup = ArtWarmup.new() # نقاشی‌ها در پس‌زمینه؛ خود صفحه بعد از آن بی‌مکث ساخته می‌شود
	warmup.finished.connect(_ensure_page.bind(Page.CARDS))
	add_child(warmup)
	warmup.start(ArtWarmup.paths_for(save.player.collection))


func _ensure_page(which: Page) -> void:
	if which == Page.HOME:
		return
	var root: Control = _page_roots[which]
	if _page_dirty[which]:
		for child: Node in root.get_children():
			root.remove_child(child)
			child.queue_free()
		_page_dirty[which] = false
	if root.get_child_count() > 0:
		return
	if which == Page.SHOP:
		_embed(SHOP_SCENE, root)
	else:
		_build_cards_page(root)
	_adopt(root)


func _build_cards_page(root: Control) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "CardsColumn"
	root.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.layout_direction = Control.LAYOUT_DIRECTION_RTL
	column.add_theme_constant_override("separation", 6)
	var replay: Button = Button.new()
	replay.name = "TutorialButton"
	replay.text = "HOME_REPLAY_TUTORIAL"
	replay.theme_type_variation = &"SmallButton"
	replay.custom_minimum_size = Vector2(0, 62)
	replay.pressed.connect(_open.bind(TUTORIAL_SCENE))
	UiMotion.add_press_bounce(replay)
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	column.add_child(top)
	_book_button = Button.new()
	_book_button.name = "BookButton"
	_book_button.text = "BOOK_TITLE"
	_book_button.custom_minimum_size = Vector2(0, 62)
	_book_button.add_theme_font_size_override("font_size", 24)
	_book_button.theme_type_variation = &"PrimaryButton" if _pages_ready() else &"SmallButton"
	_book_button.pressed.connect(_open.bind(BookScreen.PATH))
	UiMotion.add_press_bounce(_book_button)
	for b: Button in [_book_button, replay]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(b)
	var holder: Control = Control.new()
	holder.name = "CollectionHolder"
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(holder)
	_cards = _embed(COLLECTION_SCENE, holder)


## صحنه‌ی صفحه‌ی فرعی را داخل میزبان می‌گذارد: دکمه‌ی برگشت و پس‌زمینه‌ی خودش پنهان است (پس‌زمینه‌ی منو دیده می‌شود).
func _embed(path: String, parent: Control) -> Control:
	var screen: Control = (load(path) as PackedScene).instantiate()
	screen.set("embedded", true)
	screen.set("save_path", save_path)
	if "now" in screen:
		screen.set("now", now)
	parent.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for hidden: String in ["Background", "BackButton", "Title", "Ornament", "Age"]:
		_keep_hidden(screen.find_child(hidden, true, false))
	for coin_label: String in ["Coins", "CoinsLabel", "GemsLabel"]: # سکه را نوار بالا نشان می‌دهد؛ قرص دور برچسب پنهان می‌شود
		var label: Node = screen.find_child(coin_label, true, false)
		if label != null:
			var pill: Node = label
			while pill.get_parent() != null and not pill is PanelContainer and pill.get_parent() is not VBoxContainer:
				pill = pill.get_parent()
			_keep_hidden(pill)
	return screen


## گره را پنهان نگه می‌دارد، حتی اگر خود صفحه بعداً نمایانش کند (مثل سطر «سن هیرتاشک»).
func _keep_hidden(node: Node) -> void:
	if node == null:
		return
	var item: CanvasItem = node as CanvasItem
	item.hide()
	item.visibility_changed.connect(func() -> void:
		if item.visible:
			item.hide())


## محتوای صفحه‌ی فروشگاه یا کارت‌ها (در صورت نبودن ساخته می‌شود).
func page_content(which: Page) -> Control:
	_ensure_page(which)
	var root: Control = _page_roots[which]
	return root.get_child(0) as Control if root.get_child_count() > 0 else null


## صفحه‌ی فروشگاه/کارت‌ها وقتی پیشرفت از بیرون عوض شده (صندوق باز شد، مأموریت گرفته شد) با داده‌ی تازه دوباره ساخته می‌شود.
func _invalidate_pages() -> void:
	for which: Page in [Page.SHOP, Page.CARDS]:
		if _page_roots[which].get_child_count() > 0:
			_page_dirty[which] = true
	if page != Page.HOME:
		_ensure_page(page)


# ───────────────────────── نمایش و تازه‌سازی ─────────────────────────

func _reload_save() -> void:
	_seen_writes = PlayerData.writes
	_day = DayClock.day_of(_now())
	save = PlayerData.load(save_path)
	Missions.ensure(save.missions, _now(), int(save.player.rng.state))
	_refresh_all()


func _refresh_all() -> void:
	_refresh_wallet(false)
	_refresh_rating()
	_refresh_mode()
	_refresh_info()
	_refresh_puzzle()
	_refresh_chests()
	_refresh_tabs()
	var pages_ready: bool = _pages_ready()
	if _book_button != null: # صفحه‌ی کارت‌ها دیرتر ساخته می‌شود
		_book_button.theme_type_variation = &"PrimaryButton" if pages_ready else &"SmallButton"
	_tab_dots[Page.CARDS].visible = (_has_new_cards() or pages_ready) and page != Page.CARDS


## در «دفتر یاد» صفحه‌ای هست که پاداشش گرفته نشده؟
func _pages_ready() -> bool:
	return HeroBook.ready_count(HeroBook.state(save.missions), BookScreen.heroes()) > 0


## فروشگاه یا کارت‌ها چیزی ذخیره کردند: سکه و جم نوار بالا همان لحظه درست می‌شود و نسخه‌ی خانه کهنه نمی‌ماند.
func _process(_delta: float) -> void:
	if _seen_writes != PlayerData.writes:
		_reload_save()


func _tick() -> void:
	if DayClock.day_of(_now()) != _day:
		_on_clock_synced() # نیمه‌شب گذشت: مأموریت‌ها و جایزه‌ی روز تازه
	_ask_friend_call()
	_refresh_chests()
	_refresh_info()


func _refresh_wallet(bump: bool) -> void:
	_wallet_label.text = Fa.digits(save.player.collection.coins)
	_gems_label.text = Fa.digits(save.player.gems)
	if bump:
		WalletPill.bump(_wallet_pill)


func _refresh_rating() -> void:
	var profile: Dictionary = AccountStore.load_from(account_path).profile
	_rating_pill.visible = not profile.is_empty()
	if _rating_pill.visible:
		_rating_label.text = Fa.digits(int(profile["rating"]))
		_medal.texture = LeagueCard.medal_art(League.RANKS[League.index_of(int(profile["rating"]))]["id"])


func _refresh_mode() -> void:
	for key: String in _mode_buttons:
		var button: Button = _mode_buttons[key]
		var selected: bool = key == mode
		button.set_pressed_no_signal(selected)
		var unavailable: bool = key == "online" and OnlineClient.server_url().is_empty()
		button.modulate = Color(1, 1, 1, 0.45) if unavailable else (Color.WHITE if selected else Color(0.74, 0.77, 0.9))
	_place_mode_mark(true)
	_battle_sub.text = _battle_hint()
	_battle_button.text = BATTLE_KEYS[mode]
	UiMotion.nudge(_battle_button, true)


## زیرنویس دکمه‌ی نبرد: زدنش به کجا می‌رسد.
func _battle_hint() -> String:
	if mode != "story":
		return tr("HOME_BATTLE_SUB_" + mode.to_upper())
	var khan: int = save.story_khan + 1
	var chapters: int = StoryData.chapter_paths().size()
	if khan > chapters * StoryData.KHAN_COUNT:
		return tr("HOME_BATTLE_SUB_DONE")
	return tr("HOME_BATTLE_SUB_FMT") % [Fa.digits(StoryData.chapter_of(khan) + 1), Fa.digits(StoryData.local_khan(khan))]


## {done: مأموریت‌های تمام‌شده، claimable: تمام‌شده و هنوز نگرفته}.
func mission_counts() -> Dictionary:
	var done: int = 0
	var claimable: int = 0
	for m: Dictionary in save.missions.get("list", []):
		if Missions.is_complete(m):
			done += 1
			if not m["claimed"]:
				claimable += 1
	return {"done": done, "claimable": claimable}


func _refresh_info() -> void:
	var counts: Dictionary = mission_counts()
	_tab_dots[Page.SHOP].visible = MonthCard.due(save.player, _now()) > 0
	_missions_badge.text = "%s/%s" % [Fa.digits(counts["done"]), Fa.digits(Missions.COUNT)]
	_missions_dot.visible = counts["claimable"] > 0 or Tales.has_unread(save.missions, TaleBook.total()) \
		or MonthPath.ready_count(MonthPath.state(save.missions, save.player, _now())) > 0
	_event_available = event_info(_now(), PlayerData.content()) != ""
	var place: String = event_info(_now(), PlayerData.content())
	var feast: Dictionary = Festival.today(_now())
	if not feast.is_empty(): # جشن سال جای رویداد هفته را می‌گیرد (جایزه‌ی سنگر هفته سر جایش هست)
		_event_available = true
		_event_title.text = tr("FESTIVAL_LEFT_FMT") % Fa.digits(feast["left"])
		_event_label.text = tr("FESTIVAL_" + String(feast["id"]).to_upper())
		_event_sub.text = tr("FESTIVAL_TAP")
		_event_title.visible = true
		_event_sub.visible = true
		_event_panel.modulate = Color.WHITE
		_tab_dots[Page.HOME].visible = counts["claimable"] > 0 or _any_chest_ready()
		return
	_event_title.text = tr("HOME_EVENT_TITLE")
	_event_label.text = place if _event_available else tr("HOME_EVENT_NONE")
	_event_sub.text = tr("HOME_EVENT_BONUS_FMT") % Fa.digits(WeeklyEvent.BONUS_COINS)
	_event_title.visible = _event_available
	_event_sub.visible = _event_available
	_event_panel.modulate = Color.WHITE if _event_available else Color(0.65, 0.65, 0.7, 0.8)
	_tab_dots[Page.HOME].visible = counts["claimable"] > 0 or _any_chest_ready()


## کارتی در کلکسیون هست که هنوز در صفحه‌ی کارت‌ها دیده نشده؟ بار اول فقط مبنا ثبت می‌شود (کارت‌های شروع «جدید» نیستند).
func _has_new_cards() -> bool:
	var owned: Array = save.player.collection.cards.keys()
	var seen: SettingsStore = SettingsStore.load_from(settings_path)
	if not seen.cards_seen_init:
		_mark_cards_seen()
		return false
	for id: String in owned:
		if not seen.cards_seen.has(id):
			return true
	return false


func _mark_cards_seen() -> void:
	var store: SettingsStore = SettingsStore.load_from(settings_path)
	store.cards_seen.clear()
	for id: String in save.player.collection.cards.keys():
		store.cards_seen.append(id)
	store.cards_seen_init = true
	store.save_to(settings_path)


func _any_chest_ready() -> bool:
	for i: int in ChestSlots.SIZE:
		if save.player.chests.status(i, _now()) == "ready":
			return true
	return false


## زمان مثل «۰۲:۳۴:۱۰».
static func format_time(seconds: int) -> String:
	@warning_ignore("integer_division")
	return Fa.digits("%02d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60])


func _refresh_chests() -> void:
	var t: int = _now()
	var chests: ChestSlots = save.player.chests
	for i: int in ChestSlots.SIZE:
		var tile: Dictionary = chest_tiles[i]
		var status: String = chests.status(i, t)
		var type: String = chests.slots[i]["type"] if status != "empty" else ""
		(tile["art"] as RewardArt).show_reward(type, status)
		var caption: Label = tile["caption"]
		var state: Label = tile["state"]
		var button: Button = tile["button"]
		(tile["dot"] as Control).visible = status == "ready"
		match status:
			"empty":
				caption.text = tr("HOME_CHEST_EMPTY")
				state.text = " "
				caption.add_theme_color_override("font_color", GREY)
			"locked":
				caption.text = RewardArt.title(type)
				state.text = tr("HOME_CHEST_LOCKED")
				caption.add_theme_color_override("font_color", RewardArt.color_of(type))
				state.add_theme_color_override("font_color", Color.WHITE)
			"unlocking":
				caption.text = RewardArt.title(type)
				state.text = format_time(chests.seconds_left(i, t))
				caption.add_theme_color_override("font_color", RewardArt.color_of(type))
				state.add_theme_color_override("font_color", TEAL)
			_:
				caption.text = RewardArt.title(type)
				state.text = tr("HOME_CHEST_READY")
				caption.add_theme_color_override("font_color", RewardArt.color_of(type))
				state.add_theme_color_override("font_color", GOLD)
		var ready: bool = status == "ready"
		(tile["plaque"] as Plaque).set_kind(Plaque.Kind.READY if ready else (Plaque.Kind.TRAY if status == "empty" else Plaque.Kind.LAPIS))
		UiMotion.nudge(button, ready)


## پرسطح‌ترین کارت بازیکن (برابری: کارت پرقدرت‌تر، بعد شناسه)؛ بی‌کارت یا همه سطح ۱: خالی، یعنی خود هیرتاشک.
static func hero_card(collection: Collection, db: ContentDb) -> String:
	var best: String = ""
	var best_level: int = 1
	var ids: Array = collection.cards.keys()
	ids.sort()
	for id: String in ids:
		var def: CardDef = db.cards.get(id) as CardDef
		if def == null:
			continue
		var lv: int = collection.level_of(id)
		var best_def: CardDef = db.cards.get(best) as CardDef
		if lv > best_level or (lv == best_level and best_def != null and def.power > best_def.power):
			best = id
			best_level = lv
	return best


## کارت قهرمان با هاله‌ی طلایی پشتش، که بالا و پایین می‌رود و آرام کج می‌شود.
func _show_hero() -> void:
	var db: ContentDb = PlayerData.content()
	var collection: Collection = save.player.collection
	var hero_id: String = hero_card(collection, db)
	var def: CardDef = db.cards.get(hero_id) as CardDef
	if def == null:
		_hero.hide()
		_show_host()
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


## هیرتاشک با هاله‌ی پشتش، که آرام نفس می‌کشد.
func _show_host() -> void:
	var host: TextureRect = TextureRect.new()
	host.name = "Host"
	host.texture = HOST
	var halo: TextureRect = TextureRect.new()
	halo.texture = _halo_texture()
	for r: TextureRect in [halo, host]:
		r.layout_direction = Control.LAYOUT_DIRECTION_LTR
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase.add_child(halo)
	_showcase.add_child(host)
	_showcase.move_child(host, 0)
	_showcase.move_child(halo, 0)
	var place: Callable = func() -> void:
		var s: Vector2 = _showcase.size
		halo.size = Vector2.ONE * maxf(s.y * 1.25, 400.0)
		halo.position = (s - halo.size) * 0.5
		host.size = s
		host.pivot_offset = Vector2(s.x * 0.5, s.y)
	_showcase.resized.connect(place)
	place.call()
	if SettingsStore.light():
		return
	var breath: Tween = host.create_tween().set_loops()
	breath.tween_property(host, "scale", Vector2(1.006, 1.018), FLOAT_SECONDS).set_trans(Tween.TRANS_SINE)
	breath.tween_property(host, "scale", Vector2.ONE, FLOAT_SECONDS).set_trans(Tween.TRANS_SINE)


func _place_hero(halo: Control) -> void:
	# ویترین کوتاه‌تر شده؛ کارت به اندازه‌ای که جا شود کوچک می‌شود و در گوشی بلند تا ۳٫۲ بزرگ.
	var fit: float = (_showcase.size.y - 40.0) / maxf(_hero.size.y, 1.0)
	var hero_scale: float = clampf(fit, HERO_MIN_FIT, HERO_MAX_FIT)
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


# ───────────────────────── رویداد ─────────────────────────

## نام سنگر رویداد این هفته؛ خالی وقتی هیچ رویدادی نیست.
static func event_info(t: int, db: ContentDb) -> String:
	if WeeklyEvent.candidates(db).is_empty():
		return ""
	return db.locations[WeeklyEvent.location_for(t, db)].name_fa


## متن بنر: «رویداد هفته: دماوند — جایزه‌ی برد ۲۰ سکه»، یا «رویدادی فعال نیست».
func event_text() -> String:
	var place: String = event_info(_now(), PlayerData.content())
	if place == "":
		return tr("HOME_EVENT_NONE")
	return tr("MENU_EVENT_FMT") % [place, Fa.digits(WeeklyEvent.BONUS_COINS)]


func _on_event_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Sfx.play("button")
		if _show_festival():
			return
		Juice.toast(self, event_text() if _event_available else tr("HOME_EVENT_NONE_HINT"), GOLD if _event_available else GREY)


## پنجره‌ی جشن امروز؛ false اگر جشنی نیست.
func _show_festival() -> bool:
	var feast: Dictionary = Festival.today(_now())
	if feast.is_empty() or _light_offer != null:
		return not feast.is_empty()
	_show_offer(FestivalCard.open(feast, int(Festival.state(save.missions, _now())["wins"]), func(fight: bool) -> void:
		if fight and FestivalRun.begin(_now()):
			_open(BOARD_SCENE)))
	return true


# ───────────────────────── نبرد و حالت ─────────────────────────

func _on_mode_pressed(key: String) -> void:
	if key == "online" and OnlineClient.server_url().is_empty():
		_refresh_mode()
		Juice.toast(self, tr("HOME_ONLINE_UNAVAILABLE"), RED)
		return
	set_mode(key)


func set_mode(key: String) -> void:
	mode = key
	var store: SettingsStore = SettingsStore.load_from(settings_path)
	store.play_mode = key
	store.save_to(settings_path)
	_refresh_mode()


func _on_battle() -> void:
	match mode:
		"story":
			_open(_story_target())
		"offline":
			StoryRun.reset()
			_open(BOARD_SCENE)
		_:
			if OnlineClient.server_url().is_empty():
				Juice.toast(self, tr("HOME_ONLINE_UNAVAILABLE"), RED)
				return
			_open(MATCHMAKING_SCENE)


## بار اول (آموزش دیده نشده) داستان با آموزش شروع می‌شود.
func _story_target() -> String:
	return STORY_SCENE if SaveStore.load_from(save_path).tutorial_done else TUTORIAL_SCENE


# ───────────────────────── صندوق‌ها ─────────────────────────

func _on_chest(i: int) -> void:
	save = PlayerData.load(save_path)
	var t: int = _now()
	var chests: ChestSlots = save.player.chests
	match chests.status(i, t):
		"empty":
			Juice.toast(self, tr("HOME_CHEST_EMPTY_TOAST"), GREY, 0.62)
		"locked":
			if chests.start_unlock(i, t) == "busy":
				Juice.toast(self, tr("HOME_CHEST_BUSY"), RED, 0.62)
			else:
				PlayerData.save(save, save_path)
				Juice.toast(self, tr("HOME_CHEST_STARTED"), GREEN, 0.62)
		"unlocking":
			if GemSkip.sync_day(save.player, t):
				PlayerData.save(save, save_path)
			_skip.open(save.player, i)
		_:
			_open_chest(i, t)
	_refresh_chests()
	_refresh_info()


## جم داده شد: همان‌جا باز می‌شود.
func _on_skip(i: int) -> void:
	save = PlayerData.load(save_path)
	if GemSkip.apply(save.player, i, _now()) != "":
		return
	PlayerData.save(save, save_path)
	WalletPill.bump(_gems_pill)
	_refresh_wallet(false)
	_open_chest(i, _now())
	_refresh_chests()
	_refresh_info()


func _open_chest(i: int, t: int) -> void:
	_opened_type = save.player.chests.slots[i]["type"]
	last_rewards = Profile.open_ready(save.player, i, t)
	PlayerData.save(save, save_path)
	_invalidate_pages()
	_refresh_wallet(true)
	_show_chest_popup()


## ترتیب رو شدن: از معمولی به افسانه‌ای، تا بهترین کارت آخر بیاید.
static func reveal_order(cards: Array, db: ContentDb) -> Array:
	var out: Array = []
	for rank: int in RARITY_ORDER.size():
		for c: Dictionary in cards:
			var rarity: String = (db.cards[c["id"]] as CardDef).rarity
			if RARITY_ORDER.find(rarity) == rank or (rank == 0 and RARITY_ORDER.find(rarity) < 0):
				out.append(c)
	return out


func _reward_amount() -> String:
	if int(last_rewards["gems"]) > 0:
		return tr("CHESTS_GEMS_FMT") % Fa.digits(last_rewards["gems"])
	return tr("CHESTS_COINS_FMT") % Fa.digits(last_rewards["coins"])


func _show_chest_popup() -> void:
	for child: Node in _chest_cards.get_children():
		_chest_cards.remove_child(child)
		child.queue_free()
	_chest_coins.text = " "
	_chest_close.visible = false
	_chest_deck.visible = false
	_chest_hint.visible = true
	_chest_popup.show()
	_chest_busy = true
	_chest_big.show_reward(_opened_type, "ready", int(last_rewards["gems"]) > 0)
	_chest_big.opening = 0.0
	_chest_big.charge = 0.0
	var gems: bool = int(last_rewards["gems"]) > 0
	_chest_cards.visible = not (last_rewards["cards"] as Array).is_empty()
	_chest_coins.visible = int(last_rewards["coins"]) > 0 or gems
	_chest_coins.add_theme_color_override("font_color", RewardTile.GEM_COLOR if gems else Color(1, 0.85, 0.35))
	var db: ContentDb = PlayerData.content()
	var holders: Array[Control] = []
	for c: Dictionary in reveal_order(last_rewards["cards"], db):
		holders.append(_reward_holder(c, db))
	if _chest_tween != null and _chest_tween.is_valid():
		_chest_tween.kill()
	(_chest_popup.get_node("Center") as Control).visible = not _opened_type.begins_with("pack")
	if _opened_type.begins_with("pack"): # بسته را خود بازیکن باز می‌کند
		_pack_opening.open(_opened_type, reveal_order(last_rewards["cards"], db), db)
		return
	if SettingsStore.light():
		_finish_reveal()
		return
	_chest_tween = create_tween()
	_chest_tween.tween_method(func(v: float) -> void: _chest_big.charge = v, 0.0, 1.0, CHARGE_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_chest_tween.parallel().tween_callback(func() -> void:
		Sfx.play("chest_shake")
		Haptics.buzz(12)).set_delay(CHARGE_SECONDS * 0.4)
	_chest_tween.tween_method(func(v: float) -> void: _chest_big.opening = v, 0.0, 1.0, OPEN_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_chest_tween.parallel().tween_callback(func() -> void:
		Sfx.play("chest_open")
		Haptics.buzz(40)
		Juice.burst(self, _chest_big, RewardArt.color_of(_opened_type))).set_delay(OPEN_SECONDS * 0.3)
	if int(last_rewards["coins"]) > 0: # سکه‌ها می‌شمرند تا بالا
		_chest_tween.tween_callback(Sfx.play.bind("coins"))
		_chest_tween.tween_method(func(v: float) -> void:
			_chest_coins.text = tr("CHESTS_COINS_FMT") % Fa.digits(roundi(v)), 0.0, float(last_rewards["coins"]), COUNT_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if gems: # خبر کمیاب: زمرد با نور سبز رو می‌شود
		_chest_tween.tween_callback(func() -> void:
			_chest_coins.text = _reward_amount()
			Juice.flash_screen(self, RewardTile.GEM_COLOR, 0.25)
			Juice.burst(self, _chest_big, RewardTile.GEM_COLOR)
			Sfx.play("gem")
			Haptics.buzz(45))
		_chest_tween.tween_interval(COUNT_SECONDS)
	for holder: Control in holders:
		_chest_tween.tween_interval(REVEAL_STEP)
		_chest_tween.tween_callback(_reveal_holder.bind(holder, true))
	_chest_tween.tween_callback(_finish_reveal)


## خانه‌ی کارت جایزه (پشت‌رو)، با برچسب‌های ×تعداد و «جدید!» که با رو شدن دیده می‌شوند.
func _reward_holder(c: Dictionary, db: ContentDb) -> Control:
	var def: CardDef = db.cards[c["id"]]
	var holder: Control = Control.new()
	holder.custom_minimum_size = REWARD_CARD * REWARD_SCALE + Vector2(0, 40)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chest_cards.add_child(holder)
	var card: BoardCard = BOARD_CARD.instantiate()
	card.name = "RewardCard"
	card.theme = CARD_THEME
	holder.add_child(card)
	card.card_info = {"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power, "text_fa": def.text_fa, "rarity": def.rarity, "def": def}
	card.show_info()
	card.can_be_interacted_with = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size = REWARD_CARD
	card.position = REWARD_CARD * (REWARD_SCALE - 1.0) / 2.0
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2.ONE * REWARD_SCALE
	card.show_front = false
	card.modulate.a = 0.0
	var tags: HBoxContainer = HBoxContainer.new()
	tags.name = "Tags"
	tags.layout_direction = Control.LAYOUT_DIRECTION_LTR
	tags.alignment = BoxContainer.ALIGNMENT_CENTER
	tags.add_theme_constant_override("separation", 4)
	tags.position = Vector2(0, REWARD_CARD.y * REWARD_SCALE + 6)
	tags.size = Vector2(REWARD_CARD.x * REWARD_SCALE, 30)
	tags.visible = false
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags.add_child(_tag("×" + Fa.digits(int(c["copies"])), GOLD))
	if bool(c["new"]):
		tags.add_child(_tag(tr("CHESTS_NEW"), Color(0.4, 0.9, 0.8)))
	holder.add_child(tags)
	holder.set_meta("rank", maxi(RARITY_ORDER.find(def.rarity), 0))
	return holder


func _tag(text: String, color: Color) -> Control:
	var pill: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = _box(color, Color(0.08, 0.06, 0.16), 12, 2)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 0
	style.content_margin_bottom = 2
	pill.add_theme_stylebox_override("panel", style)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(_label(text, 20, Color(0.08, 0.06, 0.16)))
	return pill


func _reveal_holder(holder: Control, animate: bool) -> void:
	var card: BoardCard = holder.get_node("RewardCard")
	var rank: int = int(holder.get_meta("rank"))
	card.show_front = true
	card.modulate.a = 1.0
	(holder.get_node("Tags") as Control).visible = true
	if animate:
		card.scale = Vector2.ONE * REWARD_SCALE * 0.6
		card.create_tween().tween_property(card, "scale", Vector2.ONE * REWARD_SCALE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play("card_reveal" if rank < 2 else "reward" if rank == 2 else "legendary")
		Haptics.buzz(10 + 10 * rank)
		Juice.burst(self, card, RARITY_FX[rank])


## پایان نمایش: همه‌ی کارت‌ها رو، سکه نشان داده و دکمه‌ی «عالی» پیدا می‌شود.
func _finish_reveal() -> void:
	_chest_busy = false
	_chest_big.charge = 1.0
	_chest_big.opening = 1.0
	_chest_coins.text = _reward_amount()
	for holder: Node in _chest_cards.get_children():
		_reveal_holder(holder as Control, false)
	_chest_close.visible = true
	_chest_deck.visible = brought_new_card(last_rewards)
	_chest_hint.visible = false


## لمس هنگام نمایش، نمایش را کوتاه می‌کند (برای کسی که زیاد صندوق باز می‌کند)؛ بعد از آن بستن پنجره است.
func skip_reveal() -> void:
	if not _chest_busy:
		return
	if _pack_opening.visible:
		_pack_opening.skip()
		return
	if _chest_tween != null and _chest_tween.is_valid():
		_chest_tween.kill()
	_finish_reveal()


## همه‌ی کارت‌ها دیده شدند: ردیف کامل و دکمه‌ی «عالی!» با پرش پشت سر هم.
func _on_pack_opened() -> void:
	(_chest_popup.get_node("Center") as Control).visible = true
	_finish_reveal()
	if SettingsStore.light():
		return
	var delay: float = 0.0
	for holder: Node in _chest_cards.get_children():
		var card: Control = holder.get_node("RewardCard")
		card.scale = Vector2.ZERO
		card.create_tween().tween_property(card, "scale", Vector2.ONE * REWARD_SCALE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
		delay += 0.05
	Sfx.play("reward")


func _on_chest_dim() -> void:
	if _chest_busy:
		skip_reveal()
	else:
		_close_chest()


static func brought_new_card(rewards: Dictionary) -> bool:
	return (rewards.get("cards", []) as Array).any(func(c: Dictionary) -> bool: return c.get("new", false))


## کارت تازه آمده: یک‌راست به چیدن دسته.
func _build_deck_with_rewards() -> void:
	_close_chest()
	go_to_page(Page.CARDS)
	if is_instance_valid(_cards):
		_cards.call("open_deck")


func _close_chest() -> void:
	_chest_popup.hide()
	_reload_save()


# ───────────────────────── مأموریت‌ها ─────────────────────────

func _show_missions() -> void:
	for child: Node in _missions_holder.get_children():
		_missions_holder.remove_child(child)
		child.queue_free()
	var screen: Control = _embed(MISSIONS_SCENE, _missions_holder)
	var column: Control = screen.get_node("Column")
	column.offset_left = 4.0 # پنجره خودش حاشیه دارد؛ پهنا برای نوار پیشرفت
	column.offset_right = -4.0
	_adopt(screen)
	_missions_popup.show()


func _close_missions() -> void:
	_missions_popup.hide()
	for child: Node in _missions_holder.get_children():
		_missions_holder.remove_child(child)
		child.queue_free()
	_reload_save()
	_invalidate_pages()


# ───────────────────────── منو و خروج ─────────────────────────

func _show_menu() -> void:
	_refresh_menu_tiles()
	_menu_popup.show()
	if _menu_art == null: # نقاشی‌ها بار اول در پس‌زمینه خوانده می‌شوند، نه با هر بار ورود به خانه
		_menu_art = MenuTile.warm(self, _menu_tiles.values())


## وضعیت هر کاشی: قصه‌ی نخوانده، جایزه‌ی آماده‌ی راه، دفتر یاد و بسته‌ها.
func _refresh_menu_tiles() -> void:
	var unread: bool = Tales.has_unread(save.missions, TaleBook.total())
	var walk: Dictionary = MonthPath.state(save.missions, save.player, _now())
	var gifts: int = HeroBook.ready_count(HeroBook.state(save.missions), BookScreen.heroes())
	var news: Dictionary = {
		"MenuTales": [unread, tr("TALES_READY_SHORT") if unread else TalesScreen.unlock_text(save.missions)],
		"MenuPath": [MonthPath.ready_count(walk) > 0, PathScreen.subtitle(walk)],
		"MenuBook": [gifts > 0, tr("PATH_READY_FMT") % Fa.digits(gifts) if gifts > 0 else ""],
		"MenuChests": [_any_chest_ready(), tr("CHESTS_READY") if _any_chest_ready() else ""],
	}
	var profile: Dictionary = AccountStore.load_from(account_path).profile
	if not profile.is_empty():
		var rank: String = League.RANKS[League.index_of(int(profile["rating"]))]["id"]
		(_menu_tiles["MenuLeaderboard"] as MenuTile).set_figure(LeagueCard.medal_art(rank))
		(_menu_tiles["MenuLeaderboard"] as MenuTile).set_status(tr("LEAGUE_" + rank.to_upper()))
	for id: String in news:
		var tile: MenuTile = _menu_tiles[id]
		tile.set_ready(news[id][0])
		tile.set_status(news[id][1])
		(tile.get_node("Dot") as Control).visible = news[id][0]


func _close_menu() -> void:
	_menu_popup.hide()


## بازیابی خریدها: به صفحه‌ی فروشگاه می‌رود و همان بازیابی مایکت را اجرا می‌کند (پیام وضعیت آنجا دیده می‌شود).
func _restore_purchases() -> void:
	_close_menu()
	go_to_page(Page.SHOP)
	var shop: Control = page_content(Page.SHOP)
	if shop != null and shop.get("store") != null:
		shop.get("store").restore()


func _show_quit() -> void:
	_close_menu()
	_quit_popup.show()


func _close_quit() -> void:
	_quit_popup.hide()


func _quit() -> void:
	get_tree().quit()


func _keep_deck() -> void:
	if is_instance_valid(_cards):
		_cards.call("keep_deck")


func _open(scene_path: String) -> void:
	_keep_deck()
	if on_open.is_valid():
		on_open.call(scene_path)
		return
	ScreenTransition.go(get_tree(), scene_path)


func _popup_open() -> bool:
	return _light_offer != null or _menu_popup.visible or _quit_popup.visible or _missions_popup.visible or _chest_popup.visible or _skip.visible or _daily_overlay.visible


## برگشت اندروید: پنجره‌ی باز را می‌بندد، وگرنه به خانه برمی‌گردد، وگرنه تأیید خروج.
func handle_back() -> void:
	if _light_offer != null:
		_light_offer.close()
	elif _quit_popup.visible:
		_close_quit()
	elif _chest_popup.visible:
		_on_chest_dim()
	elif _skip.visible:
		_skip.hide()
	elif _missions_popup.visible:
		_close_missions()
	elif _menu_popup.visible:
		_close_menu()
	elif _daily_overlay.visible:
		_daily_overlay.hide()
	elif _close_embedded_overlay():
		return
	elif page != Page.HOME:
		go_to_page(Page.HOME)
	else:
		_quit_popup.show()


## پنجره‌ی جزئیات کارت در صفحه‌ی کارت‌ها باز است؟ بسته می‌شود.
func _close_embedded_overlay() -> bool:
	var overlay: Node = _page_roots[Page.CARDS].find_child("Overlay", true, false)
	if overlay != null and (overlay as CanvasItem).visible:
		(overlay as CanvasItem).hide()
		return true
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		handle_back()


# ───────────────────────── جایزه‌ی روزانه ─────────────────────────

## پنجره‌ی جایزه‌ی روزانه: فقط بعد از آموزش و وقتی امروز هنوز گرفته نشده.
func _maybe_show_daily() -> void:
	if not SaveStore.load_from(save_path).tutorial_done:
		return
	if not DailyLogin.can_claim(save, _now()):
		return
	_daily_day = DayClock.day_of(_now())
	_clear_daily()
	var today: int = DailyLogin.next_streak(save, _now())
	_daily_days.columns = 3 # شش روز در دو ردیف سه‌تایی، روز هفتم پهن زیرشان
	for i: int in DailyLogin.CYCLE - 1:
		_daily_days.add_child(_day_cell(i + 1, today))
	_add_grand_prize(today)
	_daily_overlay.show()
	UiMotion.play_intro([_daily_panel])


## خانه‌های پنجره‌ی دیروز برداشته می‌شوند تا پنجره‌ی امروز از نو ساخته شود.
func _clear_daily() -> void:
	_claimed = false
	for cell: Node in _daily_days.get_children() + ([_grand_prize] if _grand_prize != null else []):
		cell.get_parent().remove_child(cell)
		cell.queue_free()
	_grand_prize = null
	_daily_days.show()
	_daily_result.hide()
	_daily_button.text = "DAILY_CLAIM"


## روز آخر (صندوق) جایزه‌ی بزرگ است: ردیف پهن جدا زیر جدول، با قاب طلایی.
func _add_grand_prize(today: int) -> void:
	_grand_prize = _day_cell(DailyLogin.CYCLE, today)
	_grand_prize.name = "GrandPrize"
	var style: StyleBoxFlat = _grand_prize.get_theme_stylebox("panel") as StyleBoxFlat
	if today != DailyLogin.CYCLE:
		style.border_color = GRAND_EDGE
		style.set_border_width_all(3)
	var chest: Control = _grand_prize.get_child(0).get_child(1) as Control
	chest.custom_minimum_size = GRAND_CHEST
	(chest as RewardArt).show_reward(DailyLogin.CHEST_TYPE, "ready")
	var parent: Node = _daily_days.get_parent()
	parent.add_child(_grand_prize)
	parent.move_child(_grand_prize, _daily_days.get_index() + 1)
	_grand_prize.owner = self


func _day_cell(day: int, today: int) -> Control:
	var last: bool = day == DailyLogin.CYCLE
	var amount: String = RewardArt.title(DailyLogin.CHEST_TYPE) if last else tr("DAILY_COINS_FMT") % Fa.digits(DailyLogin.COINS[day - 1])
	var state: String = "claimed" if day < today else ("today" if day == today else "later")
	return RewardTile.make(tr("DAILY_DAY_FMT") % Fa.digits(day), amount, DailyLogin.CHEST_TYPE if last else "", state)


func _on_daily_button() -> void:
	if _claimed:
		_daily_overlay.hide()
		return
	save = PlayerData.load(save_path) # شاید هنگام باز بودن پنجره خریدی بازیابی یا ساعت درست شده باشد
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
	_refresh_chests()
	_invalidate_pages()
	_daily_result.show()
	_daily_button.text = tr("CHESTS_GREAT")


func _result_text(result: Dictionary) -> String:
	if result["chest"] != "":
		return tr("DAILY_GOT_CHEST_FMT") % RewardArt.title(result["chest"])
	if result["chest_full"]:
		return tr("DAILY_CHEST_FULL_FMT") % Fa.digits(result["coins"])
	return tr("DAILY_GOT_COINS_FMT") % Fa.digits(result["coins"])
