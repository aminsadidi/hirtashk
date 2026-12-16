class_name FarmanTargeting
extends RefCounted
## ماشین حالت انتخاب هدف فرمان (بدون نود): دکمه ← انتخاب کارت ← (انتخاب سنگر) ← فرمان در صف.

enum Mode { IDLE, PICK_CARD, PICK_LOCATION, QUEUED }

var session: MatchSession
var mode: Mode = Mode.IDLE
## کارت انتخاب‌شده‌ی فرمان‌های جابه‌جایی تا انتخاب سنگر.
var chosen_uid: int = 0


func _init(new_session: MatchSession) -> void:
	session = new_session


## همگام با جلسه: فرمان در صف است یا نه (مثلاً بعد از پایان نوبت).
func sync() -> void:
	if session.farman_pending():
		mode = Mode.QUEUED
	elif mode == Mode.QUEUED or not session.can_farman():
		mode = Mode.IDLE


func is_targeting() -> bool:
	return mode == Mode.PICK_CARD or mode == Mode.PICK_LOCATION


## زدن دکمه‌ی فرمان: شروع، لغو یا برداشتن فرمان آماده.
func press_button() -> void:
	sync()
	match mode:
		Mode.IDLE:
			if session.can_farman():
				_begin()
		Mode.QUEUED:
			session.clear_farman()
			mode = Mode.IDLE
		_:
			cancel()


func cancel() -> void:
	chosen_uid = 0
	if mode != Mode.QUEUED:
		mode = Mode.IDLE


## کارت (یا کارت نابودشده) را برمی‌گزیند؛ false اگر هدف معتبر نیست.
func pick_card(uid: int) -> bool:
	if mode != Mode.PICK_CARD or not session.farman_candidates().has(uid):
		return false
	if session.farman_needs_location():
		chosen_uid = uid
		mode = Mode.PICK_LOCATION
		return true
	return _queue(uid, 0)


func pick_location(loc: int) -> bool:
	if mode != Mode.PICK_LOCATION or not locations().has(loc):
		return false
	return _queue(chosen_uid, loc)


## هدف‌های روشن‌شده در حالت انتخاب کارت.
func cards() -> Array[int]:
	return session.farman_candidates() if mode == Mode.PICK_CARD else ([] as Array[int])


## سنگرهای روشن‌شده در حالت انتخاب سنگر.
func locations() -> Array[int]:
	return session.farman_locations(chosen_uid) if mode == Mode.PICK_LOCATION else ([] as Array[int])


func _begin() -> void:
	if session.farman_target_kind().is_empty():
		_queue(0, 0)
	elif not session.farman_candidates().is_empty():
		mode = Mode.PICK_CARD


func _queue(uid: int, loc: int) -> bool:
	chosen_uid = 0
	if session.set_farman(uid, loc):
		mode = Mode.QUEUED
		return true
	mode = Mode.IDLE
	return false
