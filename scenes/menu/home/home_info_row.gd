class_name HomeInfoRow
extends HBoxContainer
## سطر بالای خانه: دکمه‌ی مأموریت‌ها و بنر رویداد هفته (یا جشن سال).

signal missions_pressed
signal event_pressed

const HEIGHT: float = 104.0

var event_title: Label
var event_label: Label
var event_sub: Label
## رویداد یا جشنی در جریان است؟
var event_available: bool = true

var _missions_button: Button
var _missions_badge: Label
var _missions_dot: Control
var _event_panel: Control


func _init() -> void:
	name = "InfoRow"
	custom_minimum_size = Vector2(0, HEIGHT)
	add_theme_constant_override("separation", 10)
	_missions_button = Button.new()
	_missions_button.name = "MissionsButton"
	_missions_button.custom_minimum_size = Vector2(250, HEIGHT)
	_missions_button.pressed.connect(missions_pressed.emit)
	UiMotion.add_press_bounce(_missions_button)
	var inner: HBoxContainer = HBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	inner.add_child(HomeUi.render_icon("missions", 74))
	var text: VBoxContainer = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", -4)
	var title: Label = HomeUi.label(tr("HOME_MISSIONS_SHORT"), 30, HomeUi.CREAM)
	title.add_theme_font_override("font", HomeUi.TITLE_FONT)
	_missions_badge = HomeUi.label("", 26, HomeUi.TEAL)
	_missions_badge.name = "MissionsBadge"
	text.add_child(title)
	text.add_child(_missions_badge)
	inner.add_child(text)
	Plaque.attach(_missions_button, Plaque.Kind.LAPIS)
	HomeUi.button_content(_missions_button, [inner])
	inner.offset_left = 18
	inner.offset_right = -18
	inner.offset_bottom = -10
	_missions_dot = HomeUi.dot(_missions_button)
	add_child(_missions_button)
	_event_panel = Control.new()
	_event_panel.name = "EventPanel"
	_event_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Plaque.attach(_event_panel, Plaque.Kind.TRAY)
	_event_panel.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			event_pressed.emit())
	var event_text_box: VBoxContainer = VBoxContainer.new()
	event_text_box.alignment = BoxContainer.ALIGNMENT_CENTER
	event_text_box.add_theme_constant_override("separation", -9)
	event_text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	event_title = HomeUi.label("", 22, HomeUi.TEAL)
	event_label = HomeUi.label("", 30, HomeUi.GOLD)
	event_label.name = "EventLabel"
	event_label.add_theme_font_override("font", HomeUi.TITLE_FONT)
	event_sub = HomeUi.label("", 22, Color(0.86, 0.86, 0.94))
	for l: Label in [event_title, event_label, event_sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		event_text_box.add_child(l)
	_event_panel.add_child(event_text_box)
	event_text_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_event_panel)


func show_missions(done: int, has_news: bool) -> void:
	_missions_badge.text = "%s/%s" % [Fa.digits(done), Fa.digits(Missions.COUNT)]
	_missions_dot.visible = has_news


## جشن سال جای رویداد هفته را می‌گیرد (جایزه‌ی سنگر هفته سر جایش هست).
func show_event(t: int, db: ContentDb) -> void:
	var feast: Dictionary = Festival.today(t)
	if not feast.is_empty():
		event_available = true
		event_title.text = tr("FESTIVAL_LEFT_FMT") % Fa.digits(feast["left"])
		event_label.text = tr("FESTIVAL_" + String(feast["id"]).to_upper())
		event_sub.text = tr("FESTIVAL_TAP")
	elif not Occasion.today(t).is_empty():
		var day: Dictionary = Occasion.today(t)
		event_available = true
		event_title.text = tr("FESTIVAL_LEFT_FMT") % Fa.digits(day["left"])
		event_label.text = tr("OCCASION_" + String(day["id"]).to_upper())
		event_sub.text = tr("OCCASION_TAP")
	else:
		var place: String = event_place(t, db)
		event_available = place != ""
		event_title.text = tr("HOME_EVENT_TITLE")
		event_label.text = place if event_available else tr("HOME_EVENT_NONE")
		event_sub.text = tr("HOME_EVENT_BONUS_FMT") % Fa.digits(WeeklyEvent.BONUS_COINS)
	event_title.visible = event_available
	event_sub.visible = event_available
	_event_panel.modulate = Color.WHITE if event_available else Color(0.65, 0.65, 0.7, 0.8)


## نام سنگر رویداد این هفته؛ خالی وقتی هیچ رویدادی نیست.
static func event_place(t: int, db: ContentDb) -> String:
	if WeeklyEvent.candidates(db).is_empty():
		return ""
	return db.locations[WeeklyEvent.location_for(t, db)].name_fa


## متن پیام بنر: «رویداد هفته: دماوند — جایزه‌ی برد ۲۰ سکه»، یا «رویدادی فعال نیست».
func event_text(t: int, db: ContentDb) -> String:
	var place: String = event_place(t, db)
	if place == "":
		return tr("HOME_EVENT_NONE")
	return tr("MENU_EVENT_FMT") % [place, Fa.digits(WeeklyEvent.BONUS_COINS)]
