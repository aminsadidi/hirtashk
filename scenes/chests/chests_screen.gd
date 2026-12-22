extends SubScreen
## «صندوق‌ها»: چهار جایگاه با شمارش معکوس، شروع باز کردن و نمایش جایزه.

## نوار پیشرفت باز شدن صندوق.
const BAR_TRACK: Color = Color(1, 1, 1, 0.1)
const BAR_FILL: Color = Color(0.25, 0.8, 0.7)
const BOARD_CARD: PackedScene = preload("res://scenes/board/board_card.tscn")
const CARD_THEME: Theme = preload("res://assets/theme/board_theme.tres")
const REWARD_CARD_SCALE: float = 1.3
const REWARD_ROW: float = 590.0
const OPEN_SECONDS: float = 0.6
## صندوق هر ردیف (نسبت همان ۱٫۲ شیدر).
const ROW_CHEST: Vector2 = Vector2(124, 104)
const OPEN_BUTTON_WIDTH: float = 180.0
## لرزش و نور درزها پیش از باز شدن، با چند تپش لرزش (و ویبره) فزاینده.
const CHARGE_SECONDS: float = 1.1
const CHARGE_BEATS: int = 3
const COINS_SFX_DELAY: float = 0.55
## کارت از دهانه‌ی صندوق (بالاتر) پایین می‌آید.
const REWARD_RISE: float = 70.0
const REVEAL_GAP: float = 0.05
const RARITY_ORDER: Array[String] = ["common", "rare", "epic", "legendary"]
## مکث پشت‌ورو پیش از رو شدن و رنگ جلوه‌ی هر کمیابی، به همان ترتیب.
const REVEAL_HANG: Array[float] = [0.08, 0.18, 0.4, 0.65]
const RARITY_FX: Array[Color] = [Color(0.95, 0.72, 0.55), Color(0.55, 0.82, 1.0), Color(0.78, 0.52, 1.0), Color(1.0, 0.72, 0.25)]
const TAG_GOLD: Color = Color(1.0, 0.8, 0.36)
const TAG_NEW: Color = Color(0.4, 0.9, 0.8)
const TAG_EDGE: Color = Color(0.08, 0.06, 0.16)

## پیشرفت بازیکن و مسیر ذخیره؛ now (ثانیه‌ی یونیکس) برای تست است و اگر منفی باشد ساعت سیستم خوانده می‌شود.
var save: SaveData
var save_path: String = ""
var now: int = -1
var rows: Array[Dictionary] = []  # هر جایگاه: {"type": Label, "state": Label, "button": Button, "art": ColorRect, "bar": ProgressBar, "panel": PanelContainer}
var last_rewards: Dictionary = {}
var _db: ContentDb
var _skip: SkipPopup
var _big_chest: RewardArt
var _opened_type: String = ""
var _card_scale: float = REWARD_CARD_SCALE
var _reward_cards: HBoxContainer
## انیمیشن‌های جایزه که ساخته شده‌اند ولی تا پایان قفلیِ ساخت کارت‌ها و شیدرها (چند فریم) متوقف‌اند.
var _held_tweens: Array[Tween] = []
## کامپایل شیدر کارت در گوشی یک بار و روی فریمِ باز کردن اتفاق می‌افتاد؛ حالا زود و نامحسوس.
static var _card_shader_warm: bool = false

@onready var _slots: VBoxContainer = %Slots
@onready var _back: Button = %BackButton
@onready var _overlay: Control = %Overlay
@onready var _panel: PanelContainer = %Panel
@onready var _lines: VBoxContainer = %Lines
@onready var _close: Button = %CloseButton


func _ready() -> void:
	_db = PlayerData.content()
	if save == null:
		save = PlayerData.load(save_path)
	_build_rows()
	_back.pressed.connect(go_back)
	_close.pressed.connect(_overlay.hide)
	for b: Button in [_back, _close]:
		UiMotion.add_press_bounce(b)
	_skip = SkipPopup.new()
	_skip.clock = _now
	add_child(_skip)
	_skip.accepted.connect(_on_skip)
	var timer: Timer = Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_refresh)
	add_child(timer)
	_refresh()
	UiMotion.play_intro([%Title, _slots, _back])
	_warm_card_shader()


## یک کارت تقریباً نامرئی چند فریم کشیده می‌شود تا شیدر چهره‌ی کارت (سنگین‌ترین شیدر بازی) پیش از اولین باز کردن کامپایل شود.
func _warm_card_shader() -> void:
	if _card_shader_warm or _db.cards.is_empty():
		return
	_card_shader_warm = true
	var def: CardDef = _db.cards[_db.cards.keys()[0]]
	var card: BoardCard = BOARD_CARD.instantiate()
	card.theme = CARD_THEME
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.modulate.a = 0.02
	add_child(card)
	card.card_info = {"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power, "text_fa": def.text_fa, "rarity": def.rarity, "def": def}
	card.show_info()
	card.can_be_interacted_with = false
	get_tree().create_timer(0.5).timeout.connect(card.queue_free)


func _now() -> int:
	return now if now >= 0 else GameClock.now()


func _build_rows() -> void:
	for i: int in ChestSlots.SIZE:
		var panel: PanelContainer = PanelContainer.new()
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var type_label: Label = Label.new()
		type_label.add_theme_font_size_override("font_size", 36)
		var state_label: Label = Label.new()
		state_label.add_theme_font_size_override("font_size", 26)
		state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var bar: ProgressBar = ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 18)
		bar.max_value = 1.0
		bar.add_theme_stylebox_override("background", _bar_style(BAR_TRACK))
		bar.add_theme_stylebox_override("fill", _bar_style(BAR_FILL))
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(OPEN_BUTTON_WIDTH, 84)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER # نه کشیده تا بلندی ردیف
		button.add_theme_font_size_override("font_size", 34)
		button.add_theme_font_override("font", get_theme_default_font())
		button.pressed.connect(_on_slot.bind(i))
		UiMotion.add_press_bounce(button)
		var art: RewardArt = RewardArt.make(ROW_CHEST)
		info.add_child(type_label)
		info.add_child(state_label)
		info.add_child(bar)
		line.add_child(art)
		line.add_child(info)
		line.add_child(button)
		panel.add_child(line)
		_slots.add_child(panel)
		rows.append({"type": type_label, "state": state_label, "button": button, "art": art, "bar": bar, "panel": panel})


static func _bar_style(color: Color) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = color
	st.set_corner_radius_all(9)
	return st


## مثل «۰۲:۳۴:۱۰» با رقم فارسی.
static func format_time(seconds: int) -> String:
	@warning_ignore("integer_division")
	return Fa.digits("%02d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60])


func _refresh() -> void:
	var t: int = _now()
	var chests: ChestSlots = save.player.chests
	var busy: bool = false
	for i: int in ChestSlots.SIZE:
		busy = busy or chests.status(i, t) == "unlocking"
	for i: int in ChestSlots.SIZE:
		_refresh_row(i, chests, t, busy)
	# برچسب‌های چندخطی یک لحظه پیش از شکستن خط پهن می‌شوند و قاب ردیف را پهن‌تر از ستون نگه می‌داشتند
	_slots.queue_sort()


func _refresh_row(i: int, chests: ChestSlots, t: int, busy: bool) -> void:
	var row: Dictionary = rows[i]
	var type_label: Label = row["type"]
	var state_label: Label = row["state"]
	var button: Button = row["button"]
	var status: String = chests.status(i, t)
	button.visible = status != "empty"
	var bar: ProgressBar = row["bar"]
	bar.visible = status == "unlocking"
	if bar.visible:
		var total: int = int(ChestSlots.UNLOCK_SECONDS[chests.slots[i]["type"]])
		bar.value = clampf(1.0 - float(chests.seconds_left(i, t)) / float(total), 0.04, 1.0)
	UiMotion.nudge(button, status == "ready")
	ReadyFrame.apply(row["panel"], status == "ready")
	(row["art"] as RewardArt).show_reward(chests.slots[i].get("type", "") if status != "empty" else "", status)
	if status == "empty":
		type_label.text = tr("CHESTS_EMPTY")
		type_label.remove_theme_color_override("font_color")
		state_label.text = tr("CHESTS_EMPTY_HINT")
		return
	var type: String = chests.slots[i]["type"]
	type_label.text = tr("CHESTS_NAME_FMT") % RewardArt.title(type)
	type_label.add_theme_color_override("font_color", RewardArt.color_of(type))
	match status:
		"locked":
			state_label.text = tr("CHESTS_WAITING") if busy else RewardArt.contents(type)
			button.text = tr("CHESTS_START_OPEN")
			button.disabled = busy
		"unlocking":
			state_label.text = tr("CHESTS_OPENING_FMT") % format_time(chests.seconds_left(i, t))
			button.text = tr("SKIP_SHORT")
			button.disabled = false
		_:
			state_label.text = tr("CHESTS_READY")
			button.text = tr("CHESTS_OPEN")
			button.disabled = false
	button.theme_type_variation = &"PrimaryButton" if status == "ready" else &""
	button.visible = not button.disabled # دکمه‌ی خاکستری بی‌کار شکسته به نظر می‌آمد؛ زمان و نوار کافی است


func _on_slot(i: int) -> void:
	var t: int = _now()
	var chests: ChestSlots = save.player.chests
	match chests.status(i, t):
		"unlocking":
			if GemSkip.sync_day(save.player, t):
				PlayerData.save(save, save_path)
			_skip.open(save.player, i)
			return
		"locked":
			chests.start_unlock(i, t)
			Sfx.play("select")
			# «بازگشایی» فقط شمارش معکوس را شروع می‌کند؛ بدون این پیام فقط صدای دکمه شنیده می‌شد و بازیکن فکر می‌کرد صندوق خراب است
			Juice.toast(self, tr("CHESTS_OPENING_FMT") % format_time(chests.seconds_left(i, t)), RewardArt.color_of(chests.slots[i]["type"]))
		"ready":
			_opened_type = chests.slots[i]["type"]
			last_rewards = Profile.open_ready(save.player, i, t)
			PlayerData.save(save, save_path) # پیش از ساختن انیمیشن، تا وقفه‌ی نوشتن فایل از زمان آن کم نکند
			_refresh()
			_show_rewards()
			return
	PlayerData.save(save, save_path)
	_refresh()


## جم داده شد: همان‌جا باز می‌شود.
func _on_skip(i: int) -> void:
	if GemSkip.apply(save.player, i, _now()) != "":
		return
	_on_slot(i)


func _show_rewards() -> void:
	_play_chest_open()
	for child: Node in _lines.get_children():
		child.free()
	var items: Array[Control] = []
	if int(last_rewards["coins"]) > 0: # کیسه فقط سکه دارد و بسته فقط کارت
		items.append(WalletPill.wrap(_line(tr("CHESTS_COINS_FMT") % Fa.digits(last_rewards["coins"]), Color(1, 0.85, 0.35))))
	if int(last_rewards["gems"]) > 0:
		items.append(WalletPill.wrap(_line(tr("CHESTS_GEMS_FMT") % Fa.digits(last_rewards["gems"]), RewardTile.GEM_COLOR), RewardTile.gem()))
	_overlay.show()
	UiMotion.play_intro([_panel])
	UiMotion.play_intro(items)
	_show_reward_cards()
	_release_held_tweens()


## بالای پنجره‌ی جایزه صندوق بزرگ اول می‌لرزد و نور از درزهایش بیرون می‌زند، بعد درش با انفجار نور باز می‌شود.
func _play_chest_open() -> void:
	if _big_chest == null:
		_big_chest = RewardArt.make(Vector2(300, 260))
		_big_chest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_lines.get_parent().add_child(_big_chest)
		_lines.get_parent().move_child(_big_chest, 1)
		_reward_cards = HBoxContainer.new()
		_reward_cards.alignment = BoxContainer.ALIGNMENT_CENTER
		_reward_cards.add_theme_constant_override("separation", 14)
		_reward_cards.custom_minimum_size = Vector2(0, 140.0 * REWARD_CARD_SCALE + 10.0)
		_reward_cards.layout_direction = Control.LAYOUT_DIRECTION_LTR
		_lines.get_parent().add_child(_reward_cards)
		_lines.get_parent().move_child(_reward_cards, 2)
	_big_chest.show_reward(_opened_type, "ready", int(last_rewards["gems"]) > 0)
	_big_chest.opening = 0.0
	_big_chest.charge = 0.0
	var tween: Tween = _hold(create_tween())
	tween.tween_method(func(v: float) -> void: _big_chest.charge = v, 0.0, 1.0, CHARGE_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# تپش‌های لرزش که هر بار قوی‌تر می‌شوند
	for i: int in CHARGE_BEATS:
		var at: float = CHARGE_SECONDS * float(i + 1) / float(CHARGE_BEATS + 1)
		tween.parallel().tween_callback(_charge_beat.bind(i)).set_delay(at)
	tween.tween_method(func(v: float) -> void: _big_chest.opening = v, 0.0, 1.0, OPEN_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_callback(func() -> void:
		Sfx.play("chest_open")
		if int(last_rewards["coins"]) > 0:
			get_tree().create_timer(COINS_SFX_DELAY).timeout.connect(Sfx.play.bind("coins"))
		elif int(last_rewards.get("gems", 0)) > 0:
			get_tree().create_timer(COINS_SFX_DELAY).timeout.connect(Sfx.play.bind("gem"))
		Juice.burst(self, _big_chest, RewardArt.color_of(_opened_type))
		Juice.flash_screen(self, Juice.FLASH_COLOR, 0.22)
		Juice.shake(_panel)
		Haptics.buzz(45)).set_delay(OPEN_SECONDS * 0.25)


## Tween زمان را با delta فریم جلو می‌برد؛ ساختن کارت‌ها و کامپایل شیدر در گوشی چند صد میلی‌ثانیه طول می‌کشد و
## باعث می‌شد لرزش و باز شدن (۱٫۷ ثانیه) یکجا پریده و فقط صدا شنیده شود. پس تا دو فریم پس از ساخت متوقف می‌مانند.
func _hold(tween: Tween) -> Tween:
	tween.pause()
	_held_tweens.append(tween)
	return tween


func _release_held_tweens() -> void:
	var tweens: Array[Tween] = _held_tweens
	_held_tweens = []
	var tree: SceneTree = get_tree()
	# بدون await: اگر صفحه در این دو فریم بسته شود خطای «نمونه‌ی از بین رفته» نمی‌دهد
	tree.process_frame.connect(func() -> void:
		tree.process_frame.connect(func() -> void:
			for tween: Tween in tweens:
				if tween.is_valid():
					tween.play(), CONNECT_ONE_SHOT), CONNECT_ONE_SHOT)


func _charge_beat(i: int) -> void:
	Sfx.play("chest_shake", i)
	Haptics.buzz(8 + 7 * i)


## ترتیب رو شدن: از معمولی به افسانه‌ای، تا بهترین کارت آخر بیاید (هم‌رده‌ها به ترتیب جایزه).
static func reveal_order(cards: Array, db: ContentDb) -> Array:
	var order: Array = []
	for rank: int in RARITY_ORDER.size():
		for c: Dictionary in cards:
			var rarity: String = (db.cards[c["id"]] as CardDef).rarity
			if RARITY_ORDER.find(rarity) == rank or (rank == 0 and RARITY_ORDER.find(rarity) < 0):
				order.append(c)
	return order


## کارت‌های جایزه از دهانه‌ی صندوق بیرون می‌پرند، پشت‌ورو مکث می‌کنند (کمیاب‌تر = مکث و لرزش بیشتر) و برمی‌گردند.
func _show_reward_cards() -> void:
	for child: Node in _reward_cards.get_children():
		child.queue_free()
	var cards: Array = last_rewards["cards"]
	_reward_cards.visible = not cards.is_empty()
	_card_scale = minf(REWARD_CARD_SCALE, (REWARD_ROW - 14.0 * (cards.size() - 1)) / (100.0 * maxi(cards.size(), 1)))
	var delay: float = CHARGE_SECONDS + OPEN_SECONDS * 0.4
	for c: Dictionary in reveal_order(last_rewards["cards"], _db):
		var def: CardDef = _db.cards[c["id"]]
		var rank: int = maxi(RARITY_ORDER.find(def.rarity), 0)
		var holder: Control = Control.new()
		holder.custom_minimum_size = Vector2(100, 140) * _card_scale
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_reward_cards.add_child(holder)
		var card: BoardCard = BOARD_CARD.instantiate()
		card.theme = CARD_THEME
		holder.add_child(card)
		card.card_info = {"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power, "text_fa": def.text_fa, "rarity": def.rarity, "def": def}
		card.show_info()
		card.can_be_interacted_with = false
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.size = Vector2(100, 140)
		card.pivot_offset = card.size / 2.0
		card.scale = Vector2.ONE * _card_scale * 0.4
		card.position = Vector2(0, -REWARD_RISE)
		card.modulate.a = 0.0
		card.show_front = false
		var t: Tween = _hold(card.create_tween())
		t.tween_interval(delay)
		t.tween_property(card, "modulate:a", 1.0, 0.1)
		t.parallel().tween_property(card, "scale", Vector2.ONE * _card_scale, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(card, "position", Vector2.ZERO, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var hang: float = REVEAL_HANG[rank]
		if rank >= 2: # حماسی و افسانه‌ای پیش از رو شدن می‌لرزند
			var wobbles: int = 2 * rank
			for w: int in wobbles:
				t.tween_property(card, "rotation", deg_to_rad(4.0 if w % 2 == 0 else -4.0), hang / (wobbles + 1))
			t.tween_property(card, "rotation", 0.0, hang / (wobbles + 1))
		else:
			t.tween_interval(hang)
		t.tween_property(card, "scale:x", 0.0, 0.12)
		t.tween_callback(func() -> void: card.show_front = true)
		t.tween_property(card, "scale:x", _card_scale, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_callback(_rarity_hit.bind(holder, card, rank))
		t.tween_callback(_add_card_tags.bind(holder, int(c["copies"]), bool(c["new"])))
		delay += 0.28 + hang + 0.3 + REVEAL_GAP


## ضربه‌ی رو شدن کارت به رنگ کمیابی‌اش؛ هرچه کمیاب‌تر، نور و لرزش بیشتر.
func _rarity_hit(holder: Control, card: Control, rank: int) -> void:
	var color: Color = RARITY_FX[rank]
	Sfx.play("card_reveal" if rank < 2 else "reward" if rank == 2 else "legendary")
	Juice.flash_ring(self, card)
	Juice.burst(self, card, color)
	Haptics.buzz(10 + 12 * rank)
	if rank >= 2:
		Juice.flash_screen(self, color, 0.08 * rank)
		Juice.shake(_panel)
	if rank >= 3:
		Juice.burst(self, card, Juice.GOLD_COLOR)
		holder.create_tween().tween_callback(Juice.flash_ring.bind(self, card)).set_delay(0.12)


## روی کارت برگشته: «×تعداد» طلایی پایین و نوار «جدید!» فیروزه‌ای بالا، با پرش کوچک.
func _add_card_tags(holder: Control, copies: int, is_new: bool) -> void:
	var tags: Array[Control] = [_tag("×" + Fa.digits(copies), TAG_GOLD, holder, 1.0)]
	if is_new:
		tags.append(_tag(tr("CHESTS_NEW"), TAG_NEW, holder, 0.0))
	for tag: Control in tags:
		tag.pivot_offset = tag.size / 2.0
		tag.scale = Vector2.ZERO
		tag.create_tween().tween_property(tag, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## برچسب گرد وسط بالای کارت (edge=0) یا روی لبه‌ی پایینش (edge=1).
func _tag(text: String, color: Color, holder: Control, edge: float) -> Control:
	var pill: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = TAG_EDGE
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 10
	style.content_margin_right = 10
	pill.add_theme_stylebox_override("panel", style)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", TAG_EDGE)
	pill.add_child(label)
	holder.add_child(pill)
	pill.size = pill.get_combined_minimum_size()
	# کارت از مرکزش بزرگ شده: مرکز (۵۰، ۷۰)، نیم‌قد ۷۰×مقیاس.
	var half: float = 70.0 * _card_scale
	# پایین: روی لبه‌ی کارت؛ بالا: بالای کارت تا روی ستاره‌ی هزینه نیفتد.
	var y: float = 70.0 + half - pill.size.y / 2.0 if edge > 0.5 else 70.0 - half - pill.size.y
	pill.position = Vector2(50.0 - pill.size.x / 2.0, y)
	return pill


func _line(text: String, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 42)
	l.add_theme_color_override("font_color", color)
	_lines.add_child(l)
	return l


## وقتی جایزه‌ها باز است، برگشت فقط آن را می‌بندد.
func go_back() -> void:
	if _skip.visible:
		_skip.hide()
	elif _overlay.visible:
		_overlay.hide()
	else:
		super()
