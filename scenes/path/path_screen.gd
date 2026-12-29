class_name PathScreen
extends SubScreen
## «راه هفت‌خوان»: جایزه‌های ماهانه؛ هفت خوان، هر کدام یک نقاشی و سه جایزه که با بازی کردن باز می‌شوند.

const PATH: String = "res://scenes/path/path_screen.tscn"
const PLACES: Array[String] = ["gilan_forest", "kavir_lut", "persian_gulf", "arg_bam", "tange_pars", "white_div_cave", "damavand"]
const HEADER_HEIGHT: float = 150.0
const LOCKED: Color = Color(0.5, 0.52, 0.64)
const TRACK: Color = Color(0.06, 0.07, 0.18, 0.95)
const FILL: Color = Color(0.98, 0.76, 0.3)

var save: SaveData
var save_path: String = ""
var now: int = -1
var tiles: Array[PanelContainer] = []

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
	var month: int = int(_state()["month"]) % 12 + 1
	_title.text = tr("PATH_TITLE_FMT") % tr("MONTH_%d" % month)
	_rules.text = tr("PATH_RULES_FMT") % [Fa.digits(MonthPath.WIN), Fa.digits(MonthPath.LOSS), Fa.digits(MonthPath.MISSION)]
	_build()
	UiMotion.play_intro([_title, _status, _rules, _scroll, _back])
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree():
		_show_current()


func _now() -> int:
	return now if now >= 0 else GameClock.now()


func _state() -> Dictionary:
	return MonthPath.state(save.missions, save.player, _now())


static func subtitle(s: Dictionary) -> String:
	if MonthPath.ready_count(s) > 0:
		return TranslationServer.translate("PATH_READY_FMT") % Fa.digits(MonthPath.ready_count(s))
	if MonthPath.to_next(s) == 0:
		return TranslationServer.translate("PATH_DONE")
	return TranslationServer.translate("PATH_NEXT_FMT") % Fa.digits(MonthPath.to_next(s))


func _build() -> void:
	for c: Node in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	tiles.clear()
	var s: Dictionary = _state()
	_status.text = "%s\n%s" % [subtitle(s), tr("PATH_DAYS_FMT") % Fa.digits(MonthPath.days_left(_now()))]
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
	return panel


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
		var tap: Button = Button.new()
		tap.name = "Take"
		tap.flat = true
		tap.focus_mode = Control.FOCUS_NONE
		for box: String in ["normal", "hover", "pressed"]:
			tap.add_theme_stylebox_override(box, StyleBoxEmpty.new())
		tap.pressed.connect(take.bind(step))
		tile.add_child(tap)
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
	@warning_ignore("integer_division")
	var khan: Control = _list.get_child(step / MonthPath.PER_KHAN)
	_scroll.scroll_vertical = int(khan.position.y)


func _bar_style(color: Color) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(11)
	return b
