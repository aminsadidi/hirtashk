class_name CardLook
extends RefCounted
## ظاهر کارت: قاب فلزی هر کمیابی (سفالی، مسی، زرین، لاجوردی)، منظره‌ی درون طاق بر پایه‌ی دوره،
## و برچسب‌های فارسی دوره، نوع و کمیابی. شیدر card_face.gdshader این رنگ‌ها را می‌کشد.

## هر چند سطح کارت یک رده‌ی تصویر تازه (رده‌های ۱ تا ۴).
const LEVELS_PER_TIER: int = 3
const BREAK_OUT_TIER: int = 3
## جای پهلوانِ داخل قاب (پنجره‌ی طاق، نسبت ۲:۳): x, y, w, h.
const FIGURE_IN_FRAME: Vector4 = Vector4(9.0, 10.0, 82.0, 123.0)
const MAX_TIER: int = 4
## اندازه‌ی پهلوان از رده‌ی ۲ به بعد: [پهنا، جای سر] به پیکسل کارت. سر رده‌ی ۲ از طاق رد می‌شود، ۳ و ۴ از خود کارت.
const FIGURE_BY_TIER: Dictionary = {2: [90.0, 5.0], 3: [104.0, -9.0], 4: [116.0, -16.0]}
const FIGURE_FOOT: float = 126.0 # پایین نقاشی زیر سایه‌ی نام پنهان می‌ماند
## حاشیه‌ی دور کارت برای سایه، ستاره و پهلوانی که بیرون زده.
const MARGIN: float = 14.0
const BREAK_OUT_MARGIN: float = 20.0
const FACE_SHADER: Shader = preload("res://assets/shaders/card_face.gdshader")
const ART_DIR: String = "res://assets/art/cards/"
## پس‌زمینه jpg (بی‌شفافیت، کم‌حجم)، پهلوان webp با شفافیت (سبزش پیش‌تر پاک شده)، png برای تصویرهای قدیمی.
const ART_EXTENSIONS: Array[String] = [".webp", ".jpg", ".png"]

## رنگ لبه‌ی هر کمیابی (برای قاب‌های StyleBox مثل بزرگ‌نما هم به کار می‌رود).
const RARITY_COLORS: Dictionary = {
	"common": Color(0.85, 0.62, 0.5),
	"rare": Color(1.0, 0.85, 0.7),
	"epic": Color(1.0, 0.95, 0.77),
	"legendary": Color(0.96, 0.82, 0.48),
}
## فلز قاب: [روشن، میانه، تیره، رنگ هاله، شدت هاله، برق ورق طلا]
const RARITY_METAL: Dictionary = {
	"common": [Color(0.72, 0.45, 0.33), Color(0.55, 0.3, 0.21), Color(0.36, 0.18, 0.12), Color(0, 0, 0, 0), 0.0, 0.0],
	"rare": [Color(1.0, 0.88, 0.74), Color(0.9, 0.5, 0.22), Color(0.5, 0.21, 0.07), Color(1.0, 0.6, 0.3), 0.25, 0.0],
	"epic": [Color(1.0, 0.96, 0.78), Color(0.91, 0.72, 0.29), Color(0.56, 0.37, 0.07), Color(1.0, 0.8, 0.35), 0.45, 1.0],
	"legendary": [Color(0.66, 0.77, 1.0), Color(0.21, 0.34, 0.84), Color(0.05, 0.11, 0.4), Color(0.45, 0.75, 1.0), 0.9, 1.0],
}
## آسمان بالا و پایین هر دوره (پشت پهلوان یا نشان کارتِ بی‌نقاشی).
const ERA_SCENERY: Dictionary = {
	"myth": [Color(0.18, 0.1, 0.4), Color(1.0, 0.7, 0.36)],
	"kings": [Color(0.42, 0.14, 0.06), Color(0.97, 0.84, 0.54)],
	"modern": [Color(0.04, 0.21, 0.25), Color(0.79, 0.9, 0.65)],
}
const ERA_KEYS: Dictionary = {"myth": "CARD_ERA_MYTH", "kings": "CARD_ERA_KINGS", "modern": "CARD_ERA_MODERN"}
const KIND_KEYS: Dictionary = {"hero": "CARD_KIND_HERO", "soldier": "CARD_KIND_SOLDIER"}
const HOME_KEYS: Dictionary = {"myth": "CARD_HOME_MYTH", "kings": "CARD_HOME_KINGS", "modern": "CARD_HOME_MODERN"}
const RARITY_KEYS: Dictionary = {"common": "CARD_RARITY_COMMON", "rare": "CARD_RARITY_RARE", "epic": "CARD_RARITY_EPIC", "legendary": "CARD_RARITY_LEGENDARY"}


## دوره‌ی کارت (و سرباز بودنش) در بازی به چه کار می‌آید: سنگر خانگی و پیوند سه‌تایی. کمیابی اینجا نیست، چون در نبرد اثری ندارد.
static func home_text(def: CardDef) -> String:
	var text: String = TranslationServer.translate(HOME_KEYS.get(def.era, ""))
	return text + "\n" + TranslationServer.translate("CARD_HOME_SOLDIER") if def.kind == "soldier" else text


## نسخه‌ای از قاب پایه با رنگ لبه‌ی کمیابی (قاب پایه دست نمی‌خورد).
static func framed(base: StyleBox, rarity: String) -> StyleBox:
	var style: StyleBox = base.duplicate()
	if style is StyleBoxFlat and RARITY_COLORS.has(rarity):
		(style as StyleBoxFlat).border_color = RARITY_COLORS[rarity]
	return style


## ماده‌ی شیدر تازه برای چهره‌ی یک کارت (هر کارت ماده‌ی خودش را دارد).
## light: جلوه‌های سبک (بدون برق و هاله)؛ پیش‌فرض از تنظیمات بازیکن.
static func face_material(rarity: String, era: String, card_id: String, back: bool = false, light: bool = SettingsStore.light(), level: int = 1, small: bool = false) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = FACE_SHADER
	mat.set_shader_parameter("is_back", back)
	mat.set_shader_parameter("time_offset", float(card_id.hash() % 97) * 0.13)
	var metal: Array = RARITY_METAL["epic"] if back else RARITY_METAL.get(rarity, RARITY_METAL["common"])
	mat.set_shader_parameter("metal_light", metal[0])
	mat.set_shader_parameter("metal_mid", metal[1])
	mat.set_shader_parameter("metal_dark", metal[2])
	mat.set_shader_parameter("glow_color", metal[3])
	mat.set_shader_parameter("glow_strength", 0.0 if light else metal[4])
	mat.set_shader_parameter("foil", 0.0 if light else metal[5])
	mat.set_shader_parameter("edge_color", RARITY_COLORS["epic"] if back else RARITY_COLORS.get(rarity, RARITY_COLORS["common"]))
	var sky: Array = ERA_SCENERY.get(era, ERA_SCENERY["myth"])
	mat.set_shader_parameter("sky_top", sky[0])
	mat.set_shader_parameter("sky_bottom", sky[1])
	var tier: int = art_tier(level)
	mat.set_shader_parameter("tier", tier)
	mat.set_shader_parameter("tier_fx", not light)
	if back: # پشت کارت نقاشی ندارد؛ بار کردنش حافظه را دو برابر می‌کرد و هنگام رو شدن کارت مکث می‌ساخت
		return mat
	var art: Texture2D = tier_art(card_id, tier, "bg", small)
	if art == null:
		art = art_for(card_id)
	mat.set_shader_parameter("has_art", art != null)
	if art != null:
		mat.set_shader_parameter("art_texture", art)
		mat.set_shader_parameter("art_rect", cover_rect(art.get_size(), Vector2(82, 112)))
	var fig_tier: int = figure_tier(card_id, tier)
	mat.set_shader_parameter("has_figure", fig_tier > 0)
	if fig_tier > 0:
		mat.set_shader_parameter("figure_texture", tier_art(card_id, fig_tier, "fg", small))
		mat.set_shader_parameter("margin", margin_of(tier))
		mat.set_shader_parameter("figure_rect", figure_rect(tier, FigureTops.of(tier_art_path(card_id, fig_tier, "fg"))))
	return mat


## تصویر کارت از assets/art/cards/: <id>.png تک‌لایه، <id>_bg.png پس‌زمینه، <id>_fg.png پهلوان روی پرده‌ی سبز.
## اگر نباشد null (منظره و پهلوان ساده‌ی شیدر).
static func art_for(card_id: String, layer: String = "") -> Texture2D:
	var path: String = art_path(card_id, layer)
	return ContentFiles.texture(path) if path != "" else null


## مسیر همان تصویر، یا "" اگر نباشد.
static func art_path(card_id: String, layer: String = "") -> String:
	if card_id.is_empty():
		return ""
	for ext: String in ART_EXTENSIONS:
		var path: String = ART_DIR + card_id + layer + ext
		if ContentFiles.has_art(path):
			return path
	return ""


## رده‌ی تصویر با سطح کارت: ۱-۳ رده‌ی ۱، ۴-۶ رده‌ی ۲، ۷-۹ رده‌ی ۳، سطح ۱۰ رده‌ی ۴ (پهلوانی که از قاب بیرون می‌زند).
static func art_tier(level: int) -> int:
	@warning_ignore("integer_division")
	return clampi((level - 1) / LEVELS_PER_TIER + 1, 1, MAX_TIER)


## تصویر یک لایه («bg» یا «fg») برای این رده؛ اگر رده‌ی بالا هنوز تصویر ندارد، رده‌ی پایین‌تر.
## نام‌ها: رده‌ی ۱ <id>_bg.png و <id>_fg.png، رده‌های بالاتر <id>_t<n>_bg.png و <id>_t<n>_fg.png.
static func tier_art(card_id: String, tier: int, layer: String, small: bool = false) -> Texture2D:
	var path: String = tier_art_path(card_id, tier, layer)
	if path == "":
		return null
	return SmallArt.texture(path) if small else ContentFiles.texture(path)


static func tier_art_path(card_id: String, tier: int, layer: String) -> String:
	for t: int in range(clampi(tier, 1, MAX_TIER), 0, -1):
		var path: String = art_path(card_id, ("_" if t == 1 else "_t%d_" % t) + layer)
		if path != "":
			return path
	return ""


## بالاترین رده (تا tier) که تصویر پهلوان دارد؛ ۰ یعنی هیچ.
static func figure_tier(card_id: String, tier: int) -> int:
	for t: int in range(clampi(tier, 1, MAX_TIER), 0, -1):
		if art_path(card_id, ("_" if t == 1 else "_t%d_" % t) + "fg") != "":
			return t
	return 0


## جای نقاشی پهلوان (نسبت ۲:۳)؛ head: سرش از کجای نقاشی شروع می‌شود. همه‌ی پهلوان‌ها به یک اندازه بیرون می‌زنند.
static func figure_rect(tier: int, head: float) -> Vector4:
	if not FIGURE_BY_TIER.has(tier):
		return FIGURE_IN_FRAME
	var top: float = FIGURE_BY_TIER[tier][1]
	var high: float = maxf(FIGURE_BY_TIER[tier][0] * 1.5, (FIGURE_FOOT - top) / (1.0 - head))
	var wide: float = high / 1.5
	return Vector4(50.0 - wide * 0.5, top - head * high, wide, high)


static func margin_of(tier: int) -> float:
	return BREAK_OUT_MARGIN if breaks_out(tier) else MARGIN


## پهلوان کارت‌های سطح پایین داخل قاب می‌ماند؛ بیرون زدن از قاب پاداش رده‌ی ۳ و ۴ است.
static func breaks_out(tier: int) -> bool:
	return tier >= BREAK_OUT_TIER


## برش «cover»: تصویر بدون کشیدگی کل پنجره را پر می‌کند و از وسط-بالا بریده می‌شود.
static func cover_rect(image: Vector2, window: Vector2) -> Vector4:
	var scale: Vector2 = Vector2.ONE
	var image_aspect: float = image.x / image.y
	var window_aspect: float = window.x / window.y
	if image_aspect > window_aspect:
		scale.x = window_aspect / image_aspect
	else:
		scale.y = image_aspect / window_aspect
	return Vector4((1.0 - scale.x) * 0.5, (1.0 - scale.y) * 0.2, scale.x, scale.y)
