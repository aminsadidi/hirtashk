class_name FarmanBanner
extends RefCounted
## بنر کوتاه «فرمان …!» هنگام اجرای فرمان.

const COLOR: Color = Color(0.5, 0.7, 1.0)


## متن بنر برای رویداد farman یا farman_fizzled.
static func text_for(e: GameEvent, db: ContentDb) -> String:
	if e.type == "farman_fizzled":
		return TranslationServer.translate("FARMAN_FIZZLED")
	var def: CommanderDef = db.commanders.get(String(e.data.get("commander", ""))) as CommanderDef
	return TranslationServer.translate("FARMAN_BANNER_FMT") % (def.name_fa if def != null else "")


## نوار اریب لاجوردی فرمان از عرض صفحه می‌گذرد.
static func show(host: Control, text: String) -> void:
	Juice.sweep_banner(host, text, COLOR)
