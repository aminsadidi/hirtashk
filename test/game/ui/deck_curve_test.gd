extends GdUnitTestSuite
## DeckCurve: کارت‌ها در ستون هزینه‌ی خود؛ ۰ در ستون ۱ و بیش از ۶ در ستون ۶+.


func test_bucket_counts_costs_and_clamps_edges() -> void:
	var costs: Array[int] = [1, 2, 2, 6, 9, 0, 4]
	assert_array(DeckCurve.bucket(costs)).is_equal([2, 2, 0, 1, 0, 2])


func test_set_costs_updates_counts() -> void:
	var curve: DeckCurve = auto_free(DeckCurve.new())
	add_child(curve)
	var costs: Array[int] = [3, 3, 5]
	curve.set_costs(costs)
	assert_array(curve.counts).is_equal([0, 0, 2, 0, 1, 0])
