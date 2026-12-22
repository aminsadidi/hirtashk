extends SceneTree
## لوح‌های تم را از شیدر Plaque عکس می‌گیرد: xvfb-run godot --path . --rendering-driver opengl3 -s tools/bake_plaques.gd

const DIR: String = "res://assets/ui/plaques/"
const BUTTON: Vector2 = Vector2(150, 78)
const PANEL: Vector2 = Vector2(150, 150)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var down: Dictionary = {"depth": 2.0, "gloss": 0.4}
	var red: Dictionary = {"face_top": Color(0.82, 0.2, 0.16), "face_bottom": Color(0.4, 0.04, 0.06), "side": Color(0.2, 0.01, 0.03)}
	var off: Dictionary = {"face_top": Color(0.21, 0.23, 0.34), "face_bottom": Color(0.13, 0.14, 0.23), "side": Color(0.06, 0.06, 0.12),
		"rim_light": Color(0.5, 0.52, 0.62), "rim_dark": Color(0.27, 0.28, 0.38), "gloss": 0.3, "depth": 4.0, "rim": 3.0, "inner_line": 0.0}
	var bright: Dictionary = {"face_top": Color(0.27, 0.4, 0.92), "face_bottom": Color(0.1, 0.15, 0.48)}
	var gold_bright: Dictionary = {"face_top": Color(1.0, 0.89, 0.5), "face_bottom": Color(0.95, 0.56, 0.12)}
	var frame: Dictionary = {"face_top": Color(0.075, 0.085, 0.25), "face_bottom": Color(0.035, 0.04, 0.14), "sunken": 0.0, "depth": 4.0,
		"scoop": 18.0, "rim": 3.0, "inner_line": 1.0}
	await _bake("gold", BUTTON, Plaque.Kind.GOLD, {})
	await _bake("gold_hover", BUTTON, Plaque.Kind.GOLD, gold_bright)
	await _bake("gold_down", BUTTON, Plaque.Kind.GOLD, down)
	await _bake("lapis", BUTTON, Plaque.Kind.LAPIS, {})
	await _bake("lapis_hover", BUTTON, Plaque.Kind.LAPIS, bright)
	await _bake("lapis_down", BUTTON, Plaque.Kind.LAPIS, down)
	await _bake("red", BUTTON, Plaque.Kind.LAPIS, red)
	await _bake("off", BUTTON, Plaque.Kind.LAPIS, off)
	await _bake("panel", PANEL, Plaque.Kind.TRAY, frame)
	var ready: Dictionary = frame.merged({"glow": 0.8, "rim": 4.0, "rim_light": Color(1.0, 0.93, 0.66), "rim_dark": Color(0.75, 0.48, 0.14),
		"face_top": Color(0.16, 0.13, 0.33), "face_bottom": Color(0.07, 0.05, 0.19)}, true)
	await _bake("panel_ready", PANEL, Plaque.Kind.TRAY, ready)
	await _bake("panel_boss", PANEL, Plaque.Kind.TRAY, ready.merged({"face_top": Color(0.36, 0.06, 0.09), "face_bottom": Color(0.13, 0.02, 0.05), "side": Color(0.1, 0.0, 0.02)}, true))
	quit()


func _bake(file: String, body: Vector2, look: Plaque.Kind, extra: Dictionary) -> void:
	var values: Dictionary = {"motif": 0.0} # نقش گره با کشیده شدن وسط عکس بدشکل می‌شود
	values.merge(extra, true)
	var full: Vector2 = body + Vector2(Plaque.PAD, Plaque.PAD) * 2.0
	var view: SubViewport = SubViewport.new()
	view.transparent_bg = true
	view.size = Vector2i(full * PlaqueBox.SCALE)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	await process_frame
	view.canvas_transform = Transform2D(0.0, Vector2.ONE * PlaqueBox.SCALE, 0.0, Vector2.ZERO)
	var plaque: Plaque = Plaque.make(look, values)
	view.add_child(plaque)
	plaque.size = full
	plaque.set_param("box", full)
	for i: int in 4:
		await process_frame
	var image: Image = view.get_texture().get_image()
	# پس‌زمینه‌ی شفاف رنگ را از پیش در آلفا ضرب می‌کند؛ برای رسم عادی برگردانده می‌شود
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var c: Color = image.get_pixel(x, y)
			if c.a > 0.0 and c.a < 1.0:
				image.set_pixel(x, y, Color(minf(c.r / c.a, 1.0), minf(c.g / c.a, 1.0), minf(c.b / c.a, 1.0), c.a))
	image.save_png(DIR + file + ".png")
	view.queue_free()
