class_name HomeMenu
extends Control
## منوی اصلی: نوار بالا (سکه، امتیاز، منو)، سه صفحه‌ی کشیدنی (کارت‌ها | خانه | فروشگاه)، دکمه‌ی بزرگ نبرد با انتخاب حالت،
## نوار صندوق‌ها و نوار تب پایین. پنجره‌ها (منو، جایزه‌ی صندوق، مأموریت‌ها) روی همین صفحه باز می‌شوند، نه صفحه‌ی جدا.
## ظاهر هر بخش در scenes/menu/home/ است؛ اینجا فقط ورق زدن، ذخیره و وصل کردن بخش‌ها به هم می‌ماند.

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

## ترتیب صفحه‌ها از چپ به راست روی صفحه: کارت‌ها، خانه، فروشگاه (فروشگاه سمت راست = شروع در راست‌به‌چپ).
enum Page { CARDS, HOME, SHOP }

const MARGIN: int = 24
const BATTLE_SIZE: Vector2 = Vector2(590.0, 148.0)
const BATTLE_KEYS: Dictionary = {"story": "HOME_BATTLE_STORY", "offline": "HOME_BATTLE_OFFLINE", "online": "HOME_BATTLE_ONLINE"}
const SWIPE_START: float = 22.0
const SWIPE_FRACTION: float = 0.18
const SNAP_SECONDS: float = 0.26
const PRELOAD_SECONDS: float = 0.7
const TOAST_HEIGHT: float = 0.62

## مسیرها و زمان (ثانیه‌ی یونیکس؛ منفی = ساعت سیستم)؛ تست‌ها عوض می‌کنند.
var save_path: String = StoryRun.save_path
var settings_path: String = SettingsStore.DEFAULT_PATH
var account_path: String = AccountStore.DEFAULT_PATH
var report_path: String = ErrorReportQueue.DEFAULT_PATH
var now: int = -1
## تست‌ها به‌جای رفتن به صحنه‌ی دیگر مسیر را اینجا می‌گیرند.
var on_open: Callable = Callable()
## پیشرفت بازیکن؛ فقط با رویدادها دوباره از فایل خوانده می‌شود (نه هر ثانیه).
var save: SaveData
var mode: String = "story"
var page: Page = Page.HOME
var last_rewards: Dictionary = {}
var chest_strip: HomeChestStrip
var info_row: HomeInfoRow

var _seen_writes: int = PlayerData.writes
## روزی که صفحه با آن ساخته شده؛ بازی شاید شب تا صبح باز بماند.
var _day: int = -1
var _friend_news: Dictionary = {}
var _light_offer: LightOffer

# بخش‌های صفحه
var _host: Control
var _pages_root: Control
var _page_roots: Array[Control] = []
var _shop_dirty: bool = false
var _cards: Control # صفحه‌ی کارت‌های جاسازی‌شده
## درخواست دوستی منتظر جواب است (نقطه‌ی منو).
var _friend_asks: bool = false
var _top_bar: HomeTopBar
var _tab_bar: HomeTabBar
var _mode_bar: HomeModeBar
var _puzzle: HomePuzzleMedal
var _battle_button: Button
var _battle_sub: Label

# ورق زدن با انگشت
var _pos: float = 1.0
var _snap: Tween
var _press: Vector2 = Vector2.ZERO
var _pressing: bool = false
var _swiping: bool = false

# پنجره‌ها
var _menu_popup: HomeMenuPopup
var _quit_popup: HomePopup
var _missions_popup: HomePopup
var _missions_holder: Control
var _chest_popup: RewardPopup
var _skip: SkipPopup

@onready var _daily_overlay: DailyPopup = %DailyOverlay


func _ready() -> void:
	var settings: SettingsStore = SettingsStore.load_from(settings_path)
	settings.apply()
	mode = settings.play_mode
	if mode == "online" and OnlineClient.server_url().is_empty():
		mode = "offline"
	_day = DayClock.day_of(_now())
	save = PlayerData.load(save_path)
	Missions.ensure(save.missions, _now(), int(save.player.rng.state))
	_dress()
	_build_layout()
	_build_popups()
	_refresh_all()
	_layout_pages()
	_daily_overlay.save_path = save_path
	_daily_overlay.clock = _now
	_daily_overlay.claimed.connect(_on_daily_claimed)
	_adopt(self)
	var timer: Timer = Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)
	# زیر پرده‌ی آغاز همان لحظه؛ وگرنه کمی بعد تا ورود به خانه روان باشد
	get_tree().create_timer(0.0 if LaunchScreen.covering else PRELOAD_SECONDS).timeout.connect(_preload_pages)
	if _first_start(settings):
		settings.tutorial_offered = true
		settings.save_to(settings_path)
		_open.call_deferred(PROLOGUE_SCENE)
		return
	CloudSave.watch(self, save_path)
	ReportSender.watch(self, settings_path)
	GameNews.watch(self, settings_path, _now())
	FriendWatch.watch(self, account_path, _on_friend_news)
	if GoogleReturn.reopened(account_path):
		_open.call_deferred(ACCOUNT_SCENE)
	ClockSync.synced.connect(_on_clock_synced)
	var offer: LightOffer = _due_offer(settings)
	if offer != null:
		_show_offer(offer)
	else:
		_daily_overlay.offer(save)


## خانه رنگ و بارش مناسبت امروز را می‌پوشد؛ مناسبت که تمام شد، خودش برمی‌گردد.
func _dress() -> void:
	SkyLook.feast = String(Occasion.today(_now()).get("id", ""))
	var sky: Node = get_node_or_null("Background")
	if sky == null:
		return
	SkyLook.refresh(sky)
	for old: String in ["OccasionAir", "OccasionScene"]:
		if sky.has_node(old):
			sky.get_node(old).free()
	if SkyLook.feast != "":
		OccasionLook.scene(sky, SkyLook.feast, get_viewport_rect().size)
		OccasionLook.rain(sky, SkyLook.feast, get_viewport_rect().size)


## پیشنهاد امروز (حالت سبک، گزارش خطا، ساخت حساب یا پوستر مناسبت تازه)؛ null اگر چیزی نیست.
func _due_offer(settings: SettingsStore) -> LightOffer:
	if LightOffer.wanted(settings):
		return LightOffer.new()
	if ErrorOffer.due(settings, ErrorReportQueue.load_from(report_path)):
		return ErrorOffer.new()
	var news: NewsCard = NewsCard.due(settings, save, func() -> void:
		AccountScreen.want_change = true
		_open(ACCOUNT_SCENE))
	if news != null:
		return news
	if ArtOffer.due(settings, save, DayClock.day_of(_now())):
		return ArtOffer.new()
	if AccountOffer.due(settings, AccountStore.load_from(account_path), save, DayClock.day_of(_now())):
		var offer: AccountOffer = AccountOffer.new()
		offer.open_account = _open.bind(ACCOUNT_SCENE)
		return offer
	var day: Dictionary = Occasion.today(_now())
	if not day.is_empty() and settings.occasion_seen != day["key"]:
		return OccasionPoster.open(day, save_path, _now(), _on_poster)
	return null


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
	var waiting: bool = FriendsScreen.entries(msg, "asks").size() > 0
	_menu_popup.show_friend_asks(waiting)
	_friend_asks = waiting
	_top_bar.show_menu_dot(waiting or _pages_ready())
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
	if _daily_overlay.offered_day != _day:
		_daily_overlay.offer(save)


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
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Layout"
	add_child(column)
	move_child(column, 1)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_top = 14
	column.add_theme_constant_override("separation", 8)
	var top: MarginContainer = MarginContainer.new()
	top.add_theme_constant_override("margin_left", MARGIN)
	top.add_theme_constant_override("margin_right", MARGIN)
	_top_bar = HomeTopBar.new()
	_top_bar.menu_pressed.connect(_show_menu)
	_top_bar.league_pressed.connect(_open.bind(LEADERBOARD_SCENE))
	top.add_child(_top_bar)
	column.add_child(top)
	_host = Control.new()
	_host.name = "PageHost"
	# بدون بریدن: سایه و پرش دکمه‌ها تا لبه‌ی گوشی جا دارند (صفحه‌های کناری بیرون از گوشی‌اند)
	_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_host.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_host.resized.connect(_layout_pages)
	column.add_child(_host)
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
	_tab_bar = HomeTabBar.new()
	_tab_bar.tab_pressed.connect(go_to_page)
	column.add_child(_tab_bar)


func _build_home_page(root: Control) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "HomeColumn"
	root.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.layout_direction = Control.LAYOUT_DIRECTION_RTL
	column.add_theme_constant_override("separation", 10)
	info_row = HomeInfoRow.new()
	info_row.missions_pressed.connect(_show_missions)
	info_row.event_pressed.connect(_on_event_pressed)
	column.add_child(info_row)
	column.add_child(_build_showcase())
	column.add_child(_build_battle_button())
	_mode_bar = HomeModeBar.new()
	_mode_bar.picked.connect(_on_mode_pressed)
	column.add_child(_mode_bar)
	chest_strip = HomeChestStrip.new()
	chest_strip.chest_pressed.connect(_on_chest)
	column.add_child(chest_strip)


func _build_showcase() -> Control:
	var showcase: HomeShowcase = HomeShowcase.new()
	# کارت قهرمان فقط درون درخت می‌تواند خودش را پر کند؛ زودتر، خانه‌ی کسی که کارتی را ارتقا داده بی‌نوشته می‌ماند
	showcase.ready.connect(func() -> void:
		showcase.setup(save.player.collection, PlayerData.content(), String(Festival.today(_now()).get("id", "")), Occasion.today(_now())))
	_puzzle = HomePuzzleMedal.new()
	_puzzle.pressed.connect(_on_puzzle)
	showcase.add_child(_puzzle)
	showcase.resized.connect(func() -> void:
		_puzzle.position = Vector2(0.0, (showcase.size.y - HomePuzzleMedal.SIZE.y) * 0.5))
	return showcase


func _build_battle_button() -> Button:
	_battle_button = Button.new()
	_battle_button.name = "BattleButton"
	_battle_button.custom_minimum_size = BATTLE_SIZE
	_battle_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Plaque.attach(_battle_button, Plaque.Kind.GOLD, {"scoop": 20.0, "tip": 24.0, "depth": 12.0, "rim": 6.0, "motif_size": 46.0, "shine": 1.0})
	HomeUi.carve(_battle_button, 62, 12)
	for state: String in HomeUi.STATES:
		var room: StyleBoxEmpty = StyleBoxEmpty.new()
		room.content_margin_bottom = 46.0 # جای زیرنویس و ضخامت لوح
		_battle_button.add_theme_stylebox_override(state, room)
	_battle_sub = HomeUi.label("", 26, Color(0.33, 0.13, 0.02))
	_battle_sub.name = "BattleSub"
	_battle_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_button.add_child(_battle_sub)
	_battle_sub.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_battle_sub.offset_top = -62.0
	_battle_sub.offset_bottom = -24.0
	_battle_button.pressed.connect(_on_battle)
	UiMotion.add_press_bounce(_battle_button)
	return _battle_button


func _on_puzzle() -> void:
	PuzzleRun.begin(_now())
	_open(BOARD_SCENE)


func _build_popups() -> void:
	_menu_popup = HomeMenuPopup.new()
	_menu_popup.dim_pressed.connect(_menu_popup.hide)
	_menu_popup.open_wanted.connect(_open)
	_menu_popup.quit_wanted.connect(_show_quit)
	add_child(_menu_popup)
	_quit_popup = _build_quit_popup()
	add_child(_quit_popup)
	_missions_popup = HomePopup.new("MissionsPopup", 660.0, 8)
	_missions_popup.dim_pressed.connect(_close_missions)
	_missions_popup.box.add_child(HomeUi.heading(tr("HOME_MISSIONS_TITLE")))
	_missions_holder = Control.new()
	_missions_holder.name = "MissionsHolder"
	_missions_holder.custom_minimum_size = Vector2(0, 1010)
	_missions_popup.box.add_child(_missions_holder)
	_missions_popup.add_button("MissionsClose", "COMMON_CLOSE", 76.0, _close_missions)
	add_child(_missions_popup)
	_chest_popup = RewardPopup.new()
	_chest_popup.dim_pressed.connect(_on_chest_dim)
	_chest_popup.closed.connect(_close_chest)
	_chest_popup.deck_wanted.connect(_build_deck_with_rewards)
	add_child(_chest_popup)
	_skip = SkipPopup.new()
	_skip.clock = _now
	_skip.can_shop = true
	add_child(_skip)
	_skip.accepted.connect(_on_skip)
	_skip.shop_wanted.connect(func() -> void: go_to_page(Page.SHOP))
	move_child(_daily_overlay, get_child_count() - 1)


func _build_quit_popup() -> HomePopup:
	var popup: HomePopup = HomePopup.new("QuitPopup", 600.0, 18)
	popup.dim_pressed.connect(_close_quit)
	var ask: Label = HomeUi.label(tr("HOME_QUIT_CONFIRM"), 38, Color.WHITE)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	popup.box.add_child(ask)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	popup.box.add_child(row)
	var yes: Button = popup.add_button("QuitYes", "COMMON_YES", 84.0, _quit)
	var no: Button = popup.add_button("QuitNo", "COMMON_NO", 84.0, _close_quit)
	no.theme_type_variation = &"PrimaryButton"
	for b: Button in [yes, no]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.reparent(row, false)
	return popup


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
	_tab_bar.show_position(_pos)


func go_to_page(target: Page, animate: bool = true) -> void:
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
		_tab_bar.dots[Page.CARDS].visible = false
	_tab_bar.show_page(page)


func _set_pos(value: float) -> void:
	_pos = value
	_apply_pos()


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
			_pressing = _host.get_global_rect().has_point(at) and not _on_own_swipe(at)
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


## فهرست افقی کارت‌ها خودش کشیده می‌شود، نه صفحه.
func _on_own_swipe(at: Vector2) -> bool:
	return get_tree().get_nodes_in_group(DeckView.OWN_SWIPE).any(func(n: Node) -> bool:
		return (n as Control).is_visible_in_tree() and (n as Control).get_global_rect().has_point(at))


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


## کارت‌ها و فروشگاه ساخته شده‌اند؟ پرده‌ی آغاز کمی برایش صبر می‌کند.
func is_warm() -> bool:
	return _page_roots[Page.CARDS].get_child_count() > 0


## صفحه‌ی فروشگاه و کارت‌ها کمی بعد از شروع، آرام ساخته می‌شوند تا کشیدن روان باشد.
func _preload_pages() -> void:
	if not is_inside_tree():
		return
	_ensure_page(Page.SHOP)
	var warmup: ArtWarmup = ArtWarmup.new() # نقاشی‌ها در پس‌زمینه؛ خود صفحه بعد از آن بی‌مکث ساخته می‌شود
	warmup.finished.connect(_ensure_page.bind(Page.CARDS))
	add_child(warmup)
	warmup.start(ArtWarmup.paths_for(save.player.collection), true)


func _ensure_page(which: Page) -> void:
	if which == Page.HOME:
		return
	var root: Control = _page_roots[which]
	if which == Page.SHOP and _shop_dirty:
		for child: Node in root.get_children():
			root.remove_child(child)
			child.queue_free()
		_shop_dirty = false
	if root.get_child_count() > 0:
		return
	if which == Page.SHOP:
		_embed(SHOP_SCENE, root)
	else:
		_build_cards_page(root)
	_adopt(root)


func _build_cards_page(root: Control) -> void:
	_cards = _embed(COLLECTION_SCENE, root)
	_cards.connect("road_taken", _on_road_taken)


## جایزه‌ی «راه ارتقا»: همان نمایش باز شدن بسته و کیسه.
func _on_road_taken(type: String, rewards: Dictionary) -> void:
	save = PlayerData.load(save_path)
	last_rewards = rewards
	_top_bar.show_wallet(save.player.collection.coins, save.player.gems)
	_chest_popup.open(type, rewards)


## صحنه‌ی صفحه‌ی فرعی را داخل میزبان می‌گذارد: دکمه‌ی برگشت و پس‌زمینه‌ی خودش پنهان است (پس‌زمینه‌ی منو دیده می‌شود).
func _embed(path: String, parent: Control) -> Control:
	var screen: Control = (load(path) as PackedScene).instantiate()
	screen.set("embedded", true)
	screen.set("save_path", save_path)
	if "now" in screen:
		screen.set("now", now)
	(screen.get_node("Background") as CanvasItem).visible = false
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


## پیشرفت از بیرون عوض شده (صندوق باز شد، مأموریت گرفته شد): فروشگاه با داده‌ی تازه از نو ساخته می‌شود؛
## صفحه‌ی کارت‌ها سنگین است و خودش تازه می‌شود (reload، هر بار که باز شود).
func _invalidate_pages() -> void:
	_shop_dirty = _page_roots[Page.SHOP].get_child_count() > 0
	if page == Page.SHOP:
		_ensure_page(page)
	elif page == Page.CARDS and is_instance_valid(_cards):
		_cards.call("reload")


# ───────────────────────── نمایش و تازه‌سازی ─────────────────────────

func _reload_save() -> void:
	_seen_writes = PlayerData.writes
	_day = DayClock.day_of(_now())
	save = PlayerData.load(save_path)
	Missions.ensure(save.missions, _now(), int(save.player.rng.state))
	_refresh_all()


func _refresh_all() -> void:
	_top_bar.show_wallet(save.player.collection.coins, save.player.gems)
	_top_bar.show_rating(_account_profile())
	_refresh_mode()
	_refresh_info()
	_puzzle.visible = save.tutorial_done
	_puzzle.show_solved(PuzzleRun.solved_today(save, _now()))
	_refresh_chests()
	_tab_bar.show_page(page)
	_top_bar.show_menu_dot(_friend_asks or _pages_ready())
	_tab_bar.dots[Page.CARDS].visible = (_has_new_cards() or bool(UpgradeRoad.next(save.missions, save.player)["ready"])) and page != Page.CARDS


## نمایه‌ی حساب آنلاین؛ خالی یعنی مهمان.
func _account_profile() -> Dictionary:
	return AccountStore.load_from(account_path).profile


## در «دفتر یاد» صفحه‌ای هست که پاداشش گرفته نشده؟
func _pages_ready() -> bool:
	return HeroBook.ready_count(HeroBook.state(save.missions), BookScreen.heroes()) > 0


## فروشگاه یا کارت‌ها چیزی ذخیره کردند: سکه و جم نوار بالا همان لحظه درست می‌شود و نسخه‌ی خانه کهنه نمی‌ماند.
func _process(_delta: float) -> void:
	if _seen_writes != PlayerData.writes:
		_reload_save()


func _tick() -> void:
	if DayClock.day_of(_now()) != _day:
		_dress()
		_shop_dirty = _page_roots[Page.SHOP].get_child_count() > 0 and page != Page.SHOP # مناسبت تازه
		_on_clock_synced() # نیمه‌شب گذشت: مأموریت‌ها و جایزه‌ی روز تازه
	_ask_friend_call()
	_refresh_chests()
	_refresh_info()


func _refresh_mode() -> void:
	_mode_bar.show_mode(mode, not OnlineClient.server_url().is_empty())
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
		if save.story_gold < SaveData.MAX_KHAN:
			return tr("HOME_BATTLE_SUB_GOLD_FMT") % [Fa.digits(save.story_gold + 1), Fa.digits(SaveData.MAX_KHAN)]
		return tr("HOME_BATTLE_SUB_DONE")
	if save.story_stage > 0:
		return tr("HOME_BATTLE_SUB_STAGE_FMT") % [Fa.digits(StoryData.chapter_of(khan) + 1), Fa.digits(StoryData.local_khan(khan)), Fa.digits(save.story_stage + 1)]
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
	var t: int = _now()
	var counts: Dictionary = mission_counts()
	var news: bool = counts["claimable"] > 0 or Tales.has_unread(save.missions, TaleBook.total()) \
		or SeasonPass.all_ready(save.player, MonthPath.state(save.missions, save.player, t)) > 0
	info_row.show_missions(counts["done"], news)
	info_row.show_event(t, PlayerData.content())
	_tab_bar.dots[Page.SHOP].visible = MonthCard.due(save.player, t) > 0 or Occasion.gift_ready(save.player, t)
	_tab_bar.dots[Page.HOME].visible = counts["claimable"] > 0 or _any_chest_ready()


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


func _refresh_chests() -> void:
	chest_strip.refresh(save.player.chests, _now())


# ───────────────────────── رویداد ─────────────────────────


func _on_event_pressed() -> void:
	Sfx.play("button")
	if _show_occasion() or _show_festival():
		return
	if info_row.event_available:
		Juice.toast(self, info_row.event_text(_now(), PlayerData.content()), HomeUi.GOLD)
	else:
		Juice.toast(self, tr("HOME_EVENT_NONE_HINT"), HomeUi.GREY)


## پوستر مناسبت امروز؛ false اگر مناسبتی نیست.
func _show_occasion() -> bool:
	var day: Dictionary = Occasion.today(_now())
	if day.is_empty() or _light_offer != null:
		return not day.is_empty()
	_show_offer(OccasionPoster.open(day, save_path, _now(), _on_poster))
	return true


func _on_poster(choice: String) -> void:
	if choice == "shop":
		go_to_page(Page.SHOP)
	elif not _show_festival():
		_on_battle()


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
		Juice.toast(self, tr("HOME_ONLINE_UNAVAILABLE"), HomeUi.RED)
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
				Juice.toast(self, tr("HOME_ONLINE_UNAVAILABLE"), HomeUi.RED)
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
			Juice.toast(self, tr("HOME_CHEST_EMPTY_TOAST"), HomeUi.GREY, TOAST_HEIGHT)
		"locked":
			if chests.start_unlock(i, t) == "busy":
				Juice.toast(self, tr("HOME_CHEST_BUSY"), HomeUi.RED, TOAST_HEIGHT)
			else:
				PlayerData.save(save, save_path)
				Juice.toast(self, tr("HOME_CHEST_STARTED"), HomeUi.GREEN, TOAST_HEIGHT)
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
	_top_bar.bump_gems()
	_top_bar.show_wallet(save.player.collection.coins, save.player.gems)
	_open_chest(i, _now())
	_refresh_chests()
	_refresh_info()


func _open_chest(i: int, t: int) -> void:
	var type: String = save.player.chests.slots[i]["type"]
	last_rewards = Profile.open_ready(save.player, i, t)
	PlayerData.save(save, save_path)
	_invalidate_pages()
	_top_bar.show_wallet(save.player.collection.coins, save.player.gems)
	_top_bar.bump_coins()
	_chest_popup.open(type, last_rewards)


## لمس بیرون: وسط نمایش آن را کوتاه می‌کند، بعد از آن پنجره را می‌بندد.
func _on_chest_dim() -> void:
	if _chest_popup.busy:
		_chest_popup.skip()
	else:
		_close_chest()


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
	_menu_popup.open(save, _now(), _account_profile(), _any_chest_ready())


func _show_quit() -> void:
	_menu_popup.hide()
	_quit_popup.show()


func _close_quit() -> void:
	_quit_popup.hide()


func _quit() -> void:
	get_tree().quit()


func _open(scene_path: String) -> void:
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
		_menu_popup.hide()
	elif _daily_overlay.visible:
		_daily_overlay.hide()
	elif _close_embedded_overlay():
		return
	elif page != Page.HOME:
		go_to_page(Page.HOME)
	else:
		_quit_popup.show()


## جزئیات کارت یا انتخاب جایگزین در صفحه‌ی کارت‌ها باز است؟ بسته می‌شود.
func _close_embedded_overlay() -> bool:
	return page == Page.CARDS and is_instance_valid(_cards) and _cards.call("close_layer")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and BackGuard.fresh(self):
		handle_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		handle_back()


# ───────────────────────── جایزه‌ی روزانه ─────────────────────────

func _on_daily_claimed(claimed_save: SaveData) -> void:
	save = claimed_save
	_top_bar.show_wallet(save.player.collection.coins, save.player.gems)
	_top_bar.bump_coins()
	_refresh_chests()
	_invalidate_pages()
