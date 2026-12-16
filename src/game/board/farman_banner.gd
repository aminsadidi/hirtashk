class_name FarmanBanner
extends RefCounted
## بنر کوتاه «فرمان …!» هنگام اجرای فرمان.

const SHOW_SEC: float = 1.0


## متن بنر برای رویداد farman یا farman_fizzled.
static func text_for(e: GameEvent, db: ContentDb) -> String:
	if e.type == "farman_fizzled":
		return TranslationServer.translate("FARMAN_FIZZLED")
	var def: CommanderDef = db.commanders.get(String(e.data.get("commander", ""))) as CommanderDef
	return TranslationServer.translate("FARMAN_BANNER_FMT") % (def.name_fa if def != null else "")


## بنر وسط تخته می‌پرد و بعد از حدود یک ثانیه محو می‌شود.
static func show(host: Control, text: String) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 60
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.2, 0.95)
	style.set_border_width_all(4)
	style.border_color = Color(0.95, 0.78, 0.35)
	style.set_corner_radius_all(24)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 44)
	panel.add_child(label)
	host.add_child(panel)
	panel.reset_size()
	panel.position = (host.size - panel.size) / 2.0
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.5, 0.5)
	var tween: Tween = panel.create_tween()
	tween.tween_property(panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(SHOW_SEC - 0.55)
	tween.tween_property(panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(panel.queue_free)
