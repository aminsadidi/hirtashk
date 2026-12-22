class_name SkipPopup
extends Control
## پنجره‌ی جایزه‌ی در حال باز شدن: محتوا، زمان مانده و باز کردن فوری با جم. خانه و صفحه‌ی جایزه‌ها از همین استفاده می‌کنند.

signal accepted(slot: int)
signal shop_wanted

const ART: Vector2 = Vector2(210, 230)
const TEAL: Color = Color(0.4, 0.9, 0.8)
const GREY: Color = Color(0.78, 0.8, 0.9)

var slot: int = -1
var profile: Profile
var clock: Callable  # بدون ورودی؛ ثانیه‌ی یونیکس
var can_shop: bool = false
var _no_gems: bool = false
var _art: RewardArt
var _title: Label
var _contents: Label
var _time: Label
var _button: Button
var _note: Label


func _init() -> void:
	name = "SkipPopup"
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.03, 0.1, 0.78)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			hide())
	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_art = RewardArt.make(ART)
	_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_art)
	_title = _label("SkipTitle", 42, box)
	_contents = _label("SkipContents", 26, box)
	_time = _label("SkipTime", 34, box)
	_time.add_theme_color_override("font_color", TEAL)
	_button = Button.new()
	_button.name = "SkipButton"
	_button.custom_minimum_size = Vector2(0, 96)
	_button.theme_type_variation = &"PrimaryButton"
	_button.add_theme_font_size_override("font_size", 36)
	_button.icon = RewardTile.GEM
	_button.expand_icon = true
	_button.add_theme_constant_override("icon_max_width", 44)
	_button.pressed.connect(_on_button)
	UiMotion.add_press_bounce(_button)
	box.add_child(_button)
	_note = _label("SkipNote", 24, box)
	_note.add_theme_color_override("font_color", GREY)
	var close: Button = Button.new()
	close.name = "SkipClose"
	close.text = "SKIP_WAIT"
	close.custom_minimum_size = Vector2(0, 72)
	close.pressed.connect(hide)
	UiMotion.add_press_bounce(close)
	box.add_child(close)
	var timer: Timer = Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(refresh)
	add_child(timer)


func open(p_profile: Profile, p_slot: int) -> void:
	profile = p_profile
	slot = p_slot
	show()
	refresh()
	UiMotion.play_intro([_art])


## هر ثانیه: زمان و قیمت همراه شمارش کم می‌شوند؛ اگر خودش آماده شد پنجره بسته می‌شود.
func refresh() -> void:
	if not visible:
		return
	var t: int = clock.call()
	if profile.chests.status(slot, t) != "unlocking":
		hide()
		return
	var type: String = profile.chests.slots[slot]["type"]
	var left: int = profile.chests.seconds_left(slot, t)
	var price: int = GemSkip.cost(profile, slot, t)
	_art.show_reward(type, "ready")
	_title.text = RewardArt.title(type)
	_title.add_theme_color_override("font_color", RewardArt.color_of(type))
	_contents.text = RewardArt.contents(type)
	_time.text = tr("HOME_CHEST_LEFT_FMT") % _clock_text(left)
	_no_gems = profile.gems < price
	_button.disabled = _no_gems and not can_shop
	if _no_gems:
		_button.text = tr("SKIP_BUY_GEMS") if can_shop else tr("SKIP_ALL_FMT") % Fa.digits(price)
		_note.text = tr("SKIP_NEED_FMT") % [Fa.digits(price), Fa.digits(profile.gems)]
	else:
		_button.text = tr("SKIP_ALL_FMT") % Fa.digits(price)
		_note.text = tr("SKIP_HAVE_FMT") % Fa.digits(profile.gems)
	if GemSkip.used_today(profile, t) > 0:
		_note.text += "\n" + tr("SKIP_RESET_FMT") % _clock_text(DayClock.seconds_left(t))
	else:
		_note.text += "\n" + tr("SKIP_DOUBLES")
	if not GameClock.confirmed and OS.has_feature("android"): # گوشی خاموش و روشن شده و هنوز ساعت اینترنت نرسیده
		_note.text += "\n" + tr("CLOCK_NEEDS_NET")


func _on_button() -> void:
	if _no_gems:
		hide()
		shop_wanted.emit()
		return
	hide()
	accepted.emit(slot)


static func _clock_text(seconds: int) -> String:
	@warning_ignore("integer_division")
	return Fa.digits("%02d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60])


static func _label(label_name: String, font_size: int, parent: Node) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label
