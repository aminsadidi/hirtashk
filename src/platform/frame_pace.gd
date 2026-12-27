extends Node
## بارگذاری خودکار «FramePace»: روی نمایشگر ۱۲۰ یا ۱۴۴ هرتز، وقتی انگشت روی صفحه نیست بازی با نیمِ آن نرخ کشیده می‌شود
## (۶۰ یا ۷۲ فریم). بی این، گوشی برای صفحه‌ای که کسی به آن دست نمی‌زند دو برابر کار می‌کند، داغ می‌شود و خودش را کند می‌کند.
## تا انگشت روی صفحه است و کمی بعد از آن، نرخ کامل برمی‌گردد. نمایشگر ۶۰ و ۹۰ هرتز دست نمی‌خورد.

const SMOOTH: float = 60.0
const AFTER_TOUCH: float = 1.5

var calm_fps: int = 0 ## ۰ یعنی این نمایشگر کاری نمی‌خواهد
var _left: float = 0.0


func _ready() -> void:
	watch(calm_rate(DisplayServer.screen_get_refresh_rate()) if OS.has_feature("mobile") else 0)


func watch(fps: int) -> void:
	calm_fps = fps
	_left = 0.0
	Engine.max_fps = fps
	set_process_input(fps > 0)
	set_process(false)


## نرخ آرام باید نمایشگر را درست تقسیم کند، وگرنه حرکت‌ها می‌لرزند.
static func calm_rate(refresh: float) -> int:
	var parts: int = floori((refresh + 2.0) / SMOOTH) # برخی گوشی‌ها ۱۱۹٫۹ می‌گویند
	return roundi(refresh / parts) if parts > 1 else 0


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_left = AFTER_TOUCH
		Engine.max_fps = 0
		set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		Engine.max_fps = calm_fps
		set_process(false)
