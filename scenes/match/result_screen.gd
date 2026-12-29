class_name ResultScreen
extends Control
## صفحه‌ی نتیجه‌ی مسابقه: عنوان، دلیل، گرو، قدرت هر سنگر و دکمه‌های بعدی.

## بازیکن «دوباره» را زد.
signal again_pressed
## بازیکن «منوی اصلی» را زد.
signal menu_pressed
## لمس صندوق برنده‌شده: برو به صفحه‌ی صندوق‌ها
signal chest_pressed

const TITLES: Dictionary = {"win": "RESULT_WIN", "loss": "RESULT_LOSS", "draw": "RESULT_DRAW"}
const REASONS: Dictionary = {
	"locations": "RESULT_REASON_LOCATIONS",
	"total": "RESULT_REASON_TOTAL",
	"draw": "RESULT_REASON_DRAW",
	"retreat": "RESULT_REASON_RETREAT",
}
## رنگ پرتو و عنوان هر نتیجه، و اینکه پرتو بچرخد یا نه.
const MOODS: Dictionary = {
	"win": [Color(1.0, 0.8, 0.35), 1.0],
	"loss": [Color(0.8, 0.18, 0.12), 0.0],
	"draw": [Color(0.35, 0.5, 1.0), 0.4],
}
const WIN_ROW: Color = Color(1.0, 0.85, 0.4)
const LOSS_ROW: Color = Color(1.0, 0.5, 0.45)
const SLAM_SECONDS: float = 0.45
const CONFETTI_AMOUNT: int = 60
const ROW_TILE: Vector2 = Vector2(104, 60)
const ME_GEM: Color = Color(0.13, 0.62, 0.56)
const OPP_GEM: Color = Color(0.78, 0.2, 0.18)
const GEM_SIZE: Vector2 = Vector2(64, 40)
const GEM_CAPTION: Color = Color(0.78, 0.8, 0.88)
const STAKE_BG: Color = Color(0.42, 0.08, 0.07)
const STAKE_EDGE: Color = Color(1.0, 0.78, 0.35)
const STAKE_TEXT: Color = Color(1.0, 0.9, 0.7)
const CHEST_ART_SIZE: Vector2 = Vector2(200, 150)
const CHEST_TEXT_ROOM: float = 142.0
## پس از فرود عنوان، سطرهای سنگر یکی‌یکی مهر می‌خورند؛ سطر بردهٔ ما جرقهٔ طلایی می‌گیرد.
const ROW_STAMP_DELAY: float = 0.55
const ROW_STAMP_STEP: float = 0.22
const ROW_STAMP_SCALE: float = 1.12
## نکته‌ی بازی پس از شکست یا مساوی، تا جای خالی صفحه چیزی برای دست بعد بدهد.
const TIP_KEYS: Array[String] = ["RESULT_TIP_ERA", "RESULT_TIP_RETREAT", "RESULT_TIP_REVEAL", "RESULT_TIP_FARMAN", "RESULT_TIP_HIDDEN", "RESULT_TIP_FARR"]
## از این بلندی به بعد (۲۰:۹) فاصله‌ی بالای عنوان باز می‌شود؛ نسبتش به فاصله‌ی پیش از دکمه‌ها.
const TALL_SCREEN: float = 1400.0
const TALL_TOP_RATIO: float = 0.6
const TIP_BG: Color = Color(0.07, 0.09, 0.2, 0.85)
const HERO_TOP_RATIO: float = 30.0
const HERO_CENTER: float = 0.2
const HERO_WIDTH: float = 1.1
const HERO_GRADE: Color = Color(0.72, 0.7, 0.8) # کمی تیره، تا نوشته‌ها خوانا بمانند
const DEFEAT: Texture2D = preload("res://assets/art/story/defeat.jpg")
const DEFEAT_FACES: float = 420.0 # عنوان دست‌کم این‌قدر پایین‌تر از لبه‌ی بالای نقاشی
const DEFEAT_GRADE: Color = Color(0.86, 0.82, 0.88)
const TIP_EDGE: Color = Color(0.36, 0.8, 0.76, 0.7)

var _stake_pill: Control
var _tip: PanelContainer
var _tip_text: Label
var _hero: CinemaLayer
var _tall_spacer: Control
var _card: PictureCard

@onready var _title: Label = %TitleLabel
@onready var _reason: Label = %ReasonLabel
@onready var _stake: Label = %StakeLabel
@onready var _rows: VBoxContainer = %Rows
@onready var _chest: Label = %ChestLabel
@onready var _again: Button = %AgainButton
@onready var _menu: Button = %MenuButton
@onready var _burst: ColorRect = %Burst


func _ready() -> void:
	z_index = 100 # روی کارت‌های دست
	_chest.resized.connect(func() -> void: _chest.pivot_offset = _chest.size / 2.0)
	_again.pressed.connect(again_pressed.emit)
	_menu.pressed.connect(menu_pressed.emit)
	UiMotion.add_press_bounce(_again)
	UiMotion.add_press_bounce(_menu)
	_stake_pill = Pill.wrap(_stake, STAKE_BG, STAKE_EDGE) # هم‌رنگ دکمه‌ی رجز میدان
	_stake.add_theme_color_override("font_color", STAKE_TEXT)
	_add_tip()
	_add_tall_spacer()


## در گوشی‌های بلند (۲۰:۹) بخشی از فضای اضافه بالای عنوان می‌رود تا محتوا بالا نچسبد و
## همه‌ی جای خالی میان صندوق و دکمه‌ها نیفتد. در ۱۲۸۰ پنهان است (جا تنگ است و فاصله‌ی VBox هم نمی‌گیرد).
func _add_tall_spacer() -> void:
	var spacer: Control = Control.new()
	spacer.name = "TallSpacer"
	_tall_spacer = spacer
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.size_flags_stretch_ratio = TALL_TOP_RATIO
	_title.add_sibling(spacer)
	spacer.get_parent().move_child(spacer, 0)
	var fit: Callable = func() -> void: spacer.visible = size.y >= TALL_SCREEN
	resized.connect(fit)
	fit.call()
	# پرتوها همراه عنوان پایین می‌آیند (در ۱۲۸۰ عنوان در y=۰ ستون است و جای پرتو عوض نمی‌شود).
	var burst_top: float = _burst.position.y
	(_title.get_parent() as Container).sort_children.connect(func() -> void: _burst.position.y = burst_top + _title.position.y)


func _add_tip() -> void:
	_tip = PanelContainer.new()
	_tip.name = "TipPanel"
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = TIP_BG
	style.border_color = TIP_EDGE
	style.set_border_width_all(2)
	style.set_corner_radius_all(22)
	style.set_content_margin_all(18)
	_tip.add_theme_stylebox_override("panel", style)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var head: Label = Label.new()
	head.text = "RESULT_TIP_TITLE"
	head.name = "TipHead"
	head.theme_type_variation = &"AccentLabel"
	head.add_theme_font_size_override("font_size", 28)
	_tip_text = Label.new()
	_tip_text.name = "TipText"
	_tip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_text.add_theme_font_size_override("font_size", 28)
	box.add_child(head)
	box.add_child(_tip_text)
	_tip.add_child(box)
	_tip.hide()
	_chest.add_sibling(_tip)


## نکته فقط وقتی جای صندوق خالی است (شکست یا مساوی بی‌جایزه).
func _show_tip(visible_now: bool, index: int = -1) -> void:
	_tip.visible = visible_now
	if visible_now:
		var i: int = index if index >= 0 else randi() % TIP_KEYS.size()
		_tip_text.text = tr(TIP_KEYS[i])


## «win» / «loss» / «draw» از دید بازیکن ۰.
static func outcome(state: MatchState) -> String:
	if state.winner == MatchState.DRAW or state.winner < 0: # بدون نتیجه مثل مساوی نشان داده می‌شود
		return "draw"
	return "win" if state.winner == 0 else "loss"


## برچسب دکمه‌ی دوم (مثلاً «نقشه» در بازی داستانی).
func set_menu_label(text: String) -> void:
	_menu.text = text


## معمای روز: گرو ندارد، دلیل جای خود را به text می‌دهد و hint (اگر باشد) جای نکته‌ی تصادفی می‌نشیند.
func show_puzzle(text: String, hint: String) -> void:
	_stake_pill.hide()
	_reason.text = text
	_tip.visible = not hint.is_empty()
	_tip_text.text = hint


## خبری که جای نکته‌ی تصادفی می‌نشیند (جان‌های هفت‌خان).
func show_note(title: String, text: String) -> void:
	(_tip_text.get_parent().get_node("TipHead") as Label).text = title
	_tip_text.text = text
	_tip.show()


## بردِ داستان: دکمه‌ی بزرگ به ادامه‌ی داستان می‌رود و «دوباره» دوم می‌شود.
func offer_story_next(label_key: String = "RESULT_STORY_NEXT") -> void:
	_again.text = tr(label_key)
	_menu.text = tr("RESULT_AGAIN")
	_again.pressed.disconnect(again_pressed.emit)
	_menu.pressed.disconnect(menu_pressed.emit)
	_again.pressed.connect(menu_pressed.emit)
	_menu.pressed.connect(again_pressed.emit)


## پس از برد: دکمه‌ی «کارت پیروزی» کنار دکمه‌ی دوم می‌نشیند، پس صفحه‌ی کوتاه هم جا کم نمی‌آورد.
func offer_card(state: MatchState, player: String) -> void:
	if VictoryCard.possible(state):
		_second_button("CardButton", "VICTORYCARD_BUTTON", _open_card.bind(state, player))


## پس از «پیروزی ماندگار» جای کارت پیروزی، پوسترش می‌آید.
func offer_poster(entry: Dictionary, player: String, tier: int) -> void:
	_second_button("PosterButton", "LEGEND_POSTER_BUTTON", func() -> void: _open_picture(func() -> PictureCard: return LegendPoster.make(entry, player, tier)))


## «بازپخش» همین نبرد.
func offer_replay(on_watch: Callable) -> void:
	_second_button("ReplayButton", "REPLAY_BUTTON", on_watch)


## دکمه‌ای کنار دکمه‌ی دوم.
func _second_button(id: String, key: String, action: Callable) -> void:
	var row: HBoxContainer = _menu.get_parent() as HBoxContainer
	if row == null:
		row = HBoxContainer.new()
		row.name = "SecondRow"
		row.add_theme_constant_override("separation", 14)
		_menu.add_sibling(row)
		_menu.reparent(row, false)
		_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b: Button = Button.new()
	b.name = id
	b.text = key
	b.custom_minimum_size = _menu.custom_minimum_size
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	UiMotion.add_press_bounce(b)
	row.add_child(b)
	UiMotion.play_intro([b])


func _open_card(state: MatchState, player: String) -> void:
	_open_picture(func() -> PictureCard: return VictoryCard.make(state, player))


func _open_picture(make: Callable) -> void:
	if is_instance_valid(_card):
		return
	Sfx.play("select")
	_card = make.call()
	_card.z_index = 20 # روی کاغذرنگی و جرقه‌ها
	add_child(_card)


## برگشت گوشی اول کارت را می‌بندد؛ true یعنی چیزی بسته شد.
func close_card() -> bool:
	if not is_instance_valid(_card) or _card.is_queued_for_deletion():
		return false
	_card.close()
	return true


## پس از باخت با دسته‌ی شروع: جای نکته‌ی تصادفی، دسته‌ی بهتری از کارت‌های خود بازیکن پیشنهاد می‌شود.
func offer_deck(on_accept: Callable) -> void:
	_tip_text.text = tr("RESULT_DECK_TEXT")
	var b: Button = Button.new()
	b.name = "DeckButton"
	b.text = tr("RESULT_DECK_BUTTON")
	b.custom_minimum_size = Vector2(0, 84)
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(func() -> void:
		b.disabled = true
		on_accept.call())
	UiMotion.add_press_bounce(b)
	_tip_text.add_sibling(b)
	_tip.show()


## قوی‌ترین کارت روی زمین بازیکن player؛ null اگر کارتی نباشد.
static func battle_hero(state: MatchState, player: int = 0) -> CardInstance:
	var best: CardInstance = null
	for loc: LocationState in state.locations:
		for c: CardInstance in loc.cards[player]:
			if not c.is_hidden(state.turn) and (best == null or c.power() > best.power()):
				best = c
	return best


## پشت نتیجه‌ی پیروزی، نقاشی بزرگ «پهلوان نبرد» با نامش آرام جلو می‌آید.
func _show_hero(state: MatchState) -> void:
	var hero: CardInstance = battle_hero(state)
	if hero == null or size.y < TALL_SCREEN: # روی صفحه‌ی کوتاه جا برای چهره نیست و عنوان رویش می‌افتد
		return
	var art: Texture2D = CardLook.art_for(hero.def_id, "_fg")
	if art == null:
		return
	_hero = CinemaLayer.make(self, art, 1.0, Vector2(0.5, HERO_CENTER), HERO_WIDTH)
	_hero.name = "Hero"
	_hero.fx("fade_bottom", 1.0)
	_hero.fx("grade", HERO_GRADE)
	move_child(_hero, _burst.get_index() + 1)
	var place: Callable = func(zoom: float) -> void: _hero.frame(size, Vector2.ZERO, zoom, 0.0)
	resized.connect(place.bind(1.0))
	place.call(1.0)
	_hero.modulate.a = 0.0
	var t: Tween = _hero.create_tween().set_parallel()
	t.tween_property(_hero, "modulate:a", 1.0, 0.6).set_delay(SLAM_SECONDS)
	if not SettingsStore.light():
		t.tween_method(place, 1.12, 1.0, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tall_spacer.size_flags_stretch_ratio = HERO_TOP_RATIO # همه‌ی جای خالی بالا می‌رود: چهره بالای عنوان
	var line: Label = Label.new()
	line.name = "HeroLine"
	line.theme_type_variation = &"AccentLabel"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size", 38)
	line.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.12, 0.95)) # روی نقاشی شلوغ هم خوانا
	line.add_theme_constant_override("outline_size", 12)
	line.text = tr("RESULT_HERO_FMT") % [(state.db.cards[hero.def_id] as CardDef).name_fa, Fa.digits(hero.power())]
	_reason.add_sibling(line)


## بالای شکست، نقاشی پهلوانِ نشسته: کودکی برایش آب آورده؛ یعنی هنوز تمام نشده.
func _show_defeat() -> void:
	if size.y < TALL_SCREEN:
		return
	_hero = CinemaLayer.make(self, DEFEAT, 1.0, Vector2(0.5, 0.0), 1.0)
	_hero.name = "Defeat"
	_hero.fx("fade_bottom", 1.0)
	_hero.fx("grade", DEFEAT_GRADE)
	move_child(_hero, _burst.get_index() + 1)
	# نتیجه‌ی آنلاین سطرهای بیشتری دارد و عنوان بالاتر می‌رود؛ نقاشی هم با آن بالا می‌رود تا چهره‌ها پیدا بمانند.
	var place: Callable = func() -> void:
		var title_top: float = _title.global_position.y - global_position.y
		_hero.position = Vector2((size.x - _hero.size.x) * 0.5, minf(title_top - DEFEAT_FACES, 0.0))
	resized.connect(place)
	(_title.get_parent() as Container).sort_children.connect(place)
	place.call()
	_hero.modulate.a = 0.0
	_hero.create_tween().tween_property(_hero, "modulate:a", 1.0, 0.8).set_delay(SLAM_SECONDS)
	_tall_spacer.size_flags_stretch_ratio = HERO_TOP_RATIO


## امتیاز لیگ پس از نبرد آنلاین، با مدال رده؛ رده‌ی تازه جشن گرفته می‌شود.
func show_rating(before: int, after: int) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "RatingRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var rank: Dictionary = League.RANKS[League.index_of(after)]
	var medal: TextureRect = TextureRect.new()
	medal.texture = LeagueCard.medal_art(rank["id"])
	medal.custom_minimum_size = Vector2(72, 72)
	medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(medal)
	var line: Label = Label.new()
	line.add_theme_font_size_override("font_size", 34)
	line.add_theme_color_override("font_color", WIN_ROW if after >= before else LOSS_ROW)
	line.text = tr("RESULT_RATING_FMT") % [Fa.digits(after), "+" if after >= before else "-", Fa.digits(absi(after - before))]
	row.add_child(line)
	_rows.add_sibling(row)
	UiMotion.play_intro([row])
	if League.index_of(after) > League.index_of(before):
		Juice.toast(self, tr("RESULT_LEAGUE_UP_FMT") % tr("LEAGUE_%s" % String(rank["id"]).to_upper()), WIN_ROW, 0.4)
		Juice.burst(self, medal, WIN_ROW)


## عنوان، دلیل (برای عقب‌نشینی هم‌جهت با برنده) و خلاصه‌ی سنگرها را از وضعیت پایانی می‌چیند.
func show_result(state: MatchState) -> void:
	var kind: String = outcome(state)
	_title.text = tr(TITLES[kind])
	var reason: String = tr(REASONS.get(state.end_reason, ""))
	if state.end_reason == "retreat" and kind == "win":
		reason = tr("RESULT_REASON_RETREAT_OPP")
	elif state.end_reason == "retreat":
		reason = tr("RESULT_REASON_RETREAT_ME")
	elif kind == "loss" and REASONS.has(state.end_reason):
		# «شکست با سنگرهای بیشتر» یعنی خودت بیشتر داشتی؛ برای باخت، برتری را به حریف نسبت بده.
		reason = tr(String(REASONS[state.end_reason]) + "_LOSS")
	_reason.text = reason
	_stake.text = tr("BOARD_STAKE_FMT") % Fa.digits(state.stake)
	for child: Node in _rows.get_children():
		child.queue_free()
	for i: int in state.locations.size():
		var row: Control = _make_row(state, i)
		row.set_meta("won", RulesEngine.location_power(state, i, 0) > RulesEngine.location_power(state, i, 1))
		_rows.add_child(row)
	show()
	_show_tip(kind != "win" and not _chest.visible)
	var items: Array[Control] = [_reason, _stake_pill, _rows, _tip, _again, _menu]
	UiMotion.play_intro(items)
	if kind == "win":
		_show_hero(state)
	elif kind == "loss":
		_show_defeat()
	_play_mood(kind)
	_stamp_rows()


func _stamp_rows() -> void:
	var tween: Tween = create_tween()
	tween.tween_interval(ROW_STAMP_DELAY)
	for row: Node in _rows.get_children():
		tween.tween_callback(_stamp.bind(row as Control))
		tween.tween_interval(ROW_STAMP_STEP)


func _stamp(row: Control) -> void:
	if not is_instance_valid(row):
		return
	row.pivot_offset = row.size / 2.0
	row.scale = Vector2(ROW_STAMP_SCALE, ROW_STAMP_SCALE)
	row.create_tween().tween_property(row, "scale", Vector2.ONE, ROW_STAMP_STEP).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if row.get_meta("won", false):
		Sfx.play("verdict_win", row.get_index())
		Juice.burst(self, row, WIN_ROW)
		Haptics.buzz(12)


## پرتوها رنگ نتیجه را می‌گیرند و عنوان با ضربه فرود می‌آید؛ در پیروزی کاغذرنگی طلایی می‌بارد.
func _play_mood(kind: String) -> void:
	var mood: Array = MOODS[kind]
	var mat: ShaderMaterial = _burst.material as ShaderMaterial
	mat.set_shader_parameter("burst_color", mood[0])
	mat.set_shader_parameter("rays", mood[1])
	mat.set_shader_parameter("intensity", 0.0)
	create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter("intensity", v), 0.0, 1.0, SLAM_SECONDS * 2.0)
	_title.add_theme_color_override("font_color", Color(mood[0]).lightened(0.15))
	_title.pivot_offset = _title.size / 2.0
	_title.scale = Vector2(2.6, 2.6)
	_title.modulate.a = 0.0
	var slam: Tween = create_tween().set_parallel()
	slam.tween_property(_title, "scale", Vector2.ONE, SLAM_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	slam.tween_property(_title, "modulate:a", 1.0, SLAM_SECONDS * 0.4)
	slam.chain().tween_callback(func() -> void:
		Juice.shake(self)
		Juice.flash_screen(self, mood[0], 0.18)
		Haptics.buzz(40)
		if kind == "win":
			_confetti())


func _confetti() -> void:
	if SettingsStore.light():
		return
	var rain: CPUParticles2D = CPUParticles2D.new()
	rain.amount = CONFETTI_AMOUNT
	rain.lifetime = 3.0
	rain.one_shot = true
	rain.explosiveness = 0.6
	rain.texture = Juice.spark_texture()
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(size.x * 0.5, 10.0)
	rain.direction = Vector2.DOWN
	rain.spread = 25.0
	rain.initial_velocity_min = 120.0
	rain.initial_velocity_max = 320.0
	rain.gravity = Vector2(0, 160)
	rain.angular_velocity_min = -200.0
	rain.angular_velocity_max = 200.0
	rain.scale_amount_min = 0.3
	rain.scale_amount_max = 0.7
	var colors: Gradient = Gradient.new()
	colors.set_color(0, Color(1.0, 0.85, 0.4))
	colors.set_color(1, Color(0.4, 0.9, 0.85))
	rain.color_initial_ramp = colors
	rain.z_index = 5
	add_child(rain)
	rain.position = Vector2(size.x * 0.5, -20.0)
	rain.emitting = true
	rain.finished.connect(rain.queue_free)


## اگر صندوقی افتاده (type = wood / silver / gold) پیامش با یک جهش کوچک نشان داده می‌شود؛ "" یعنی هیچ.
func show_chest(type: String) -> void:
	if not RewardArt.is_known(type):
		_chest.hide()
		return
	_show_prize(tr("RESULT_CHEST_FMT") % RewardArt.title(type) + "\n" + tr("RESULT_CHEST_GO"))
	_show_chest_art(type)


## هر چهار جای بسته پر بود: سکه می‌آید و بازیکن می‌فهمد چرا؛ لمس به خانه می‌برد تا بسته‌ها را باز کند.
func show_full_slots(coins: int) -> void:
	_show_prize(tr("RESULT_FULL_FMT") % Fa.digits(coins) + "\n" + tr("RESULT_FULL_GO"))


func _show_prize(text: String) -> void:
	_chest.text = text
	_chest.mouse_filter = Control.MOUSE_FILTER_STOP
	_chest.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if not _chest.gui_input.is_connected(_on_chest_input):
		_chest.gui_input.connect(_on_chest_input)
	_chest.show()
	_tip.hide()
	_chest.scale = Vector2(0.4, 0.4)
	_chest.create_tween().tween_property(_chest, "scale", Vector2.ONE, 0.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.4)


func _on_chest_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not event.pressed) \
		or (event is InputEventScreenTouch and not event.pressed)
	if tap:
		chest_pressed.emit()


## صندوق شیدری آماده‌ی باز شدن بالای پیام صندوق.
func _show_chest_art(type: String) -> void:
	var art: RewardArt = _chest.get_node_or_null("Art") as RewardArt
	if art == null:
		art = RewardArt.make(CHEST_ART_SIZE)
		art.name = "Art"
		_chest.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_chest.custom_minimum_size.y = CHEST_ART_SIZE.y + CHEST_TEXT_ROOM # دو سطر: نام صندوق و «بزن»
		_chest.add_child(art)
		_chest.resized.connect(func() -> void: art.position = Vector2((_chest.size.x - CHEST_ART_SIZE.x) / 2.0, 0.0))
	art.show_reward(type, "ready")


## ردیف هر سنگر: کاشی کوچک منظره‌ی سنگر و «نام: تو N، حریف M» به رنگ برنده.
## قدرت یک طرف در سنگر: عنوان کوچک و عدد درون قرص رنگی؛ طرف بازنده تیره‌تر.
func _power_gem(caption: String, power: int, color: Color, leading: bool) -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", -7)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var cap: Label = Label.new()
	cap.text = caption
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_font_size_override("font_size", 22)
	cap.add_theme_color_override("font_color", GEM_CAPTION)
	var gem: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color if leading else color.darkened(0.55)
	style.border_color = Color(1.0, 0.95, 0.8) if leading else color.darkened(0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 8
	style.content_margin_right = 8
	gem.add_theme_stylebox_override("panel", style)
	gem.custom_minimum_size = GEM_SIZE
	var num: Label = Label.new()
	num.text = Fa.digits(power)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.add_theme_font_size_override("font_size", 30)
	num.add_theme_color_override("font_color", Color.WHITE if leading else GEM_CAPTION)
	gem.add_child(num)
	box.add_child(cap)
	box.add_child(gem)
	return box


func _make_row(state: MatchState, loc: int) -> Control:
	var revealed: bool = state.locations[loc].revealed
	var def_id: String = state.locations[loc].def_id
	var loc_name: String = (state.db.locations[def_id] as LocationDef).name_fa if revealed else tr("COMMON_HIDDEN_NAME")
	var mine: int = RulesEngine.location_power(state, loc, 0)
	var theirs: int = RulesEngine.location_power(state, loc, 1)
	var color: Color = Color.WHITE if mine == theirs else (WIN_ROW if mine > theirs else LOSS_ROW)
	var row: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(color.darkened(0.75), 0.55)
	style.border_color = Color(color, 0.6)
	style.border_width_bottom = 2
	style.set_corner_radius_all(16)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	row.add_theme_stylebox_override("panel", style)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	var tile: ColorRect = ColorRect.new()
	tile.custom_minimum_size = ROW_TILE
	tile.material = LocationLook.tile_material(def_id if revealed else "")
	(tile.material as ShaderMaterial).set_shader_parameter("tile_size", ROW_TILE)
	(tile.material as ShaderMaterial).set_shader_parameter("margin", 0.0)
	(tile.material as ShaderMaterial).set_shader_parameter("gems", false)
	(tile.material as ShaderMaterial).set_shader_parameter("lead", signf(mine - theirs))
	var label: Label = Label.new()
	label.theme_type_variation = &"ValueLabel"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = loc_name
	label.add_theme_color_override("font_color", color)
	line.add_child(tile)
	line.add_child(label)
	line.add_child(_power_gem(tr("RESULT_YOU"), mine, ME_GEM, mine >= theirs))
	line.add_child(_power_gem(tr("RESULT_OPP"), theirs, OPP_GEM, theirs >= mine))
	row.add_child(line)
	return row
