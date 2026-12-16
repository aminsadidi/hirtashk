extends Control
## صفحه شروع موقت: فقط برای این‌که ببینیم فونت فارسی، راست‌به‌چپ و
## افزونه مایکت روی گوشی درست کار می‌کنند. بعداً با منوی اصلی عوض می‌شود.

@onready var _status: Label = %Status


func _ready() -> void:
	var myket := MyketIAP.new()
	var myket_text := "در دسترس است" if myket.is_available() else "در دسترس نیست (فقط روی گوشی اندرویدی کار می‌کند)"
	_status.text = "نسخه گودو: %s\nافزونه پرداخت مایکت: %s" % [
		Engine.get_version_info().string, myket_text]
