class_name CardTouch
extends RefCounted
## لمس یک کارت در صفحه‌ی دسته: لمس کوتاه، نگه‌داشتن، یا کشیدن رو به بالا و پایین.
## کشیدن افقی مال ورق زدن خانه است و دست نمی‌خورد.

signal tapped
signal held
signal drag_started
signal drag_moved(at: Vector2)
signal dropped(at: Vector2)

const HOLD_SECONDS: float = 0.45

## کارتی که در فهرست لغزان است کشیده نمی‌شود.
var drags: bool = true
## کشیدن در هر جهت کارت را برمی‌دارد (ویرایش دسته)؛ وگرنه افقی مال ورق زدن است.
var any_way: bool = false
var _host: Control
var _down: Vector2 = Vector2.ZERO
var _pressing: bool = false
var _dragging: bool = false
var _press_number: int = 0


## خود میزبان این شیء را نگه می‌دارد تا اتصال سیگنال نمیرد.
static func attach(host: Control) -> CardTouch:
	var t: CardTouch = CardTouch.new()
	t._host = host
	host.gui_input.connect(t._on_input)
	host.set_meta("card_touch", t)
	return t


func _on_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = _host.get_global_transform() * button.position
		if button.pressed:
			_press(at)
		else:
			_release(at)
	elif event is InputEventMouseMotion and (_pressing or _dragging):
		_move(_host.get_global_transform() * (event as InputEventMouseMotion).position)


func _press(at: Vector2) -> void:
	_down = at
	_pressing = true
	_dragging = false
	_press_number += 1
	_host.get_tree().create_timer(HOLD_SECONDS).timeout.connect(_on_hold_time.bind(_press_number))


func _on_hold_time(number: int) -> void:
	if not _pressing or number != _press_number or not is_instance_valid(_host):
		return
	if _host.get_global_mouse_position().distance_to(_down) <= TapScroll.TAP_SLOP:
		_pressing = false
		held.emit()


func _move(at: Vector2) -> void:
	if _dragging:
		_host.accept_event()
		drag_moved.emit(at)
		return
	var delta: Vector2 = at - _down
	if delta.length() <= TapScroll.TAP_SLOP:
		return
	_pressing = false
	if drags and (any_way or absf(delta.y) > absf(delta.x)):
		_dragging = true
		_host.accept_event()
		drag_started.emit()
		drag_moved.emit(at)


func _release(at: Vector2) -> void:
	if _dragging:
		_dragging = false
		dropped.emit(at)
	elif _pressing:
		tapped.emit()
	_pressing = false
