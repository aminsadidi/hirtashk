extends SceneTree
## همه‌ی صفحه‌ها را باز می‌کند و زیر وسط هر دکمه‌ی دیده‌شده نگاه می‌کند: لمس واقعاً به همان دکمه می‌رسد، یا چیزی رویش است؟
## تستی که فقط سیگنال pressed می‌فرستد چنین خطایی را نمی‌بیند.
## اجرا: godot --headless --path . -s res://tools/touch_check.gd -- 720 1600 [بخش] [از چند بخش]

const WAIT: float = 1.6
const PARTS: Array[String] = ["board_card.tscn", "card_zoom.tscn", "content_card_factory.tscn", "location_column.tscn", "menu_background.tscn",
	"launch.tscn"] # پرده‌ی آغاز روی همه‌چیز می‌ماند
## پنجره‌هایی که حق دارند روی دکمه‌ها باشند؛ پس از دیدن خودشان کنار می‌روند.
const COVERS: Array[String] = ["DailyOverlay", "Coach", "BoonOffer"]

var _bad: int = 0
var _seen: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var part: int = int(args[2]) if args.size() > 3 else 0
	var parts: int = int(args[3]) if args.size() > 3 else 1
	await process_frame
	root.size = Vector2i(int(args[0]), int(args[1]))
	await process_frame
	var all: Array[String] = _scenes("res://scenes")
	for i: int in all.size():
		if i % parts != part or change_scene_to_file(all[i]) != OK:
			continue
		await create_timer(WAIT).timeout
		if current_scene == null:
			continue
		for n: Node in current_scene.find_children("*", "Control", true, false):
			if COVERS.has(str(n.name)):
				(n as Control).visible = false
		await process_frame
		_look(all[i].get_file())
		if current_scene is MainMenu:
			for page: int in [0, 2]: # کارت‌ها، فروشگاه
				current_scene.call("go_to_page", page, false)
				await create_timer(WAIT).timeout
				_look("main_menu page %d" % page)
			await _look_at_cards(current_scene.get("_cards") as Node)
	print("TOUCH size ", root.get_visible_rect().size, " buttons ", _seen, " covered ", _bad)
	quit(1 if _bad > 0 else 0)


## دسته، ویرایش دسته و پنجره‌ی یک کارت.
func _look_at_cards(cards: Node) -> void:
	current_scene.call("go_to_page", 0, false)
	cards.call("open_deck")
	await create_timer(0.6).timeout
	_look("deck")
	var deck: DeckView = cards.get("deck_view") as DeckView
	deck.set_editing(true)
	await create_timer(0.6).timeout
	_look("deck editing")
	deck.set_editing(false)


func _scenes(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn") and not PARTS.has(f):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_scenes(dir.path_join(d)))
	return out


func _look(place: String) -> void:
	var view: Rect2 = root.get_visible_rect()
	for n: Node in root.find_children("*", "BaseButton", true, false):
		if not is_instance_valid(n):
			continue
		var b: BaseButton = n as BaseButton
		if not b.is_visible_in_tree() or b.disabled or b.size.x < 1.0 or b.get_viewport() != root:
			continue
		var at: Vector2 = b.get_global_transform_with_canvas() * (b.size / 2.0)
		if not view.has_point(at) or not _shown_at(b, at):
			continue
		_seen += 1
		var move: InputEventMouseMotion = InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		root.push_input(move)
		var hit: Control = root.gui_get_hovered_control()
		if hit == b or (hit != null and (b.is_ancestor_of(hit) or hit.is_ancestor_of(b)) and _lets_through(hit, b)):
			continue
		_bad += 1
		print("COVERED ", place, " ", current_scene.get_path_to(b), " ", str(b.get("text")).left(20), " by ", current_scene.get_path_to(hit) if hit != null else "nothing")


## فرزندی که لمس را نگه می‌دارد دکمه را خاموش می‌کند؛ پدر فقط وقتی درست است که خود دکمه لمس را به او سپرده باشد (TapScroll).
func _lets_through(hit: Control, b: BaseButton) -> bool:
	if hit.is_ancestor_of(b):
		return b.mouse_filter == Control.MOUSE_FILTER_IGNORE
	return hit.mouse_filter != Control.MOUSE_FILTER_STOP


## دکمه‌ای که از فهرست لغزان بیرون است الان لمس نمی‌شود.
func _shown_at(b: Control, at: Vector2) -> bool:
	var p: Node = b.get_parent()
	while p is Control:
		var c: Control = p as Control
		if (p is ScrollContainer or c.clip_contents) and not (c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)).has_point(at):
			return false
		p = p.get_parent()
	return true
