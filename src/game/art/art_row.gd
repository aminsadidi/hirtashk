class_name ArtRow
extends Button
## ردیف «نقاشی‌های کامل» در تنظیمات: دانلود، پیشرفت، یا تلاش دوباره. وقتی همه‌چیز هست پنهان است.

## پیش از نوشتن در فایل تنظیمات.
signal picked

var settings_path: String = SettingsStore.DEFAULT_PATH
var _loader: ArtDownload = ArtDownload.instance()


func _init() -> void:
	name = "ArtRow"


func _ready() -> void:
	custom_minimum_size = Vector2(0, 76)
	add_theme_font_size_override("font_size", 30)
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pressed.connect(func() -> void:
		Sfx.play("select")
		picked.emit()
		ArtOffer.begin(settings_path))
	UiMotion.add_press_bounce(self)
	if _loader != null:
		_loader.changed.connect(refresh)
	refresh()


func refresh() -> void:
	visible = _loader != null and (_loader.running or _loader.wanted())
	if not visible:
		return
	disabled = _loader.running
	if _loader.running:
		text = tr("ART_ROW_BUSY_FMT") % Fa.digits(floori(_loader.ratio() * 100.0))
	else:
		var size_text: String = Fa.digits(ArtPacks.megabytes(ArtPacks.bytes_of(ArtPacks.missing())))
		text = tr("ART_ROW_AGAIN_FMT" if _loader.failed else "ART_ROW_GET_FMT") % size_text
