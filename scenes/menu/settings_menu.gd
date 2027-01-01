extends SubScreen
## صفحه‌ی تنظیمات: بلندی موسیقی و صداها، لرزش و جلوه‌های سبک. هر تغییر فوراً اعمال می‌شود؛ ذخیره روی دیسک با تأخیر کوتاه (یک بار برای یک کشیدن) یا هنگام رها کردن/خروج انجام می‌شود.

const PREVIEW_SFX: String = "button"
const PREVIEW_BUZZ_MS: int = 30
const ICON_ROOM: float = 56.0
const ICON_INSET: float = 14.0
## بعد از آخرین تغییر اسلایدر این‌قدر صبر می‌کنیم و بعد یک بار می‌نویسیم.
const SAVE_DELAY_SECONDS: float = 0.4

## مسیر فایل تنظیمات؛ تست‌ها پیش از افزودن صحنه آن را عوض می‌کنند.
var settings_path: String = SettingsStore.DEFAULT_PATH

var _store: SettingsStore
var _save_timer: Timer
var _dirty: bool = false

@onready var _music_slider: HSlider = %MusicSlider
@onready var _music_value: Label = %MusicValue
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _sfx_value: Label = %SfxValue
@onready var _vibration: CheckButton = %VibrationToggle
@onready var _light_fx: CheckButton = %LightFxToggle
@onready var _error_reports: CheckButton = %ErrorReportsToggle
@onready var _counts: CheckButton = %CountsToggle
@onready var _back_button: Button = %BackButton
@onready var _title: Label = %Title
@onready var _panel: PanelContainer = $Column/Panel


func _ready() -> void:
	_store = SettingsStore.load_from(settings_path)
	_music_slider.max_value = SettingsStore.MAX_VOLUME
	_sfx_slider.max_value = SettingsStore.MAX_VOLUME
	_music_slider.set_value_no_signal(_store.music_volume)
	_sfx_slider.set_value_no_signal(_store.sfx_volume)
	_vibration.set_pressed_no_signal(_store.vibration)
	_light_fx.set_pressed_no_signal(_store.light_effects)
	_error_reports.set_pressed_no_signal(_store.error_reports)
	_counts.set_pressed_no_signal(_store.share_counts)
	_refresh_labels()
	_vibration.toggled.connect(_on_vibration_toggled)
	_light_fx.toggled.connect(_on_light_fx_toggled)
	_error_reports.toggled.connect(_on_error_reports_toggled)
	_counts.toggled.connect(func(on: bool) -> void:
		_store.share_counts = on
		Sfx.play("toggle")
		_commit())
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_DELAY_SECONDS
	_save_timer.timeout.connect(flush)
	add_child(_save_timer)
	_music_slider.value_changed.connect(_on_music_changed)
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	_music_slider.drag_ended.connect(func(_changed: bool) -> void: flush())
	_sfx_slider.drag_ended.connect(func(_changed: bool) -> void:
		flush()
		Sfx.play(PREVIEW_SFX))
	_back_button.pressed.connect(go_back)
	_add_tutorial_button()
	_add_art_row()
	_let_rows_scroll()
	UiMotion.add_press_bounce(_back_button)
	for row: Control in [_music_slider.get_parent(), _sfx_slider.get_parent()]:
		_frame_row(row)
	_add_icons()
	UiMotion.play_intro([_title, _panel, _back_button])


## آموزش را هر وقت بخواهد دوباره می‌بیند.
func _add_tutorial_button() -> void:
	var replay: Button = Button.new()
	replay.name = "TutorialButton"
	replay.text = "HOME_REPLAY_TUTORIAL"
	replay.custom_minimum_size = Vector2(0, 76)
	replay.add_theme_font_size_override("font_size", 30)
	replay.pressed.connect(func() -> void:
		flush()
		ScreenTransition.go(get_tree(), HomeMenu.TUTORIAL_SCENE))
	UiMotion.add_press_bounce(replay)
	_panel.add_sibling(replay)


## بقیه‌ی نقاشی‌ها (ArtPacks): دانلود یا پیشرفتش؛ وقتی همه هست دیده نمی‌شود.
func _add_art_row() -> void:
	var row: ArtRow = ArtRow.new()
	row.settings_path = settings_path
	row.picked.connect(_keep_art_wish)
	_panel.add_sibling(row)


## ردیف خودش در فایل می‌نویسد؛ این صفحه هم باید بداند، وگرنه ذخیره‌ی بعدی‌اش آن را پاک می‌کند.
func _keep_art_wish() -> void:
	_store.art_wanted = true
	flush()


## روی گوشی کوتاه ردیف‌ها می‌لغزند تا «بازگشت» همیشه دیده شود؛ روی گوشی بلند هیچ چیز عوض نمی‌شود.
func _let_rows_scroll() -> void:
	var column: Node = _panel.get_parent()
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_sibling(scroll)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 22)
	scroll.add_child(rows)
	for part: Node in [_panel, column.get_node("ArtRow"), column.get_node("TutorialButton")]:
		part.reparent(rows, false)
	for gap: String in ["Fill", "Spacer"]:
		(column.get_node(gap) as Control).hide()
	(_panel.get_node("Body") as VBoxContainer).add_theme_constant_override("separation", 14)
	TapScroll.pass_through(scroll)


## ردیف اسلایدر در همان قاب ردیف کلیدها، تا همه‌ی ردیف‌ها یک‌دست باشند.
func _frame_row(row: Control) -> void:
	var frame: PanelContainer = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _vibration.get_theme_stylebox("normal"))
	var parent: Node = row.get_parent()
	var index: int = row.get_index()
	parent.remove_child(row)
	frame.add_child(row)
	parent.add_child(frame)
	parent.move_child(frame, index)


## نماد طلایی سر هر ردیف: در ردیف اسلایدر نخستین فرزند (راست، RTL)، در کلید روی لبه‌ی راست با جای خالی برای متن.
func _add_icons() -> void:
	for pair: Array in [[_music_slider.get_parent(), "music"], [_sfx_slider.get_parent(), "sfx"]]:
		var row: Control = pair[0]
		var icon: SettingsIcon = SettingsIcon.new(pair[1])
		row.add_child(icon)
		row.move_child(icon, 0)
	for pair: Array in [[_vibration, "haptics"], [_light_fx, "light"], [_error_reports, "report"], [_counts, "counts"]]:
		var toggle: CheckButton = pair[0]
		for style_name: String in ["normal", "pressed", "hover", "hover_pressed", "focus"]:
			var style: StyleBox = toggle.get_theme_stylebox(style_name).duplicate()
			style.content_margin_right += ICON_ROOM
			toggle.add_theme_stylebox_override(style_name, style)
		var icon: SettingsIcon = SettingsIcon.new(pair[1])
		icon.layout_direction = Control.LAYOUT_DIRECTION_LTR
		icon.anchor_left = 1.0
		icon.anchor_right = 1.0
		icon.anchor_top = 0.5
		icon.anchor_bottom = 0.5
		icon.offset_left = -ICON_INSET - SettingsIcon.SIDE
		icon.offset_right = -ICON_INSET
		icon.offset_top = -SettingsIcon.SIDE * 0.5
		icon.offset_bottom = SettingsIcon.SIDE * 0.5
		toggle.add_child(icon)


func _on_music_changed(value: float) -> void:
	_store.music_volume = roundi(value)
	_commit(false)


func _on_sfx_changed(value: float) -> void:
	_store.sfx_volume = roundi(value)
	_commit(false)


func _on_vibration_toggled(on: bool) -> void:
	_store.vibration = on
	Sfx.play("toggle")
	_commit()
	if on:
		Haptics.buzz(PREVIEW_BUZZ_MS) # لرزش نمونه تا بازیکن حسش کند


func _on_light_fx_toggled(on: bool) -> void:
	_store.light_effects = on
	Sfx.play("toggle")
	_commit()


func _on_error_reports_toggled(on: bool) -> void:
	_store.error_reports = on
	Sfx.play("toggle")
	_commit()


## save_now=false (اسلایدر): فقط اعمال می‌شود و نوشتن روی دیسک به تأخیر می‌افتد.
func _commit(save_now: bool = true) -> void:
	_refresh_labels()
	_store.apply()
	_dirty = true
	if save_now:
		flush()
	else:
		_save_timer.start()


## اگر تغییر ذخیره‌نشده‌ای هست یک بار روی دیسک می‌نویسد.
func flush() -> void:
	if not _dirty:
		return
	_dirty = false
	_save_timer.stop()
	_store.save_to(settings_path)


func _exit_tree() -> void:
	flush()


func _refresh_labels() -> void:
	_music_value.text = Fa.digits(_store.music_volume)
	_sfx_value.text = Fa.digits(_store.sfx_volume)
