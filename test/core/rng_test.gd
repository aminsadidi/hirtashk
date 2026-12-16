extends GdUnitTestSuite

const EXPECTED: Array[int] = [0xa15c02b7, 0x7b47f409, 0xba1d3330, 0x83d2f293, 0xbfa4784b, 0xcbed606e]


func test_matches_official_pcg32_demo() -> void:
	var rng: Pcg32 = Pcg32.new(42, 54)
	for expected: int in EXPECTED:
		assert_int(rng.next_u32()).is_equal(expected)


func test_same_seed_same_sequence() -> void:
	var a: Pcg32 = Pcg32.new(7, 54)
	var b: Pcg32 = Pcg32.new(7, 54)
	for i: int in 100:
		assert_int(a.next_u32()).is_equal(b.next_u32())


func test_different_seed_differs() -> void:
	assert_int(Pcg32.new(1).next_u32()).is_not_equal(Pcg32.new(2).next_u32())


func test_range_int_in_bounds() -> void:
	var rng: Pcg32 = Pcg32.new(123)
	var seen: Dictionary = {}
	for i: int in 10000:
		var v: int = rng.range_int(-3, 4)
		assert_bool(v >= -3 and v <= 4).is_true()
		seen[v] = true
	assert_int(seen.size()).is_equal(8)


func test_range_int_single_value() -> void:
	assert_int(Pcg32.new(5).range_int(9, 9)).is_equal(9)


func test_shuffle_deterministic_and_permutation() -> void:
	var a: Array = range(12)
	var b: Array = range(12)
	Pcg32.new(99).shuffle(a)
	Pcg32.new(99).shuffle(b)
	assert_array(a).is_equal(b)
	var sorted: Array = a.duplicate()
	sorted.sort()
	assert_array(sorted).is_equal(range(12))
	assert_array(a).is_not_equal(range(12))


func test_shuffle_trivial_arrays() -> void:
	var empty: Array = []
	Pcg32.new(1).shuffle(empty)
	assert_array(empty).is_empty()
	var one: Array = [1]
	Pcg32.new(1).shuffle(one)
	assert_array(one).is_equal([1])


func test_dict_roundtrip_continues_sequence() -> void:
	var a: Pcg32 = Pcg32.new(42, 54)
	a.next_u32()
	var b: Pcg32 = Pcg32.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	for i: int in 20:
		assert_int(b.next_u32()).is_equal(a.next_u32())
