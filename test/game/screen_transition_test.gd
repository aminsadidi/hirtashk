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


## لمس «انصراف» درست بعد از باز شدن صفحه: صحنه عوض شده ولی کاشی‌ها هنوز کنار نرفته‌اند.
func test_request_while_revealing_covers_again() -> void:
	var tree: SceneTree = get_tree()
	var running: ScreenTransition = ScreenTransition.new()
	tree.root.add_child(running)
	running._run()
	running.swapped = true
	ScreenTransition.go(tree, "res://b.tscn")
	assert_str(running.target).is_equal("res://b.tscn")
	assert_bool(running.swapped).is_false() # دوباره می‌پوشاند و بعد صحنه را عوض می‌کند
	running.free()
