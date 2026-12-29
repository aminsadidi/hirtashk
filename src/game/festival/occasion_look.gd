class_name OccasionLook
extends RefCounted
## ظاهر بازی در هر مناسبت: رنگ آسمان، چیزی که در هوا می‌بارد، نقاشی قهرمان روی پوستر، و متن داستانش.

const ART: String = "res://assets/art/"
const STORY: String = "res://assets/story/occasions.json"
## sky به ترتیب SkyLook.PARAMS؛ همه تیره تا نوشته خوانا بماند. art: نقش قهرمان (پسوند نقاشی کارت).
const ALL: Dictionary = {
	"nowruz": {"sky": "spring", "air": "petal", "art": "_t2"},
	"farvardingan": {"sky": "spring", "air": "petal", "art": "_t2"},
	"saadi": {"sky": "rose", "air": "petal", "art": "_t2"},
	"gulf": {"sky": "sea", "air": "dot", "art": "_t3"},
	"shahnameh": {"sky": "epic", "air": "spark", "art": "_t4"},
	"khordadgan": {"sky": "sea", "air": "drop", "art": "_t2"},
	"tirgan": {"sky": "sea", "air": "drop", "art": "_t4"},
	"amordadgan": {"sky": "forest", "air": "green", "art": "_t2"},
	"mashruteh": {"sky": "epic", "air": "spark", "art": "_t3"},
	"shahrivargan": {"sky": "royal", "air": "dot", "art": "_t2"},
	"delvari": {"sky": "sea", "air": "dot", "art": "_t2"},
	"mehr": {"sky": "autumn", "air": "leaf", "art": "_t3"},
	"mehregan": {"sky": "autumn", "air": "leaf", "art": "_t4"},
	"kourosh": {"sky": "royal", "air": "dot", "art": "_t3"},
	"sardaran": {"sky": "autumn", "air": "leaf", "art": "_t2"},
	"azargan": {"sky": "fire", "air": "spark", "art": "_t2"},
	"jangal": {"sky": "forest", "air": "snow", "art": "_t2"},
	"yalda": {"sky": "yalda", "air": "snow", "art": "_t4"},
	"takhti": {"sky": "royal", "air": "snow", "art": "_t3"},
	"bahmangan": {"sky": "winter", "air": "snow", "art": "_t2"},
	"sadeh": {"sky": "fire", "air": "spark", "art": "_t2"},
	"esfandgan": {"sky": "rose", "air": "petal", "art": "_t2"},
	"nader": {"sky": "royal", "air": "dot", "art": "_t3"},
	"suri": {"sky": "fire", "air": "spark", "art": "_t2"},
}
const SKIES: Dictionary = {
	"spring": [Color(0.02, 0.08, 0.14), Color(0.05, 0.24, 0.27), Color(1.0, 0.62, 0.66), Color(0.1, 0.42, 0.4), Color(1.0, 0.86, 0.62)],
	"rose": [Color(0.09, 0.03, 0.12), Color(0.3, 0.09, 0.27), Color(1.0, 0.55, 0.58), Color(0.42, 0.12, 0.36), Color(1.0, 0.82, 0.66)],
	"sea": [Color(0.01, 0.05, 0.13), Color(0.02, 0.2, 0.34), Color(0.3, 0.85, 0.82), Color(0.03, 0.36, 0.56), Color(0.95, 0.95, 0.72)],
	"epic": [Color(0.07, 0.02, 0.08), Color(0.3, 0.07, 0.14), Color(1.0, 0.5, 0.24), Color(0.4, 0.1, 0.3), Color(1.0, 0.78, 0.36)],
	"forest": [Color(0.01, 0.06, 0.06), Color(0.03, 0.2, 0.17), Color(0.62, 0.8, 0.42), Color(0.04, 0.34, 0.3), Color(0.96, 0.92, 0.6)],
	"royal": [Color(0.03, 0.02, 0.11), Color(0.15, 0.06, 0.36), Color(1.0, 0.7, 0.3), Color(0.24, 0.12, 0.6), Color(1.0, 0.84, 0.42)],
	"autumn": [Color(0.08, 0.03, 0.04), Color(0.32, 0.12, 0.07), Color(1.0, 0.62, 0.2), Color(0.42, 0.17, 0.1), Color(1.0, 0.8, 0.36)],
	"fire": [Color(0.06, 0.02, 0.03), Color(0.28, 0.06, 0.04), Color(1.0, 0.44, 0.1), Color(0.44, 0.1, 0.05), Color(1.0, 0.72, 0.3)],
	"yalda": [Color(0.09, 0.01, 0.05), Color(0.3, 0.03, 0.13), Color(0.85, 0.16, 0.24), Color(0.5, 0.04, 0.2), Color(1.0, 0.7, 0.45)],
	"winter": [Color(0.03, 0.05, 0.13), Color(0.12, 0.2, 0.36), Color(0.72, 0.84, 1.0), Color(0.2, 0.34, 0.62), Color(0.92, 0.95, 1.0)],
}
## هر بارش: نقاشی، تعداد، رو به بالا؟، اندازه، تندی، رنگ.
const AIR: Dictionary = {
	"petal": {"art": "petal", "amount": 22, "up": false, "scale": Vector2(0.3, 0.75), "speed": Vector2(60, 110), "tint": Color(1, 1, 1, 0.9)},
	"leaf": {"art": "leaf", "amount": 18, "up": false, "scale": Vector2(0.4, 0.9), "speed": Vector2(70, 130), "tint": Color(1, 1, 1, 0.92)},
	"green": {"art": "green", "amount": 18, "up": false, "scale": Vector2(0.3, 0.75), "speed": Vector2(50, 100), "tint": Color(1, 1, 1, 0.88)},
	"snow": {"art": "dot", "amount": 46, "up": false, "scale": Vector2(0.12, 0.42), "speed": Vector2(60, 140), "tint": Color(0.95, 0.97, 1.0, 0.9)},
	"drop": {"art": "drop", "amount": 34, "up": false, "scale": Vector2(0.35, 0.8), "speed": Vector2(520, 760), "tint": Color(0.7, 0.95, 1.0, 0.55)},
	"spark": {"art": "dot", "amount": 40, "up": true, "scale": Vector2(0.08, 0.3), "speed": Vector2(110, 260), "tint": Color(1.0, 0.62, 0.22, 0.95)},
	"dot": {"art": "dot", "amount": 30, "up": true, "scale": Vector2(0.08, 0.26), "speed": Vector2(40, 100), "tint": Color(1.0, 0.86, 0.5, 0.85)},
}


static func colors(id: String) -> Array:
	return SKIES[ALL[id]["sky"]]


static func figure(id: String, card: String) -> Texture2D:
	return load("%scards/%s%s_fg.webp" % [ART, card, ALL[id]["art"]]) as Texture2D


static func back(id: String, card: String) -> Texture2D:
	var own: String = "%scards/%s%s_bg.jpg" % [ART, card, ALL[id]["art"]]
	return load(own if ResourceLoader.exists(own) else "%scards/%s_bg.jpg" % [ART, card]) as Texture2D


## پنج بخش داستان قهرمان: [{"title", "pages"}] به شکل شب‌های TaleReader.
static func story(id: String) -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORY))
	return (parsed as Dictionary).get(id, []) if parsed is Dictionary else []


## بارش مناسبت روی host؛ در «جلوه‌های سبک» چیزی نمی‌بارد (null).
static func rain(host: Node, id: String, area: Vector2, share: float = 1.0) -> CPUParticles2D:
	if SettingsStore.light():
		return null
	var look: Dictionary = AIR[ALL[id]["air"]]
	var up: bool = look["up"]
	var fast: Vector2 = look["speed"]
	var p: CPUParticles2D = CPUParticles2D.new()
	p.name = "OccasionAir"
	p.texture = load("%sfestival/weather_%s.webp" % [ART, look["art"]])
	p.amount = maxi(int(float(look["amount"]) * share), 4)
	p.lifetime = area.y * 1.25 / ((fast.x + fast.y) * 0.5)
	p.preprocess = p.lifetime
	p.position = Vector2(area.x * 0.5, area.y + 40.0 if up else -40.0)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(area.x * 0.6, 20)
	p.direction = Vector2(0.0 if look["art"] == "drop" else 0.18, -1.0 if up else 1.0)
	p.spread = 2.0 if look["art"] == "drop" else 14.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = fast.x
	p.initial_velocity_max = fast.y
	p.scale_amount_min = (look["scale"] as Vector2).x
	p.scale_amount_max = (look["scale"] as Vector2).y
	if look["art"] in ["petal", "leaf", "green"]:
		p.angle_max = 360.0
		p.angular_velocity_min = -70.0
		p.angular_velocity_max = 70.0
	p.color = look["tint"]
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.08, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	host.add_child(p)
	return p
