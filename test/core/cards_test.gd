extends GdUnitTestSuite
## کار ۰۹: حداقل یک تست برای هر کارت جدید (۲۷ کارت) + بازگشت یک‌باره‌ی جاویدان.


func _none() -> Array[PlayAction]:
	return []


func _play(items: Array) -> Array[PlayAction]:
	## items = [[uid, loc], ...]
	var out: Array[PlayAction] = []
	for it: Array in items:
		out.append(PlayAction.make(it[0], it[1]))
	return out


func _mk(s: MatchState, p: int, def_id: String) -> CardInstance:
	var c: CardInstance = CardInstance.new()
	c.uid = s.next_uid
	s.next_uid += 1
	c.def_id = def_id
	c.owner = p
	c.power_base = (s.db.cards[def_id] as CardDef).power
	return c


## کارت جدید مستقیم روی زمین (رو شده).
func _put(s: MatchState, p: int, def_id: String, loc: int) -> CardInstance:
	var c: CardInstance = _mk(s, p, def_id)
	s.locations[loc].cards[p].append(c)
	return c


## کارت جدید در دست.
func _give(s: MatchState, p: int, def_id: String) -> CardInstance:
	var c: CardInstance = _mk(s, p, def_id)
	s.players[p].hand.append(c)
	return c


func _ctx(s: MatchState, source: CardInstance, loc: int) -> EffectContext:
	var ctx: EffectContext = EffectContext.new()
	ctx.state = s
	ctx.source = source
	ctx.owner = source.owner
	ctx.location = loc
	return ctx


func _rich(s: MatchState) -> void:
	for p: PlayerState in s.players:
		p.farr = 10


## یک نوبت بدون حرکت (فقط recompute پایدار/پیوند).
func _settle(s: MatchState) -> MatchState:
	return RulesEngine.resolve_turn(s, _none(), _none()).state


func _pw(s: MatchState, p: int, c: CardInstance) -> int:
	return RulesEngine.board_card(s, p, c.uid).power()


# --- اسطوره ---

func test_tahmineh_discounts_sohrab_in_hand() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	var t: CardInstance = _give(s, 0, "tahmineh")
	var sohrab: CardInstance = _give(s, 0, "sohrab")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[t.uid, 0]]), _none())
	assert_str(r.error).is_empty()
	var inhand: CardInstance = RulesEngine.find_in(r.state.players[0].hand, sohrab.uid)
	assert_int(RulesEngine.card_cost(r.state, inhand)).is_equal(3)


## تهمینه و سهراب در یک نوبت: سهراب همان‌جا یک فرّ ارزان‌تر است.
func test_tahmineh_discounts_sohrab_in_the_same_turn() -> void:
	var s: MatchState = TestFixture.plain_board(5)
	var t: CardInstance = _give(s, 0, "tahmineh")
	var sohrab: CardInstance = _give(s, 0, "sohrab")
	s.players[0].farr = 5
	assert_str(RulesEngine.validate_actions(s, 0, _play([[t.uid, 0], [sohrab.uid, 0]]))).is_empty()
	assert_str(RulesEngine.validate_actions(s, 0, _play([[sohrab.uid, 0], [t.uid, 0]]))).is_equal("over_budget")


func test_simorgh_returns_first_destroyed_card_to_hand_once() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var simorgh: CardInstance = _put(s, 0, "simorgh", 1)
	var a: CardInstance = _put(s, 0, "kaveh", 0)
	var b: CardInstance = _put(s, 0, "chapar", 0)
	var ctx: EffectContext = _ctx(s, simorgh, 1)
	DestroyEffect.destroy(ctx, a)
	assert_array(s.players[0].hand).contains([a])
	assert_array(s.players[0].graveyard).is_empty()
	DestroyEffect.destroy(ctx, b)
	assert_array(s.players[0].graveyard).contains([b])
	assert_array(s.players[0].hand).not_contains([b])


func test_sohrab_minus_four_with_enemy_rostam_here() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var sohrab: CardInstance = _put(s, 0, "sohrab", 0)
	_put(s, 1, "rostam", 0)
	assert_int(_pw(_settle(s), 0, sohrab)).is_equal(3)
	var s2: MatchState = TestFixture.plain_board(3)
	var sohrab2: CardInstance = _put(s2, 0, "sohrab", 0)
	_put(s2, 1, "rostam", 1)
	assert_int(_pw(_settle(s2), 0, sohrab2)).is_equal(7)


func test_fereydun_hits_strongest_enemy_here() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	var strong: CardInstance = _put(s, 1, "rakhsh", 0)
	var weak: CardInstance = _put(s, 1, "chapar", 0)
	var f: CardInstance = _give(s, 0, "fereydun")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[f.uid, 0]]), _none())
	assert_int(_pw(r.state, 1, strong)).is_equal(0)
	assert_int(_pw(r.state, 1, weak)).is_equal(1)


func test_arash_zeroes_self_and_buffs_other_allies() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	var ally: CardInstance = _put(s, 0, "kaveh", 0)
	var other: CardInstance = _put(s, 0, "kaveh", 1)
	var a: CardInstance = _give(s, 0, "arash")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[a.uid, 0]]), _none())
	assert_int(_pw(r.state, 0, a)).is_equal(0)
	assert_int(_pw(r.state, 0, ally)).is_equal(5)
	assert_int(_pw(r.state, 0, other)).is_equal(1)


func test_ayyar_plus_one_if_no_other_card_next_turn() -> void:
	var s: MatchState = TestFixture.plain_board(2)
	var ay: CardInstance = _give(s, 0, "ayyar")
	var base: int = ay.power_base
	var s1: MatchState = RulesEngine.resolve_turn(s, _play([[ay.uid, 0]]), _none()).state
	assert_int(_pw(s1, 0, ay)).is_equal(base)
	var s2: MatchState = RulesEngine.begin_turn(s1).state
	var s3: MatchState = RulesEngine.resolve_turn(s2, _none(), _none()).state
	assert_int(_pw(s3, 0, ay)).is_equal(base + 1)


func test_ayyar_no_bonus_if_other_card_played_here() -> void:
	var s: MatchState = TestFixture.plain_board(2)
	var ay: CardInstance = _give(s, 0, "ayyar")
	var s1: MatchState = RulesEngine.resolve_turn(s, _play([[ay.uid, 0]]), _none()).state
	var s2: MatchState = RulesEngine.begin_turn(s1).state
	_rich(s2)
	var other: CardInstance = _give(s2, 0, "chapar")
	var s3: MatchState = RulesEngine.resolve_turn(s2, _play([[other.uid, 0]]), _none()).state
	assert_int(_pw(s3, 0, ay)).is_equal(ay.power_base) # بدون +۲


func test_alborz_archer_hits_enemy_here() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var foe: CardInstance = _put(s, 1, "rakhsh", 0)
	var far: CardInstance = _put(s, 1, "javidan", 1)
	var a: CardInstance = _give(s, 0, "alborz_archer")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[a.uid, 0]]), _none())
	assert_int(_pw(r.state, 1, foe)).is_equal(2)
	assert_int(_pw(r.state, 1, far)).is_equal(3)


func test_zurkhaneh_pahlavan_bonus_next_to_myth_hero() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var z: CardInstance = _put(s, 0, "zurkhaneh_pahlavan", 0)
	_put(s, 0, "rakhsh", 0)
	_put(s, 0, "shah_abbas", 1)
	var z2: CardInstance = _put(s, 0, "zurkhaneh_pahlavan", 1)
	var r: MatchState = _settle(s)
	assert_int(_pw(r, 0, z)).is_equal(4)
	assert_int(_pw(r, 0, z2)).is_equal(2)


func test_divband_destroys_one_power_enemy_only() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	var one: CardInstance = _put(s, 1, "chapar", 0)
	var big: CardInstance = _put(s, 1, "rakhsh", 0)
	var d: CardInstance = _give(s, 0, "divband")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[d.uid, 0]]), _none())
	assert_array(r.state.players[1].graveyard.map(func(c: CardInstance) -> int: return c.uid)).contains_exactly([one.uid])
	assert_object(RulesEngine.board_card(r.state, 1, big.uid)).is_not_null()


# --- شاهان ---

func test_yaqub_leys_plus_three_when_behind() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	_put(s, 1, "sohrab", 0)
	var y: CardInstance = _give(s, 0, "yaqub_leys")
	var y2: CardInstance = _give(s, 0, "yaqub_leys")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[y.uid, 0], [y2.uid, 1]]), _none())
	assert_int(_pw(r.state, 0, y)).is_equal(7)
	assert_int(_pw(r.state, 0, y2)).is_equal(4)


func test_shapur_returns_enemy_card_to_its_hand() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	var foe: CardInstance = _put(s, 1, "rakhsh", 0)
	var sh: CardInstance = _give(s, 0, "shapur")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[sh.uid, 0]]), _none())
	assert_object(RulesEngine.board_card(r.state, 1, foe.uid)).is_null()
	assert_array(r.state.players[1].hand.map(func(c: CardInstance) -> int: return c.uid)).contains([foe.uid])


func test_anushirvan_protects_own_cards_here_from_power_loss() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	var an: CardInstance = _put(s, 0, "anushirvan", 0)
	var ally: CardInstance = _put(s, 0, "rakhsh", 0)
	var archer: CardInstance = _give(s, 1, "alborz_archer")
	var r: TurnResult = RulesEngine.resolve_turn(s, _none(), _play([[archer.uid, 0]]))
	assert_int(_pw(r.state, 0, an)).is_equal(5)
	assert_int(_pw(r.state, 0, ally)).is_equal(3)


func test_ariobarzan_limits_enemy_to_two_cards_here() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	_put(s, 0, "ariobarzan", 0)
	assert_int(RulesEngine.location_capacity(s, 0, 1)).is_equal(2)
	assert_int(RulesEngine.location_capacity(s, 0, 0)).is_equal(4)
	var a: CardInstance = _give(s, 1, "chapar")
	var b: CardInstance = _give(s, 1, "kaveh")
	var c: CardInstance = _give(s, 1, "alborz_archer")
	assert_str(RulesEngine.validate_actions(s, 1, _play([[a.uid, 0], [b.uid, 0]]))).is_empty()
	assert_str(RulesEngine.validate_actions(s, 1, _play([[a.uid, 0], [b.uid, 0], [c.uid, 0]]))).is_equal("location_full")


func test_nader_shah_moves_enemy_card_to_other_location() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	var foe: CardInstance = _put(s, 1, "rakhsh", 0)
	var n: CardInstance = _give(s, 0, "nader_shah")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[n.uid, 0]]), _none())
	assert_int(RulesEngine.location_of_uid(r.state, 1, foe.uid)).is_not_equal(0)
	assert_int(RulesEngine.location_of_uid(r.state, 1, foe.uid)).is_greater(-1)


func test_kourosh_buffs_own_cards_here() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_put(s, 0, "kourosh", 0)
	var here: CardInstance = _put(s, 0, "chapar", 0)
	var away: CardInstance = _put(s, 0, "chapar", 1)
	var foe: CardInstance = _put(s, 1, "chapar", 0)
	var r: MatchState = _settle(s)
	assert_int(_pw(r, 0, here)).is_equal(2)
	assert_int(_pw(r, 0, away)).is_equal(1)
	assert_int(_pw(r, 1, foe)).is_equal(1)


func test_persepolis_architect_adds_slot_for_owner() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	var arch: CardInstance = _give(s, 0, "persepolis_architect")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[arch.uid, 0]]), _none())
	assert_int(RulesEngine.location_capacity(r.state, 0, 0)).is_equal(5)
	assert_int(RulesEngine.location_capacity(r.state, 0, 1)).is_equal(4)
	assert_int(RulesEngine.location_capacity(r.state, 1, 0)).is_equal(4)


func test_sasanian_rider_moves_to_emptiest_location_and_gains_one() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	_put(s, 0, "kaveh", 0)
	_put(s, 0, "chapar", 0)
	_put(s, 0, "kaveh", 1)
	var rider: CardInstance = _give(s, 0, "sasanian_rider")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[rider.uid, 0]]), _none())
	assert_int(RulesEngine.location_of_uid(r.state, 0, rider.uid)).is_equal(2)
	assert_int(_pw(r.state, 0, rider)).is_equal(5)


func test_elephant_rider_plain_eight() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var e: CardInstance = _put(s, 0, "elephant_rider", 0)
	assert_int((s.db.cards["elephant_rider"] as CardDef).abilities.size()).is_equal(0)
	assert_int(_pw(_settle(s), 0, e)).is_equal(8)


func test_javidan_revives_once_with_power_one() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var j: CardInstance = _put(s, 0, "javidan", 0)
	var ctx: EffectContext = _ctx(s, j, 0)
	DestroyEffect.destroy(ctx, j)
	assert_int(RulesEngine.location_of_uid(s, 0, j.uid)).is_equal(0)
	assert_int(j.power()).is_equal(1)
	assert_array(s.players[0].graveyard).is_empty()
	DestroyEffect.destroy(ctx, j)
	assert_int(RulesEngine.location_of_uid(s, 0, j.uid)).is_equal(-1)
	assert_array(s.players[0].graveyard).contains([j])


# --- معاصر ---

func test_qaem_magham_discounts_next_turn_total() -> void:
	var s: MatchState = TestFixture.plain_board(2)
	var q: CardInstance = _give(s, 0, "qaem_magham")
	var s1: MatchState = RulesEngine.resolve_turn(s, _play([[q.uid, 0]]), _none()).state
	assert_int(s1.players[0].discount).is_equal(1)
	var s2: MatchState = RulesEngine.begin_turn(s1).state
	var a: CardInstance = _give(s2, 0, "rakhsh")
	var b: CardInstance = _give(s2, 0, "topchi")
	s2.players[0].farr = 5
	var acts: Array[PlayAction] = _play([[a.uid, 0], [b.uid, 1]])
	assert_str(RulesEngine.validate_actions(s2, 0, acts)).is_empty()
	var s3: MatchState = RulesEngine.resolve_turn(s2, acts, _none()).state
	assert_int(s3.players[0].discount).is_equal(0)


func test_qaem_magham_discount_is_spent_on_the_next_card_of_the_same_turn() -> void:
	var s: MatchState = TestFixture.plain_board(4)
	var q: CardInstance = _give(s, 0, "qaem_magham")
	var four: CardInstance = _give(s, 0, "topchi")
	var one: CardInstance = _give(s, 0, "chapar")
	s.players[0].farr = 4
	assert_str(RulesEngine.validate_actions(s, 0, _play([[four.uid, 0], [q.uid, 0]]))).is_equal("over_budget")
	assert_str(RulesEngine.validate_actions(s, 0, _play([[q.uid, 0], [four.uid, 0], [one.uid, 0]]))).is_equal("over_budget")
	var acts: Array[PlayAction] = _play([[q.uid, 0], [four.uid, 1]])
	var r: TurnResult = RulesEngine.resolve_turn(s, acts, _none())
	assert_str(r.error).is_empty()
	assert_int(r.state.players[0].discount).is_equal(0) # همین نوبت خرج شد
	s.players[0].farr = 5
	assert_int(RulesEngine.resolve_turn(s, _play([[four.uid, 1], [q.uid, 0]]), _none()).state.players[0].discount).is_equal(1)


func test_the_architect_slot_can_be_used_in_the_same_turn() -> void:
	var s: MatchState = TestFixture.plain_board(4)
	for id: String in ["chapar", "kaveh", "rakhsh"]:
		_put(s, 0, id, 0)
	s.players[0].farr = 9
	var a: CardInstance = _give(s, 0, "persepolis_architect")
	var b: CardInstance = _give(s, 0, "takhti")
	assert_str(RulesEngine.validate_actions(s, 0, _play([[b.uid, 0], [a.uid, 0]]))).is_equal("location_full")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[a.uid, 0], [b.uid, 0]]), _none())
	assert_str(r.error).is_empty()
	assert_int(r.state.locations[0].cards[0].size()).is_equal(5)


## تنگه‌ی پارس تا رو نشده چهار خانه دارد؛ وگرنه پیش از نوبتش لو می‌رفت.
func test_a_hidden_location_has_four_slots() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	s.locations[2].def_id = "tange_pars"
	assert_int(RulesEngine.location_capacity(s, 2, 0)).is_equal(3)
	s.locations[2].revealed = false
	assert_int(RulesEngine.location_capacity(s, 2, 0)).is_equal(4)


func test_bagher_khan_bonds_with_sattar_khan() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var bagher: CardInstance = _put(s, 0, "bagher_khan", 0)
	var sattar: CardInstance = _put(s, 0, "sattar_khan", 0)
	var lone: CardInstance = _put(s, 0, "bagher_khan", 1)
	var r: MatchState = _settle(s)
	assert_int(_pw(r, 0, bagher)).is_equal(5)
	assert_int(_pw(r, 0, sattar)).is_equal(4)
	assert_int(_pw(r, 0, lone)).is_equal(3)


func test_takhti_buffs_weakest_own_card_in_each_location() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	var weak0: CardInstance = _put(s, 0, "chapar", 0)
	var strong0: CardInstance = _put(s, 0, "rakhsh", 0)
	var only1: CardInstance = _put(s, 0, "javidan", 1)
	var foe: CardInstance = _put(s, 1, "chapar", 0)
	var t: CardInstance = _give(s, 0, "takhti")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[t.uid, 2]]), _none())
	assert_int(_pw(r.state, 0, weak0)).is_equal(2)
	assert_int(_pw(r.state, 0, strong0)).is_equal(3)
	assert_int(_pw(r.state, 0, only1)).is_equal(4)
	assert_int(_pw(r.state, 1, foe)).is_equal(1)


func test_mirza_kuchak_khan_plus_three_in_forest() -> void:
	var s: MatchState = TestFixture.empty_board(3, ["gilan_forest", "plain_a", "plain_b"])
	var in_forest: CardInstance = _put(s, 0, "mirza_kuchak_khan", 0)
	var elsewhere: CardInstance = _put(s, 0, "mirza_kuchak_khan", 1)
	var r: MatchState = _settle(s)
	assert_int(_pw(r, 0, in_forest)).is_equal(7)
	assert_int(_pw(r, 0, elsewhere)).is_equal(4)


func test_raisali_delvari_plus_three_on_coast() -> void:
	var s: MatchState = TestFixture.empty_board(3, ["persian_gulf", "plain_a", "plain_b"])
	var coast: CardInstance = _put(s, 0, "raisali_delvari", 0)
	var inland: CardInstance = _put(s, 0, "raisali_delvari", 1)
	var r: MatchState = _settle(s)
	assert_int(_pw(r, 0, coast)).is_equal(7)
	assert_int(_pw(r, 0, inland)).is_equal(4)


func test_bibi_maryam_buffs_own_soldiers_here_only() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	var soldier: CardInstance = _put(s, 0, "chapar", 0)
	var hero: CardInstance = _put(s, 0, "kaveh", 0)
	var far: CardInstance = _put(s, 0, "chapar", 1)
	var foe: CardInstance = _put(s, 1, "chapar", 0)
	var b: CardInstance = _give(s, 0, "bibi_maryam")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[b.uid, 0]]), _none())
	assert_int(_pw(r.state, 0, soldier)).is_equal(2)
	assert_int(_pw(r.state, 0, hero)).is_equal(1)
	assert_int(_pw(r.state, 0, far)).is_equal(1)
	assert_int(_pw(r.state, 1, foe)).is_equal(1)


func test_jangali_fighter_bonds_with_mirza_kuchak_khan() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	var j: CardInstance = _put(s, 0, "jangali_fighter", 0)
	_put(s, 0, "mirza_kuchak_khan", 0)
	var alone: CardInstance = _put(s, 0, "jangali_fighter", 1)
	var r: MatchState = _settle(s)
	assert_int(_pw(r, 0, j)).is_equal(3)
	assert_int(_pw(r, 0, alone)).is_equal(1)


func test_mashruteh_fadai_plus_two_with_sattar_or_bagher_on_board() -> void:
	var s: MatchState = TestFixture.plain_board(3)
	_rich(s)
	_put(s, 0, "bagher_khan", 1)
	var f: CardInstance = _give(s, 0, "mashruteh_fadai")
	var r: TurnResult = RulesEngine.resolve_turn(s, _play([[f.uid, 0]]), _none())
	assert_int(_pw(r.state, 0, f)).is_equal(4)
	var s2: MatchState = TestFixture.plain_board(3)
	_rich(s2)
	var f2: CardInstance = _give(s2, 0, "mashruteh_fadai")
	var r2: TurnResult = RulesEngine.resolve_turn(s2, _play([[f2.uid, 0]]), _none())
	assert_int(_pw(r2.state, 0, f2)).is_equal(2)


func test_tangestani_rifleman_plus_two_on_coast() -> void:
	var s: MatchState = TestFixture.empty_board(3, ["persian_gulf", "plain_a", "plain_b"])
	var coast: CardInstance = _put(s, 0, "tangestani_rifleman", 0)
	var inland: CardInstance = _put(s, 0, "tangestani_rifleman", 1)
	var r: MatchState = _settle(s)
	assert_int(_pw(r, 0, coast)).is_equal(5)
	assert_int(_pw(r, 0, inland)).is_equal(3)
