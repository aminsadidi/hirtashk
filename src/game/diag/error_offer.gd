class_name ErrorOffer
extends LightOffer
## وقتی بازی خطای واقعی داده یا ناگهان بسته شده، یک بار می‌پرسد «گزارشش را بفرستیم؟». جوابش همان گزینه‌ی تنظیمات است.


static func due(settings: SettingsStore, queue: ErrorReportQueue) -> bool:
	return not OnlineClient.server_url().is_empty() and not settings.error_reports and not settings.error_asked and queue.serious()


func _ready() -> void:
	super._ready()
	name = "ErrorOffer"


func _keys() -> Array[String]:
	return ["ERROR_OFFER_TITLE", "ERROR_OFFER_TEXT", "ERROR_OFFER_YES", "ERROR_OFFER_NO"]


func _remember(settings: SettingsStore) -> void:
	settings.error_asked = true


func _answer(wants: bool) -> void:
	if wants:
		var settings: SettingsStore = SettingsStore.load_from(settings_path)
		settings.error_reports = true
		settings.save_to(settings_path)
	Sfx.play("select" if wants else "back")
	queue_free()
