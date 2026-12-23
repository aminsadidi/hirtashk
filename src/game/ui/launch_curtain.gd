class_name LaunchCurtain
extends CanvasLayer
## ادامه‌ی تصویر آغاز بازی: همان نشان روی خانه می‌ماند و نرم باز می‌شود، تا از صفحه‌ی آغاز به خانه پرشی دیده نشود.
## فقط یک بار در هر اجرا؛ لمس‌ها را نمی‌گیرد.

const PICTURE: Texture2D = preload("res://assets/brand/boot.png")
const LAYER: int = 118
const HOLD_SECONDS: float = 0.12
const OPEN_SECONDS: float = 0.45

static var shown: bool = false


static func open_once(tree: SceneTree) -> void:
	if shown or DisplayServer.get_name() == "headless":
		return
	shown = true
	Sfx.join_later(tree, LaunchCurtain.new())


func _ready() -> void:
	layer = LAYER
	var s: Vector2 = get_tree().root.get_visible_rect().size
	var night: ColorRect = ColorRect.new()
	night.color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	var picture: TextureRect = TextureRect.new()
	picture.texture = PICTURE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED # همان چیدمان تصویر آغاز موتور
	for c: Control in [night, picture]:
		c.layout_direction = Control.LAYOUT_DIRECTION_LTR
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.size = s
	picture.pivot_offset = s * 0.5
	var t: Tween = create_tween()
	t.tween_interval(HOLD_SECONDS)
	# اول تصویر روی همان زمینه محو می‌شود و بعد زمینه؛ وگرنه لبه‌ی تصویر روی خانه دیده می‌شود
	t.tween_property(picture, "modulate:a", 0.0, OPEN_SECONDS * 0.5)
	t.parallel().tween_property(picture, "scale", Vector2.ONE * 1.12, OPEN_SECONDS * 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(night, "modulate:a", 0.0, OPEN_SECONDS * 0.6).set_delay(OPEN_SECONDS * 0.4)
	t.tween_callback(queue_free)
