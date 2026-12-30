class_name PathScreen
extends SubScreen
## «راه هفت‌خوان»: هر ماه یک پهلوان؛ هفت خوان، هر کدام یک بخش از داستان او، سه جایزه‌ی رایگان و سه جایزه‌ی بازوبند پهلوانی (SeasonPass).

const PATH: String = "res://scenes/path/path_screen.tscn"
const PLACES: Array[String] = ["gilan_forest", "kavir_lut", "persian_gulf", "arg_bam", "tange_pars", "white_div_cave", "damavand"]
const HEADER_HEIGHT: float = 150.0
const LOCKED: Color = Color(0.5, 0.52, 0.64)
const TRACK: Color = Color(0.06, 0.07, 0.18, 0.95)
const GOLD_ROW: Color = Color(1.0, 0.8, 0.36)
## از این تعداد روز مانده به پایین، پیش از خرید گفته می‌شود که ماه رو به پایان است.
const LAST_DAYS: int = 7
const HERO_HEIGHT: float = 300.0
const SHORT_HERO: float = 210.0
const ARMBAND: Texture2D = preload("res://assets/ui/rewards/armband.webp")
const FILL: Color = Color(0.98, 0.76, 0.3)

var save: SaveData
var save_path: String = ""
var now: int = -1
var tiles: Array[PanelContainer] = []
var gold_tiles: Array[PanelContainer] = []
var store: Store
var reader: TaleReader
var buy_button: Button
var armband: TextureRect
var _season: Array = []

@onready var _list: VBoxContainer = %List
@onready var _status: Label = %StatusLabel
@onready var _rules: Label = %RulesLabel
@onready var _title: Label = %Title
@onready var _back: Button = %BackButton
@onready var _scroll: ScrollContainer = %Scroll


func _ready() -> void:
	TapScroll.pass_through(get_node("%Scroll") as ScrollContainer)
	save = PlayerData.load(save_path)
	_state()
	PlayerData.save(save, save_path) # جایزه‌های ماه پیش اگر داده شده‌اند
	_back.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back)
	if store == null:
		store = Store.new(null, save_path)
		store.now = now
	store.status_changed.connect(_on_store)
	store.prices_changed.connect(_build)
	_season = SeasonStory.parts(int(_state()["month"]))
	var month: int = int(_state()["month"]) % 12 + 1
	_title.text = tr("PATH_TITLE_FMT") % tr("MONTH_%d" % month)
	_rules.text = tr("PATH_RULES_FMT") % [Fa.digits(MonthPath.WIN), Fa.digits(MonthPath.LOSS), Fa.digits(MonthPath.MISSION)]
	_build()
	store.start()
	UiMotion.play_intro([_title, _status, _rules, _scroll, _back])
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree():
		_show_current()


func _now() -> int:
	return now if now >= 0 else GameClock.now()


func _state() -> Dictionary:
	return MonthPath.state(save.missions, save.player, _now())


static func subtitle(s: Dictionary, p: Profile) -> String:
	if SeasonPass.all_ready(p, s) > 0:
		return TranslationServer.translate("PATH_READY_FMT") % Fa.digits(SeasonPass.all_ready(p, s))
	if MonthPath.to_next(s) == 0:
		return TranslationServer.translate("PATH_DONE")
	return TranslationServer.translate("PATH_NEXT_FMT") % Fa.digits(MonthPath.to_next(s))


func _build() -> void:
	for c: Node in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	tiles.clear()
	gold_tiles.clear()
	var s: Dictionary = _state()
	_status.text = "%s\n%s" % [subtitle(s, save.player), tr("PATH_DAYS_FMT") % Fa.digits(MonthPath.days_left(_now()))]
	_list.add_child(_hero_banner(s))
	for khan: int in PLACES.size():
		_list.add_child(_khan(khan, s))


func _khan(khan: int, s: Dictionary) -> Control:
	var first: int = khan * MonthPath.PER_KHAN
	var inside: int = clampi(int(s["points"]) - first * MonthPath.STEP, 0, MonthPath.PER_KHAN * MonthPath.STEP)
	var started: bool = MonthPath.reached(s) >= first
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "Khan%d" % (khan + 1)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_header(khan, started))
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 22)
	bar.max_value = MonthPath.PER_KHAN * MonthPath.STEP
	bar.value = inside
	var track: StyleBoxFlat = _bar_style(TRACK)
	track.set_border_width_all(2)
	track.border_color = LeagueCard.TRACK_EDGE # بی این لبه، انتهای نوار در زمینه گم می‌شد
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", _bar_style(FILL))
	box.add_child(bar)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	for i: int in MonthPath.PER_KHAN:
		row.add_child(_tile(first + i, s))
	if _gold_shown(s):
		var gold: HBoxContainer = HBoxContainer.new()
		gold.name = "Gold"
		gold.add_theme_constant_override("separation", 10)
		box.add_child(gold)
		for i: int in MonthPath.PER_KHAN:
			gold.add_child(_gold_tile(first + i, s))
	box.add_child(_story_button(khan, started))
	return panel


## بازوبندی که نه خریده شده و نه در مایکت قیمت دارد، نشان داده نمی‌شود.
func _gold_shown(s: Dictionary) -> bool:
	return SeasonPass.active(save.player, int(s["month"])) or store.price_of(SeasonPass.SKU) != ""


## پهلوان ماه با نقاشی خودش، و زیرش بازوبند: پشت کارت، فرش میدان و دکمه‌ی خرید.
func _hero_banner(s: Dictionary) -> Control:
	var month: int = int(s["month"])
	var hero: String = SeasonPass.hero(month)
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "Season"
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var frame: Control = Control.new()
	var tall: float = SHORT_HERO if _short() else HERO_HEIGHT
	frame.custom_minimum_size = Vector2(0, tall)
	frame.clip_contents = true
	frame.layout_direction = Control.LAYOUT_DIRECTION_LTR
	box.add_child(frame)
	for layer: String in ["bg", "fg"]:
		var art: TextureRect = TextureRect.new()
		art.texture = CardLook.art_for(hero + "_t3", "_" + layer)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if layer == "bg" else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(art)
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		if layer == "fg": # پهلوان سمت چپ، بزرگ‌تر از قاب؛ نوشته سمت راست
			art.anchor_right = 0.56
			art.offset_top = 6.0
			art.offset_bottom = tall * 0.42
	var shade: TextureRect = TextureRect.new()
	var g: GradientTexture2D = GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.3, 0.75])
	g.gradient.colors = PackedColorArray([Color(0.03, 0.02, 0.1, 0.0), Color(0.03, 0.02, 0.1, 0.88)])
	g.width = 128
	g.height = 4
	shade.texture = g
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(shade)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var words: VBoxContainer = VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(words)
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.anchor_left = 0.48
	words.offset_right = -14.0
	var name_label: Label = StoryDialogue.label(48, StoryDialogue.GOLD)
	name_label.text = String(save.player.db.cards[hero].name_fa) if save.player.db != null else hero
	words.add_child(name_label)
	var why: Label = StoryDialogue.label(26, Color.WHITE)
	why.text = tr("SEASON_WHY_%d" % SeasonPass.month_number(month))
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(why)
	if _gold_shown(s):
		box.add_child(_pass_offer(month))
	return panel


## گوشی کوتاه: پهلوان و بازوبند کوچک‌تر می‌شوند تا دکمه‌ی خرید بی اسکرول دیده شود.
func _short() -> bool:
	return get_viewport_rect().size.y < 1400.0


func _pass_offer(month: int) -> Control:
	var number: int = SeasonPass.month_number(month)
	var whole: VBoxContainer = VBoxContainer.new()
	whole.name = "Pass"
	whole.add_theme_constant_override("separation", 8)
	armband = TextureRect.new()
	armband.name = "Armband"
	armband.texture = ARMBAND
	armband.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	armband.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	armband.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	armband.custom_minimum_size = Vector2(0, 118 if _short() else 176)
	armband.mouse_filter = Control.MOUSE_FILTER_IGNORE
	whole.add_child(armband)
	var title: Label = StoryDialogue.label(46, StoryDialogue.GOLD)
	title.text = tr("PASS_TITLE")
	whole.add_child(title)
	var about: Label = StoryDialogue.label(24, Color(1.0, 0.93, 0.78))
	about.text = tr("PASS_ABOUT_FMT") % save.player.db.cards[SeasonPass.hero(month)].name_fa
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.visible = not _short()
	whole.add_child(about)
	var row: HBoxContainer = HBoxContainer.new()
	whole.add_child(row)
	row.add_theme_constant_override("separation", 16)
	for kind: String in Looks.KINDS:
		var look: Control = LookArt.picture(Looks.of_month(kind, number), Vector2(104, 146))
		look.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(look)
	var side: VBoxContainer = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	var text: Label = StoryDialogue.label(22, Color(0.94, 0.94, 1.0))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(text)
	if SeasonPass.active(save.player, month):
		text.text = tr("PASS_ACTIVE")
		return whole
	var left: int = MonthPath.days_left(_now())
	text.text = tr("PASS_TEXT") if left > LAST_DAYS else tr("PASS_LATE_FMT") % Fa.digits(left)
	buy_button = Button.new()
	buy_button.name = "BuyPass"
	buy_button.text = store.price_of(SeasonPass.SKU)
	buy_button.theme_type_variation = &"PrimaryButton"
	buy_button.custom_minimum_size = Vector2(0, 76)
	buy_button.add_theme_font_size_override("font_size", 30)
	buy_button.disabled = store.is_busy()
	buy_button.pressed.connect(_buy)
	UiMotion.add_press_bounce(buy_button)
	side.add_child(buy_button)
	return whole


## لحظه‌ی خرید: بازوبند بزرگ می‌آید و روی جایش بسته می‌شود.
func _fasten() -> void:
	if armband == null or not is_instance_valid(armband):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree() or not is_instance_valid(armband):
		return
	Haptics.buzz(45)
	Juice.burst(self, armband, RewardTile.GOLD)
	if SettingsStore.light():
		return
	armband.pivot_offset = armband.size * 0.5
	armband.scale = Vector2.ONE * 1.7
	armband.create_tween().tween_property(armband, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _buy() -> void:
	if GameNews.is_off("shop"):
		_say("NEWS_SHOP_CLOSED")
		return
	store.buy(SeasonPass.SKU)


func _say(key: String) -> void:
	_status.text = tr(key)
	Juice.toast(self, tr(key))


func _on_store(code: String) -> void:
	save = PlayerData.load(save_path)
	match code:
		"purchasing":
			if buy_button != null and is_instance_valid(buy_button):
				buy_button.disabled = true
			return
		"success", "restored":
			_build()
			if SeasonPass.active(save.player, int(_state()["month"])):
				DayStats.add("buys")
				Sfx.play("coins")
				Juice.toast(self, tr("PASS_BOUGHT"))
				_scroll.scroll_vertical = 0
				_fasten()
		"failed", "rejected", "owned":
			_build()
			_say({"failed": "SHOP_STATUS_FAILED", "rejected": "SHOP_STATUS_REJECTED", "owned": "PASS_ACTIVE"}[code])
			Sfx.play("error")
		"cancelled":
			_build()


func _gold_tile(step: int, s: Dictionary) -> Control:
	var month: int = int(s["month"])
	var reward: Dictionary = SeasonPass.REWARDS[step]
	var status: String = SeasonPass.status(save.player, s, step)
	var chest: String = reward.get("chest", "")
	var amount: String = ""
	var picture: Control = null
	if reward.has("look"):
		amount = tr("LOOK_KIND_" + String(reward["look"]).to_upper())
		picture = LookArt.picture(Looks.of_month(reward["look"], SeasonPass.month_number(month)), Vector2(78, 78))
	elif reward.has("copies"):
		amount = tr("PASS_COPIES_FMT") % Fa.digits(SeasonPass.copies_of(month, save.player.db))
		picture = _face(SeasonPass.hero(month))
	elif chest != "":
		amount = tr("REWARD_%s" % chest.to_upper())
	else:
		amount = tr("CHESTS_COINS_FMT") % Fa.digits(reward["coins"]) if reward.has("coins") else tr("PATH_GEMS_FMT") % Fa.digits(reward["gems"])
	var title: String = tr({"claimed": "PATH_TAKEN", "ready": "PATH_TAKE", "later": "PASS_GOLD", "none": "PASS_GOLD"}[status])
	var tile: PanelContainer = RewardTile.make(title, amount, chest, {"ready": "today", "none": "later"}.get(status, status), reward.has("gems"))
	var style: StyleBoxFlat = (tile.get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
	style.bg_color = Color(0.2, 0.13, 0.05, 0.96)
	if status != "claimed":
		style.border_color = GOLD_ROW
	tile.add_theme_stylebox_override("panel", style)
	if picture != null:
		var old: Control = tile.get_child(0).get_child(1) as Control
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		picture.modulate = old.modulate
		tile.get_child(0).add_child(picture)
		tile.get_child(0).move_child(picture, 1)
		old.free()
	gold_tiles.append(tile)
	if status == "ready":
		_tappable(tile, take_gold.bind(step))
	return tile


func _face(card: String) -> TextureRect:
	var face: TextureRect = TextureRect.new()
	face.texture = CardLook.art_for(card, "_fg")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(78, 78)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return face


func take_gold(step: int) -> void:
	save = PlayerData.load(save_path)
	var fail: String = SeasonPass.claim(_state(), step, save.player)
	if fail == "no_slot":
		Sfx.play("error")
		_say("PATH_NO_SLOT")
		return
	if fail != "":
		_build()
		return
	var reward: Dictionary = SeasonPass.REWARDS[step]
	var said: String = tr("PATH_GOT_PACK")
	if reward.has("look"): # همان لحظه گذاشته می‌شود؛ عوض کردنش در فروشگاه است
		var id: String = Looks.of_month(reward["look"], SeasonPass.month_number(int(_state()["month"])))
		Looks.wear(save.player, reward["look"], id)
		LookArt.set_worn(reward["look"], id)
		said = tr("PASS_GOT_LOOK_FMT") % LookArt.title(id)
	elif reward.has("copies"):
		said = tr("PASS_GOT_COPIES_FMT") % [Fa.digits(SeasonPass.copies_of(int(_state()["month"]), save.player.db)), save.player.db.cards[SeasonPass.hero(int(_state()["month"]))].name_fa]
	elif reward.has("coins"):
		said = tr("DAILY_GOT_COINS_FMT") % Fa.digits(reward["coins"])
	elif reward.has("gems"):
		said = tr("PATH_GOT_GEMS_FMT") % Fa.digits(reward["gems"])
	if PlayerData.save(save, save_path) != OK:
		return
	Sfx.play("gem" if reward.has("gems") else "coin")
	_build()
	Juice.burst(self, gold_tiles[step], RewardTile.GOLD)
	Juice.toast(self, said)


## بخش داستان این خوان؛ با رسیدن به خوان باز می‌شود و برای همه رایگان است.
func _story_button(khan: int, started: bool) -> Button:
	var b: Button = Button.new()
	b.name = "Story"
	b.custom_minimum_size = Vector2(0, 72)
	b.add_theme_font_size_override("font_size", 28)
	b.text = tr("SEASON_READ_FMT") % _season[khan]["title"] if started else tr("SEASON_LOCKED")
	b.disabled = not started
	b.pressed.connect(read_part.bind(khan))
	UiMotion.add_press_bounce(b)
	return b


func read_part(khan: int) -> void:
	if reader != null and is_instance_valid(reader):
		return
	Sfx.play("select")
	var can_go_on: bool = khan + 1 < PLACES.size() and MonthPath.reached(_state()) >= (khan + 1) * MonthPath.PER_KHAN
	reader = TaleReader.open_chapter(self, String(save.player.db.cards[SeasonPass.hero(int(_state()["month"]))].name_fa), _season, khan, can_go_on, tr("SEASON_NEXT_HINT"))
	reader.next_wanted.connect(func() -> void:
		reader = null
		read_part(khan + 1))
	reader.finished.connect(func(_completed: bool) -> void: reader = null)


## برگشت اول داستان باز را می‌بندد.
func go_back() -> void:
	if reader != null and is_instance_valid(reader):
		reader.finish(false)
		return
	super.go_back()


func _tappable(tile: PanelContainer, action: Callable) -> void:
	var tap: Button = Button.new()
	tap.name = "Take"
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	for box: String in ["normal", "hover", "pressed"]:
		tap.add_theme_stylebox_override(box, StyleBoxEmpty.new())
	tap.pressed.connect(action)
	tile.add_child(tap)


func _header(khan: int, started: bool) -> Control:
	var frame: Control = Control.new()
	frame.custom_minimum_size = Vector2(0, HEADER_HEIGHT)
	frame.clip_contents = true
	var art: TextureRect = TextureRect.new()
	art.texture = load("%slocations/%s.jpg" % [TaleReader.ART_DIR, PLACES[khan]]) as Texture2D
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.modulate = Color(0.8, 0.78, 0.86) if started else Color(0.28, 0.27, 0.38)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_child(art)
	var title: Label = StoryDialogue.label(46, StoryDialogue.GOLD if started else LOCKED)
	title.text = tr("PATH_KHAN_%d" % (khan + 1))
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(title)
	return frame


func _tile(step: int, s: Dictionary) -> Control:
	var reward: Dictionary = MonthPath.REWARDS[step]
	var status: String = MonthPath.status(s, step)
	var chest: String = reward.get("chest", "")
	var amount: String = tr("REWARD_%s" % chest.to_upper()) if chest != "" else (
		tr("CHESTS_COINS_FMT") % Fa.digits(reward["coins"]) if reward.has("coins") else tr("PATH_GEMS_FMT") % Fa.digits(reward["gems"]))
	var title: String = {"claimed": "PATH_TAKEN", "ready": "PATH_TAKE", "later": ""}[status]
	if status == "later":
		title = tr("PATH_POINTS_FMT") % Fa.digits((step + 1) * MonthPath.STEP)
	var tile: PanelContainer = RewardTile.make(tr(title), amount, chest, {"ready": "today"}.get(status, status), reward.has("gems"))
	tiles.append(tile)
	if status == "ready":
		_tappable(tile, take.bind(step))
	return tile


func take(step: int) -> void:
	save = PlayerData.load(save_path) # شاید خریدی تازه بازیابی شده باشد
	var coins: int = save.player.collection.coins
	var gems: int = save.player.gems
	var fail: String = MonthPath.claim(_state(), step, save.player)
	if fail == "no_slot":
		Sfx.play("error")
		_status.text = tr("PATH_NO_SLOT")
		Juice.toast(self, tr("PATH_NO_SLOT")) # نوشته‌ی بالا به چشم نمی‌آمد و دکمه خراب به نظر می‌رسید
		return
	if fail != "":
		_build() # مثلاً ماه تازه شده: صفحه‌ی کهنه می‌ماند و لمس بی‌جواب به نظر می‌آمد
		return
	if PlayerData.save(save, save_path) != OK:
		return
	Sfx.play("gem" if MonthPath.REWARDS[step].has("gems") else "coin")
	_build()
	Juice.burst(self, tiles[step], RewardTile.GOLD)
	Juice.toast(self, _got(save.player.collection.coins - coins, save.player.gems - gems))


## «چه گرفتی»: سکه و زمرد همان لحظه اضافه شده‌اند، بسته به صفحه‌ی جایزه‌ها رفته است.
func _got(coins: int, gems: int) -> String:
	if coins > 0:
		return tr("DAILY_GOT_COINS_FMT") % Fa.digits(coins)
	return tr("PATH_GOT_GEMS_FMT") % Fa.digits(gems) if gems > 0 else tr("PATH_GOT_PACK")


## خوانی که بازیکن در آن است (یا اولین جایزه‌ی آماده) جلوی چشم می‌آید.
func _show_current() -> void:
	var s: Dictionary = _state()
	var step: int = mini(MonthPath.reached(s), MonthPath.REWARDS.size() - 1)
	for i: int in MonthPath.REWARDS.size():
		if MonthPath.status(s, i) == "ready":
			step = i
			break
	if step < MonthPath.PER_KHAN: # آغاز ماه: پهلوان ماه جلوی چشم می‌ماند
		return
	@warning_ignore("integer_division")
	var khan: Control = _list.get_child(1 + step / MonthPath.PER_KHAN)
	_scroll.scroll_vertical = int(khan.position.y)


func _bar_style(color: Color) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(11)
	return b
