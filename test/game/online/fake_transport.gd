class_name FakeTransport
extends OnlineTransport
## انتقال جعلی برای تست: پیام‌های رسیده را صف می‌کند و فرستاده‌ها را نگه می‌دارد.

var state: int = WebSocketPeer.STATE_OPEN
var inbox: Array[String] = []
var sent: Array[Dictionary] = []
var opens: int = 0
var open_result: Error = OK


func status() -> int:
	return state


func open(_url: String) -> Error:
	opens += 1
	state = WebSocketPeer.STATE_OPEN if open_result == OK else WebSocketPeer.STATE_CLOSED
	return open_result


func send_text(text: String) -> void:
	sent.append(JSON.parse_string(text))


func next_text() -> Variant:
	return inbox.pop_front() if not inbox.is_empty() else null


func close() -> void:
	state = WebSocketPeer.STATE_CLOSED


## آخرین پیام فرستاده‌شده با نوع t یا {}.
func last(t: String) -> Dictionary:
	for i: int in range(sent.size() - 1, -1, -1):
		if sent[i].get("t") == t:
			return sent[i]
	return {}
