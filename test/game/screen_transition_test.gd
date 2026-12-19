extends GdUnitTestSuite
## ScreenTransition: درخواست دوم در میانه‌ی گذار گذار تازه نمی‌سازد و فقط مقصد را عوض می‌کند.


func test_second_request_only_retargets() -> void:
	var tree: SceneTree = get_tree()
	var running: ScreenTransition = ScreenTransition.new()
	running.target = "res://a.tscn"
	tree.root.add_child(running)
	ScreenTransition.go(tree, "res://b.tscn")
	var count: int = tree.root.get_children().filter(func(c: Node) -> bool: return c is ScreenTransition).size()
	assert_int(count).is_equal(1)
	assert_str(running.target).is_equal("res://b.tscn")
	running.free()
