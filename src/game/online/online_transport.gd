class_name OnlineTransport
extends RefCounted
## رابط کوچک انتقال متن (WebSocket)؛ تست‌ها یک نمونه‌ی جعلی می‌دهند. این کلاس پایه هیچ کاری نمی‌کند.

## یکی از WebSocketPeer.STATE_*.
func status() -> int:
	return WebSocketPeer.STATE_CLOSED


func open(_url: String) -> Error:
	return ERR_UNAVAILABLE


## باید هر فریم صدا زده شود.
func poll() -> void:
	pass


func send_text(_text: String) -> void:
	pass


## بسته‌ی متنی بعدی یا null اگر نیست.
func next_text() -> Variant:
	return null


func close() -> void:
	pass
