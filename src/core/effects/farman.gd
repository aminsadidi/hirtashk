class_name Farman
extends RefCounted
## فرمان فرمانده: یک بار در هر مسابقه، رایگان، بعد از رو شدن همه‌ی کارت‌های نوبت. ترتیب: docs/engine-spec.md.


## فرمان هیرتاشک از نامه‌ی مجهز می‌آید (letter_id خالی = فرمان پیش‌فرض در data/commanders).
static func ability(s: MatchState, p: int) -> Dictionary:
	var ps: PlayerState = s.players[p]
	if ps.commander_id == "hirtashk" and s.db.letters.has(ps.letter_id):
		return (s.db.letters[ps.letter_id] as LetterDef).farman
	return (s.db.commanders[ps.commander_id] as CommanderDef).farman


## کد خطا یا "". played = uid -> سنگرِ کارت‌هایی که بازیکن همین نوبت می‌گذارد.
static func validate(s: MatchState, p: int, a: PlayAction, played: Dictionary, per_loc: Array[int], more_slots: Array[int], hand_after: int) -> String:
	var ps: PlayerState = s.players[p]
	if ps.farman_used:
		return "farman_used"
	var ab: Dictionary = ability(s, p)
	var target: String = ab.get("target", "")
	match target:
		"chosen_card_mine":
			var loc: int = played.get(a.card_uid, RulesEngine.location_of_uid(s, p, a.card_uid))
			if loc < 0:
				return "bad_target"
			if ab["effect"] == "move":
				if a.location < 0 or a.location >= s.locations.size() or a.location == loc:
					return "bad_location"
				if MoveEffect.locked(s, loc) or MoveEffect.locked(s, a.location):
					return "location_locked"
				if s.locations[a.location].cards[p].size() + per_loc[a.location] + 1 > RulesEngine.location_capacity(s, a.location, p, more_slots[a.location]):
					return "location_full"
		"chosen_card_enemy":
			var c: CardInstance = RulesEngine.board_card(s, 1 - p, a.card_uid)
			if c == null or c.is_hidden(s.turn):
				return "bad_target"
		"chosen_destroyed_card_mine":
			if RulesEngine.find_in(ps.graveyard, a.card_uid) == null:
				return "bad_target"
			if hand_after >= RulesEngine.MAX_HAND:
				return "hand_full"
	return ""


static func apply(ctx: EffectContext, p: int, a: PlayAction) -> void:
	var s: MatchState = ctx.state
	s.players[p].farman_used = true
	var ab: Dictionary = ability(s, p)
	ctx.owner = p
	ctx.source = null
	ctx.events.append(GameEvent.make("farman", {"player": p, "commander": s.players[p].commander_id, "target": a.card_uid}))
	var target: String = ab.get("target", "")
	if not target.begins_with("chosen_"):
		var before: int = ctx.events.size()
		EffectRegistry.apply(ctx, ab)
		if ctx.events.size() == before: # هیچ کارتی اثر نگرفت
			ctx.events.append(GameEvent.make("farman_fizzled", {"player": p}))
		return
	var side: int = 1 - p if target == "chosen_card_enemy" else p
	var c: CardInstance = RulesEngine.board_card(s, side, a.card_uid)
	var ok: bool = false
	match ab["effect"]:
		"add_power":
			if c != null:
				ok = AddPowerEffect.change(ctx, c, int(ab.get("amount", 0)))
		"move":
			ok = c != null and MoveEffect.move(ctx, c, a.location)
		"hide_card":
			if c != null:
				c.hidden_until = s.turn + int(ab.get("duration_turns", 1))
				ctx.events.append(GameEvent.make("card_hidden", {"uid": c.uid, "until_turn": c.hidden_until}))
				ok = true
		"return_destroyed":
			ok = _return(ctx, p, a.card_uid, int(ab.get("amount", 0)))
	if not ok:
		ctx.events.append(GameEvent.make("farman_fizzled", {"player": p}))


## کارت نابودشده با قدرت پایه (به‌علاوه‌ی bonus، اگر فرمان amount داشته باشد) به دست برمی‌گردد.
static func _return(ctx: EffectContext, p: int, uid: int, bonus: int = 0) -> bool:
	var ps: PlayerState = ctx.state.players[p]
	var c: CardInstance = RulesEngine.find_in(ps.graveyard, uid)
	if c == null or ps.hand.size() >= RulesEngine.MAX_HAND:
		return false
	ps.graveyard.erase(c)
	if bonus != 0:
		c.power_mods = bonus
	ps.hand.append(c)
	ctx.events.append(GameEvent.make("card_returned", {"player": p, "uid": uid}))
	return true
