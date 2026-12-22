class_name ScreenTransition
extends CanvasLayer
## جابه‌جایی صفحه‌ها با گره‌چینی: کاشی‌های ستاره صفحه را می‌پوشانند، صحنه عوض می‌شود و کاشی‌ها جمع می‌شوند.
## در «جلوه‌های سبک» صحنه بی‌درنگ عوض می‌شود. درخواست دوم در میانه‌ی گذار همان گذار را به مقصد تازه می‌برد.

const SHADER: Shader = preload("res://assets/shaders/girih_transition.gdshader")
const COVER_SECONDS: float = 0.3
const REVEAL_SECONDS: float = 0.4
const LAYER: int = 120

var target: String = ""
## صحنه عوض شده و کاشی‌ها دارند کنار می‌روند؛ از این‌جا مقصد تازه یک پوشاندن دوباره می‌خواهد.
var swapped: bool = false
var _mat: ShaderMaterial
var _tween: Tween
var _progress: float = 0.0


## صحنه‌ی path را با گذار باز می‌کند.
static func go(tree: SceneTree, path: String) -> void:
	for child: Node in tree.root.get_children():
		if child is ScreenTransition and not child.is_queued_for_deletion():
			(child as ScreenTransition)._retarget(path)
			return
	if SettingsStore.light():
		tree.change_scene_to_file(path)
		return
	var fx: ScreenTransition = ScreenTransition.new()
	fx.target = path
	tree.root.add_child(fx)
	if not fx.is_inside_tree(): # درخواست از _ready صفحه‌ای که هنوز دارد اضافه می‌شود: ریشه مشغول است
		fx.queue_free()
		tree.change_scene_to_file.call_deferred(path)
		return
	fx._run()


## پیش از عوض شدن صحنه فقط مقصد عوض می‌شود؛ بعد از آن از همان‌جا دوباره می‌پوشاند،
## وگرنه لمس کسی که زود «انصراف» می‌زند گم می‌شد.
func _retarget(path: String) -> void:
	target = path
	if swapped:
		_play()


func _run() -> void:
	layer = LAYER
	var rect: ColorRect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("screen_px", get_viewport().get_visible_rect().size)
	rect.material = _mat
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play()


func _play() -> void:
	if _tween != null:
		_tween.kill()
	swapped = false
	_tween = create_tween()
	_tween.tween_method(_set_progress, _progress, 1.0, COVER_SECONDS * (1.0 - _progress)).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_swap)
	_tween.tween_interval(0.05) # یک فریم برای ساخته شدن صحنه‌ی تازه
	_tween.tween_method(_set_progress, 1.0, 0.0, REVEAL_SECONDS).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(queue_free)


func _swap() -> void:
	swapped = true
	get_tree().change_scene_to_file(target)


func _set_progress(v: float) -> void:
	_progress = v
	_mat.set_shader_parameter("progress", v)
