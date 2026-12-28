class_name TierEntrance
extends RefCounted
## ورود کارت به میدان به‌اندازه‌ی رده‌اش (۱ تا ۴): هر رده همه‌ی جلوه‌های رده‌ی پیش را دارد و یکی بیشتر.
## ۱ کوبیدن ساده؛ ۲ چرخ سه‌بعدی؛ ۳ دو چرخ و ستون نور؛ ۴ پهلوان از قاب بیرون می‌پرد، میدان را می‌گیرد و به کارتش برمی‌گردد.
## فقط ظاهر است و قدرت کارت را عوض نمی‌کند.

const COLORS: Array[Color] = [Color(1.0, 0.86, 0.5), Color(0.35, 0.95, 0.88), Color(1.0, 0.76, 0.3), Color(1.0, 0.6, 0.2)]
const TURN_SECONDS: float = 0.26
const PILLAR_SECONDS: float = 0.75
const LEAP_IN: float = 0.24
const LEAP_HOLD: float = 0.5
const LEAP_OUT: float = 0.18
const LEAP_WIDTH: float = 0.98
const FIGURE_Z: int = 59
const GHOSTS: int = 2


static func color_of(tier: int) -> Color:
	return COLORS[clampi(tier, 1, COLORS.size()) - 1]


## چند بار کارت دور خودش می‌چرخد.
static func turns(tier: int) -> int:
	return clampi(tier - 1, 0, 2)


## چرخ سه‌بعدی کارت که بالا نگه داشته شده؛ به ته tween اضافه می‌شود.
static func add_spin(tween: Tween, card: BoardCard, lift: float, tier: int) -> void:
	var n: int = turns(tier)
	if n == 0:
		return
	tween.tween_method(_turn.bind(card, lift), 0.0, float(n), TURN_SECONDS * n).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## v = شمار دور؛ پهنای کارت مثل کارتی که در هوا می‌چرخد جمع و باز می‌شود و پشتش پیدا می‌شود.
static func _turn(v: float, card: BoardCard, lift: float) -> void:
	if not is_instance_valid(card):
		return
	var side: float = cos(v * TAU)
	card.scale = Vector2(maxf(absf(side), 0.04) * lift, lift * (1.0 + 0.06 * absf(sin(v * TAU))))
	card.show_front = side >= 0.0 or v >= floorf(v) + 0.999


## ستون نوری که از کارت به آسمان می‌رود.
static func pillar(host: Control, card: Control, color: Color) -> void:
	if SettingsStore.light():
		return
	var glow: TextureRect = TextureRect.new()
	glow.texture = _beam()
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.z_index = 53
	glow.modulate = Color(color, 0.0)
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	host.add_child(glow)
	var real: Vector2 = card.size * card.get_global_transform().get_scale()
	var foot: Vector2 = card.get_global_transform() * Vector2(card.size.x * 0.5, card.size.y)
	glow.size = Vector2(real.x * 2.0, maxf(foot.y - host.global_position.y, real.y) + 40.0)
	glow.pivot_offset = Vector2(glow.size.x * 0.5, glow.size.y)
	glow.global_position = foot - glow.pivot_offset
	glow.scale = Vector2(0.15, 1.0)
	var t: Tween = glow.create_tween()
	t.tween_property(glow, "modulate:a", 0.95, 0.06)
	t.parallel().tween_property(glow, "scale:x", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(glow, "scale:x", 0.0, PILLAR_SECONDS - 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(glow, "modulate:a", 0.0, PILLAR_SECONDS - 0.16).set_ease(Tween.EASE_IN)
	t.tween_callback(glow.queue_free)


## مدتی که پهلوان بیرون کارت است؛ ۰ یعنی این کارت پرش ندارد.
static func leap_seconds(card_id: String, tier: int) -> float:
	return LEAP_IN + LEAP_HOLD + LEAP_OUT if tier >= CardLook.MAX_TIER and not SettingsStore.light() and CardLook.figure_tier(card_id, tier) > 0 else 0.0


## پهلوان از قاب بیرون می‌پرد، بزرگ وسط میدان می‌ایستد و به کارتش برمی‌گردد. null اگر پرش ندارد.
static func leap(host: Control, card: BoardCard, tier: int) -> Control:
	var id: String = str(card.card_info.get("id", ""))
	if leap_seconds(id, tier) <= 0.0:
		return null
	var art: Texture2D = CardLook.tier_art(id, CardLook.figure_tier(id, tier), "fg")
	var stage: Control = Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.layout_direction = Control.LAYOUT_DIRECTION_LTR
	stage.z_index = FIGURE_Z
	host.add_child(stage)
	stage.size = host.size
	var dark: ColorRect = ColorRect.new()
	dark.color = Color(0.02, 0.01, 0.07, 0.0)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(dark)
	dark.size = host.size
	var wide: float = host.size.x * LEAP_WIDTH
	var big: Vector2 = Vector2(wide, wide * art.get_height() / art.get_width())
	var home: Vector2 = card.get_global_transform() * (card.size * 0.5) - host.global_position
	var middle: Vector2 = Vector2(host.size.x * 0.5, host.size.y * 0.46)
	var small: float = card.size.x * card.scale.x / wide
	var side: float = 1.0 if home.x <= host.size.x * 0.5 else -1.0
	# رد نوری پشت پهلوان، بعد خودش
	for i: int in range(GHOSTS, -1, -1):
		var fig: TextureRect = TextureRect.new()
		fig.texture = art
		fig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fig.stretch_mode = TextureRect.STRETCH_SCALE
		fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(fig)
		fig.size = big
		fig.pivot_offset = big * 0.5
		fig.position = home - fig.pivot_offset
		fig.scale = Vector2.ONE * small
		fig.rotation = 0.12 * side
		var soft: ShaderMaterial = ShaderMaterial.new() # پایین نیم‌تنه نرم محو می‌شود، نه با لبه‌ی بریده
		soft.shader = CinemaLayer.SHADER
		soft.set_shader_parameter("smoke", CinemaLayer.SMOKE)
		soft.set_shader_parameter("fade_bottom", 1.0)
		fig.material = soft
		if i > 0:
			fig.modulate = Color(color_of(tier).lightened(0.2), 0.32 / i)
		var late: float = 0.05 * i
		var t: Tween = fig.create_tween()
		t.tween_interval(late + 0.001)
		t.tween_property(fig, "position", middle - fig.pivot_offset, LEAP_IN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(fig, "scale", Vector2.ONE, LEAP_IN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(fig, "rotation", 0.0, LEAP_IN)
		if i > 0:
			t.tween_property(fig, "scale", Vector2.ONE * (1.0 + 0.1 * i), 0.25)
			t.parallel().tween_property(fig, "modulate:a", 0.0, 0.25)
			continue
		t.tween_property(fig, "scale", Vector2.ONE * 1.06, LEAP_HOLD - late)
		t.tween_property(fig, "position", home - fig.pivot_offset, LEAP_OUT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(fig, "scale", Vector2.ONE * small, LEAP_OUT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(stage.queue_free)
	var d: Tween = dark.create_tween()
	d.tween_property(dark, "color:a", 0.72, 0.12)
	d.tween_interval(LEAP_IN + LEAP_HOLD - 0.12)
	d.tween_property(dark, "color:a", 0.0, LEAP_OUT)
	return stage


## نمایش ورود یک رده بیرون از نبرد (پنجره‌ی کارت): چرخ، پرش و ضربه روی همان کارت.
static func show_off(host: Control, card: BoardCard, tier: int) -> Tween:
	var home: Vector2 = Vector2.ONE * card.get_meta("rest_scale", card.scale.y)
	card.set_meta("rest_scale", home.y)
	card.pivot_offset = card.size * 0.5
	var t: Tween = card.create_tween()
	t.tween_property(card, "scale", home * 1.12, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	add_spin(t, card, home.x * 1.12, tier)
	var out: float = leap_seconds(str(card.card_info.get("id", "")), tier)
	if out > 0.0:
		t.tween_callback(func() -> void: leap(host, card, tier))
		t.tween_interval(out)
	t.tween_property(card, "scale", home * Vector2(1.1, 0.92), 0.09).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: hit(host, card, tier))
	t.tween_property(card, "scale", home, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return t


## لحظه‌ی کوبیدن، افزون بر جرقه‌های همیشگی.
static func hit(host: Control, card: BoardCard, tier: int) -> void:
	var color: Color = color_of(tier)
	Juice.flash_ring(host, card, color)
	Juice.burst(host, card, color)
	if tier >= 2:
		Juice.shockwave(host, card, color)
	if tier >= 3:
		pillar(host, card, color)
		Juice.burst(host, card, Juice.GOLD_COLOR)


static var _beam_texture: GradientTexture2D


static func _beam() -> Texture2D:
	if _beam_texture == null:
		var g: Gradient = Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.32, 0.5, 0.68, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.28), Color.WHITE, Color(1, 1, 1, 0.28), Color(1, 1, 1, 0)])
		_beam_texture = GradientTexture2D.new()
		_beam_texture.gradient = g
		_beam_texture.width = 128
		_beam_texture.height = 4
	return _beam_texture
