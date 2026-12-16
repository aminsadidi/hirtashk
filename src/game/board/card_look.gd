class_name CardLook
extends RefCounted
## ظاهر کارت: رنگ قاب بر پایه‌ی کمیابی و برچسب‌های فارسی دوره، نوع و کمیابی.

const RARITY_COLORS: Dictionary = {
	"common": Color(0.45, 0.55, 0.65),
	"rare": Color(0.2, 0.45, 0.85),
	"epic": Color(0.58, 0.3, 0.78),
	"legendary": Color(0.92, 0.7, 0.12),
}
const ERA_FA: Dictionary = {"myth": "اسطوره", "kings": "شاهان", "modern": "معاصر"}
const KIND_FA: Dictionary = {"hero": "قهرمان", "soldier": "سرباز"}
const RARITY_FA: Dictionary = {"common": "معمولی", "rare": "کمیاب", "epic": "حماسی", "legendary": "افسانه‌ای"}


## نسخه‌ای از قاب پایه با رنگ لبه‌ی کمیابی (قاب پایه دست نمی‌خورد).
static func framed(base: StyleBox, rarity: String) -> StyleBox:
	var style: StyleBox = base.duplicate()
	if style is StyleBoxFlat and RARITY_COLORS.has(rarity):
		(style as StyleBoxFlat).border_color = RARITY_COLORS[rarity]
	return style
