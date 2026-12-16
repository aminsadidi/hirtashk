class_name RulesEngine
extends RefCounted
## نقطه‌ی ورود موتور قوانین (خالص و قطعی).


## فهرست خطاهای config؛ خالی = معتبر.
static func validate_config(config: MatchConfig) -> Array[String]:
	var errors: Array[String] = []
	if config.db == null:
		errors.append("db تعیین نشده")
		return errors
	if config.decks.size() != 2 or config.commanders.size() != 2:
		errors.append("decks و commanders باید دقیقاً ۲ عضو داشته باشند")
		return errors
	if config.start_hand < 0 or config.start_hand > MatchConfig.DECK_SIZE:
		errors.append("start_hand باید بین ۰ و %d باشد" % MatchConfig.DECK_SIZE)
	for p: int in 2:
		var deck: Array = config.decks[p]
		if deck.size() != MatchConfig.DECK_SIZE:
			errors.append("دک بازیکن %d باید %d کارت باشد (الان %d)" % [p, MatchConfig.DECK_SIZE, deck.size()])
		var seen: Dictionary = {}
		for id: Variant in deck:
			if not id is String or not config.db.cards.has(id):
				errors.append("کارت ناشناخته «%s» در دک بازیکن %d" % [id, p])
			elif seen.has(id):
				errors.append("کارت تکراری «%s» در دک بازیکن %d" % [id, p])
			else:
				seen[id] = true
		if not config.db.commanders.has(config.commanders[p]):
			errors.append("فرمانده ناشناخته «%s»" % config.commanders[p])
	for id: String in config.location_pool:
		if not config.db.locations.has(id):
			errors.append("سنگر ناشناخته «%s»" % id)
	if _location_candidates(config).size() < MatchConfig.LOCATION_COUNT:
		errors.append("حداقل %d سنگر لازم است" % MatchConfig.LOCATION_COUNT)
	return errors


## مسابقه‌ی جدید؛ اگر config نامعتبر باشد null (ابتدا validate_config را ببین).
static func new_match(config: MatchConfig, seed_value: int) -> MatchState:
	if not validate_config(config).is_empty():
		return null
	var s: MatchState = MatchState.new()
	s.seed_value = seed_value
	s.rng = Pcg32.new(seed_value)
	for p: int in 2:
		var ps: PlayerState = PlayerState.new()
		ps.commander_id = config.commanders[p]
		for id: String in config.decks[p]:
			var c: CardInstance = CardInstance.new()
			c.uid = s.next_uid
			s.next_uid += 1
			c.def_id = id
			c.owner = p
			c.power_base = (config.db.cards[id] as CardDef).power
			ps.deck.append(c)
		s.rng.shuffle(ps.deck)
		for i: int in config.start_hand:
			ps.hand.append(ps.deck.pop_front())
		s.players.append(ps)
	var pool: Array[String] = _location_candidates(config)
	s.rng.shuffle(pool)
	for i: int in MatchConfig.LOCATION_COUNT:
		var l: LocationState = LocationState.new()
		l.def_id = pool[i]
		s.locations.append(l)
	return s


static func _location_candidates(config: MatchConfig) -> Array[String]:
	var out: Array[String] = []
	if config.location_pool.is_empty():
		var keys: Array = config.db.locations.keys()
		keys.sort()
		for k: String in keys:
			out.append(k)
	else:
		out.assign(config.location_pool)
	return out
