class_name CardLook
extends RefCounted
## ظاهر کارت: رنگ قاب بر پایه‌ی کمیابی و برچسب‌های فارسی دوره، نوع و کمیابی.

const RARITY_COLORS: Dictionary = {
	"common": Color(0.45, 0.55, 0.65),
	"rare": Color(0.2, 0.45, 0.85),
	"epic": Color(0.58, 0.3, 0.78),
	"legendary": Color(0.92, 0.7, 0.12),
}
const ERA_KEYS: Dictionary = {"myth": "CARD_ERA_MYTH", "kings": "CARD_ERA_KINGS", "modern": "CARD_ERA_MODERN"}
const KIND_KEYS: Dictionary = {"hero": "CARD_KIND_HERO", "soldier": "CARD_KIND_SOLDIER"}
const RARITY_KEYS: Dictionary = {"common": "CARD_RARITY_COMMON", "rare": "CARD_RARITY_RARE", "epic": "CARD_RARITY_EPIC", "legendary": "CARD_RARITY_LEGENDARY"}


## نسخه‌ای از قاب پایه با رنگ لبه‌ی کمیابی (قاب پایه دست نمی‌خورد).
static func framed(base: StyleBox, rarity: String) -> StyleBox:
	var style: StyleBox = base.duplicate()
	if style is StyleBoxFlat and RARITY_COLORS.has(rarity):
		(style as StyleBoxFlat).border_color = RARITY_COLORS[rarity]
	return style
