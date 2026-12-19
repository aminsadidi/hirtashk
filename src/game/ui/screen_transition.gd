class_name ScreenTransition
extends CanvasLayer
## جابه‌جایی صفحه‌ها با گره‌چینی: کاشی‌های ستاره صفحه را می‌پوشانند، صحنه عوض می‌شود و کاشی‌ها جمع می‌شوند.
## در «جلوه‌های سبک» صحنه بی‌درنگ عوض می‌شود. درخواست دوم در میانه‌ی گذار فقط مقصد را عوض می‌کند.

const SHADER: Shader = preload("res://assets/shaders/girih_transition.gdshader")
const COVER_SECONDS: float = 0.3
const REVEAL_SECONDS: float = 0.4
const LAYER: int = 120

var target: String = ""
var _mat: ShaderMaterial


## صحنه‌ی path را با گذار باز می‌کند.
static func go(tree: SceneTree, path: String) -> void:
	for child: Node in tree.root.get_children():
		if child is ScreenTransition and not child.is_queued_for_deletion():
			(child as ScreenTransition).target = path
			return
	if SettingsStore.light():
		tree.change_scene_to_file(path)
		return
	var fx: ScreenTransition = ScreenTransition.new()
	fx.target = path
	tree.root.add_child(fx)
	fx._run()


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
	var tween: Tween = create_tween()
	tween.tween_method(_set_progress, 0.0, 1.0, COVER_SECONDS).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: get_tree().change_scene_to_file(target))
	tween.tween_interval(0.05) # یک فریم برای ساخته شدن صحنه‌ی تازه
	tween.tween_method(_set_progress, 1.0, 0.0, REVEAL_SECONDS).set_ease(Tween.EASE_OUT)
	tween.tween_callback(queue_free)


func _set_progress(v: float) -> void:
	_mat.set_shader_parameter("progress", v)
