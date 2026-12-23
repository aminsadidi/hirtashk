class_name TapScroll
extends RefCounted
## ScrollContainer لمسیِ پر از دکمه: دکمه‌ای که لمس را می‌بلعد نمی‌گذارد کشیدن انگشت صفحه را بلغزاند.
## دکمه‌ها لمس را نادیده می‌گیرند (MOUSE_FILTER_IGNORE) تا کشیدن به ScrollContainer برسد،
## و این کلاس «تک‌لمس» را (بدون حرکت) به دکمه‌ی زیر انگشت می‌رساند.

## بیشترین جابه‌جایی انگشت (پیکسل) که هنوز تک‌لمس به حساب می‌آید.
const TAP_SLOP: float = 24.0

var _scroll: ScrollContainer
var _buttons: Callable
var _down: Vector2 = Vector2.ZERO
var _down_scroll: int = 0
var _armed: bool = false


## buttons: Callable بی‌ورودی که آرایه‌ی دکمه‌های فعلی را می‌دهد.
static func attach(scroll: ScrollContainer, buttons: Callable) -> TapScroll:
	var t: TapScroll = TapScroll.new()
	t._scroll = scroll
	t._buttons = buttons
	scroll.gui_input.connect(t._on_input)
	return t


## کشیدن انگشت از روی هر چیزی داخل scroll آن را بلغزاند: کادر و دکمه‌ای که لمس را نگه می‌داشت، آن را بالا هم می‌فرستد.
## خود دکمه‌ها کار می‌کنند و با آغاز لغزش از حالت فشرده بیرون می‌آیند. چیزهایی که بعداً ساخته می‌شوند هم همین می‌شوند.
static func pass_through(scroll: ScrollContainer) -> void:
	_pass_down(scroll)
	var tree: SceneTree = scroll.get_tree()
	var added: Callable = func(node: Node) -> void:
		if node is Control and scroll.is_ancestor_of(node):
			_pass_later.call_deferred(node)
	tree.node_added.connect(added)
	scroll.tree_exiting.connect(func() -> void: tree.node_added.disconnect(added), CONNECT_ONE_SHOT)


static func _pass_later(node: Variant) -> void:
	if is_instance_valid(node):
		_pass(node as Control)


static func _pass_down(node: Node) -> void:
	for c: Node in node.get_children():
		if c is Control:
			_pass(c as Control)
		_pass_down(c)


static func _pass(c: Control) -> void:
	if c.mouse_filter == Control.MOUSE_FILTER_STOP and not (c is Slider or c is ScrollBar or c is LineEdit):
		c.mouse_filter = Control.MOUSE_FILTER_PASS


## دکمه‌ای که از دید تک‌لمس باید به آن برسد.
static func ignore_touch(button: Button) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_armed = true
		_down = mb.global_position
		_down_scroll = _scroll.scroll_vertical
		return
	if not _armed:
		return
	_armed = false
	if mb.global_position.distance_to(_down) > TAP_SLOP or absi(_scroll.scroll_vertical - _down_scroll) > 4:
		return
	var hit: Button = _hit(mb.global_position)
	if hit != null:
		hit.pressed.emit()


func _hit(at: Vector2) -> Button:
	for b: Variant in _buttons.call():
		var button: Button = b as Button
		if button != null and button.is_visible_in_tree() and not button.disabled and button.get_global_rect().has_point(at):
			return button
	return null
