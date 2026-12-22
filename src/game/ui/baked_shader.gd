class_name BakedShader
extends RefCounted
## کارایی گوشی: شیدر تمام‌صفحه‌ی پس‌زمینه (نویز و ابر و ستاره، چند ده بار نمونه‌برداری در هر پیکسل) هر فریم روی کل پیکسل‌های
## گوشی (مثلاً ۱۰۸۰×۲۴۰۰ با ۶۰ فریم) اجرا می‌شد. اینجا همان شیدر با همان ماده در یک SubViewport به اندازه‌ی طراحی (۷۲۰ پهن)
## و با نرخ UPDATE_FPS رسم می‌شود و TextureRect همان را می‌کشد؛ ظاهر یکسان است چون ستاره و ابر و اخگر آهسته‌اند.
## حدود ۷ برابر ارزان‌تر روی گوشی میان‌رده.

const UPDATE_FPS: float = 20.0
## سقف عرض بافت (واحد طراحی)؛ از عرض صفحه‌ی ۷۲۰ بیشتر لازم نیست.
const MAX_WIDTH: float = 720.0


## rect: ColorRect با ShaderMaterial. ماده به یک ColorRect درون SubViewport می‌رود و rect فقط تصویر آن را نشان می‌دهد
## (فرزندان rect، مثل ذرات، دست نمی‌خورند). برمی‌گرداند: SubViewport (یا null اگر کاری نشد).
static func apply(rect: ColorRect) -> SubViewport:
	var mat: ShaderMaterial = rect.material as ShaderMaterial
	if mat == null or rect.has_meta("baked_viewport"):
		return null
	var viewport: SubViewport = SubViewport.new()
	viewport.name = "BakedViewport"
	viewport.disable_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var inner: ColorRect = ColorRect.new()
	inner.material = mat
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport.add_child(inner)
	var shown: TextureRect = TextureRect.new()
	shown.name = "BakedTexture"
	shown.texture = viewport.get_texture()
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_SCALE
	shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.material = null
	rect.color = Color(0, 0, 0, 0)
	rect.add_child(shown)
	rect.move_child(shown, 0)
	rect.add_child(viewport)
	rect.set_meta("baked_viewport", viewport)
	var fit: Callable = func() -> void:
		var s: Vector2 = rect.size
		var k: float = minf(1.0, MAX_WIDTH / maxf(s.x, 1.0))
		var px: Vector2i = Vector2i(maxi(int(s.x * k), 8), maxi(int(s.y * k), 8))
		if viewport.size != px:
			viewport.size = px
			inner.size = Vector2(px)
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	rect.resized.connect(fit)
	fit.call()
	var timer: Timer = Timer.new()
	timer.wait_time = 1.0 / UPDATE_FPS
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		if rect.is_visible_in_tree():
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE)
	rect.add_child(timer)
	return viewport
