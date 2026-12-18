class_name WsTransport
extends OnlineTransport
## انتقال واقعی روی WebSocketPeer.

var _peer: WebSocketPeer = WebSocketPeer.new()


func status() -> int:
	return _peer.get_ready_state()


func open(url: String) -> Error:
	_peer = WebSocketPeer.new()
	return _peer.connect_to_url(url)


func poll() -> void:
	_peer.poll()


func send_text(text: String) -> void:
	_peer.send_text(text)


func next_text() -> Variant:
	if _peer.get_ready_state() != WebSocketPeer.STATE_OPEN or _peer.get_available_packet_count() == 0:
		return null
	return _peer.get_packet().get_string_from_utf8()


## پیش از بستن یک poll می‌زند تا پیام‌های در صف (مثل retreat) فرستاده شوند.
func close() -> void:
	_peer.poll()
	_peer.close()
