class_name BackGuard
extends RefCounted
## یک فشار دکمه‌ی «بازگشت» گوشی فقط یک بار حساب می‌شود.
## اندروید ۱۶ همان فشار را گاهی دو بار پشت سر هم می‌رساند و پنجره‌ای که بسته شده بود بی‌درنگ دوباره باز می‌شد.

const GAP_MSEC: int = 250
## وقتی بازی یک لحظه کند است، تکرار شاید دیرتر ولی در همان یکی‌دو فریم بعد برسد.
const GAP_FRAMES: int = 2

static var _at: int = -GAP_MSEC
static var _frame: int = -1 - GAP_FRAMES
## نودهایی که همین فشار را دیده‌اند؛ اعلان در یک فریم به همه‌ی درخت می‌رسد و هر کدام حق یک بار دارند.
static var _seen: Array[int] = []


## آیا این اعلان بازگشت برای این نود تازه است؟
static func fresh(node: Node) -> bool:
	return accept(node.get_instance_id(), Time.get_ticks_msec(), Engine.get_process_frames())


static func accept(id: int, now: int, frame: int) -> bool:
	if now - _at >= GAP_MSEC and frame - _frame > GAP_FRAMES:
		_at = now
		_frame = frame
		_seen.clear()
	elif frame != _frame or _seen.has(id):
		return false
	_seen.append(id)
	return true


static func reset() -> void:
	_at = -GAP_MSEC
	_frame = -1 - GAP_FRAMES
	_seen.clear()
