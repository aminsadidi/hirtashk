extends SubScreen
## صفحه‌ی تنظیمات: بلندی موسیقی و صداها و لرزش. هر تغییر فوراً اعمال و ذخیره می‌شود.

## مسیر فایل تنظیمات؛ تست‌ها پیش از افزودن صحنه آن را عوض می‌کنند.
var settings_path: String = SettingsStore.DEFAULT_PATH

var _store: SettingsStore

@onready var _music_slider: HSlider = %MusicSlider
@onready var _music_value: Label = %MusicValue
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _sfx_value: Label = %SfxValue
@onready var _vibration: CheckButton = %VibrationToggle
@onready var _error_reports: CheckButton = %ErrorReportsToggle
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
	_error_reports.set_pressed_no_signal(_store.error_reports)
	_refresh_labels()
	_vibration.toggled.connect(_on_vibration_toggled)
	_error_reports.toggled.connect(_on_error_reports_toggled)
	_music_slider.value_changed.connect(_on_music_changed)
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	_back_button.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back_button)
	UiMotion.play_intro([_title, _panel, _back_button])


func _on_music_changed(value: float) -> void:
	_store.music_volume = roundi(value)
	_commit()


func _on_sfx_changed(value: float) -> void:
	_store.sfx_volume = roundi(value)
	_commit()


func _on_vibration_toggled(on: bool) -> void:
	_store.vibration = on
	_commit()


func _on_error_reports_toggled(on: bool) -> void:
	_store.error_reports = on
	_commit()


func _commit() -> void:
	_refresh_labels()
	_store.apply()
	_store.save_to(settings_path)


func _refresh_labels() -> void:
	_music_value.text = Fa.digits(_store.music_volume)
	_sfx_value.text = Fa.digits(_store.sfx_volume)
