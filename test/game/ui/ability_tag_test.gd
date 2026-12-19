extends GdUnitTestSuite
## قرص کلیدواژه و متن توانایی؛ کارت بی‌توانایی جای خالی نمی‌گذارد.


func _labels() -> Array[Label]:
	var column: VBoxContainer = auto_free(VBoxContainer.new())
	var text: Label = Label.new()
	column.add_child(text)
	return [AbilityTag.make_before(text), text]


func test_keyword_goes_in_the_pill_and_rest_in_the_text() -> void:
	var labels: Array[Label] = _labels()
	AbilityTag.show(labels[0], labels[1], "ورود: یک کارت بکش")
	assert_str(labels[0].text).is_equal("ورود")
	assert_bool((labels[0].get_parent() as Control).visible).is_true()
	assert_str(labels[1].text).is_equal("یک کارت بکش")


func test_card_without_ability_says_so_instead_of_a_blank() -> void:
	var labels: Array[Label] = _labels()
	AbilityTag.show(labels[0], labels[1], "")
	assert_bool((labels[0].get_parent() as Control).visible).is_false()
	assert_str(labels[1].text).is_equal(tr(AbilityTag.NO_ABILITY_KEY))
	assert_str(labels[1].text).is_not_empty()
