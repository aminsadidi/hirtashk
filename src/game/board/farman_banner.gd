class_name FarmanBanner
extends RefCounted
## بنر کوتاه «فرمان …!» هنگام اجرای فرمان.

const COLOR: Color = Color(0.5, 0.7, 1.0)


## متن بنر برای رویداد farman یا farman_fizzled.
static func text_for(e: GameEvent, db: ContentDb) -> String:
	if e.type == "farman_fizzled":
		return TranslationServer.translate("FARMAN_FIZZLED")
	var def: CommanderDef = db.commanders.get(String(e.data.get("commander", ""))) as CommanderDef
	var key: String = "FARMAN_BANNER_FMT" if int(e.data.get("player", 0)) == 0 else "FARMAN_BANNER_OPP_FMT"
	return TranslationServer.translate(key) % (def.name_fa if def != null else "")


## فرمان حریف چه کرد؛ "" برای فرمان خود بازیکن یا فرمان بی‌اثر.
static func note_for(e: GameEvent, db: ContentDb) -> String:
	if e.type != "farman" or int(e.data.get("player", 0)) == 0:
		return ""
	var def: CommanderDef = db.commanders.get(String(e.data.get("commander", ""))) as CommanderDef
	return TranslationServer.translate("FARMAN_DID_" + def.id.to_upper()) if def != null else ""


## نوار اریب لاجوردی فرمان از عرض صفحه می‌گذرد.
static func show(host: Control, text: String, note: String = "") -> void:
	Juice.sweep_banner(host, text, COLOR, note)
