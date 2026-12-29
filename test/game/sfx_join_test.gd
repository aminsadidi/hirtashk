extends GdUnitTestSuite
## صدایی که پیش از رسیدن به درخت پاک شود نباید به درخت برسد (گره‌ی پاک‌شده در درخت = افتادن بازی).


func test_node_freed_before_the_end_of_the_frame_never_joins() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var node: Node = Node.new()
	node.name = "NeverJoins"
	Sfx.join_later(tree, node)
	node.free()
	await await_idle_frame()
	assert_object(tree.root.get_node_or_null("NeverJoins")).is_null() # نه شمار فرزندها: گره‌های تست‌های دیگر هم می‌آیند و می‌روند


func test_node_queued_for_deletion_never_joins() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var node: Node = Node.new()
	var joined: Array[bool] = [false]
	node.tree_entered.connect(func() -> void: joined[0] = true)
	Sfx.join_later(tree, node)
	node.queue_free()
	await await_idle_frame()
	assert_bool(joined[0]).is_false()


func test_living_node_joins_at_the_end_of_the_frame() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var node: Node = auto_free(Node.new())
	Sfx.join_later(tree, node)
	assert_bool(node.is_inside_tree()).is_false()
	await await_idle_frame()
	assert_bool(node.is_inside_tree()).is_true()


## همه‌ی اضافه‌کردن‌های آخر فریم باید از join_later بگذرند.
func test_no_script_defers_add_child_directly() -> void:
	var bad: Array[String] = []
	var dirs: Array[String] = ["res://src", "res://scenes"]
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for d: String in DirAccess.get_directories_at(dir):
			dirs.append(dir.path_join(d))
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				for line: String in FileAccess.get_file_as_string(dir.path_join(f)).split("\n"):
					if line.contains("add_child.call_deferred(") and not line.strip_edges().begins_with("#"):
						bad.append(f)
	assert_array(bad).is_empty()
