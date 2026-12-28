class_name DestroyEffect
extends RefCounted
## destroy: کارت‌های سنگرِ قفل‌شده (جنگل گیلان، lock_cards) نابود نمی‌شوند.
## revive_once (جاویدان): بار اول به جای نابودی با قدرت amount همان‌جا می‌ماند.
## return_first_destroyed (سیمرغ روی زمین): اولین کارت نابودشده‌ی صاحبش به دستش برمی‌گردد، وگرنه گورستان.


static func apply(ctx: EffectContext, ab: Dictionary) -> void:
	for c: CardInstance in Targets.cards(ctx, ab):
		destroy(ctx, c)


static func destroy(ctx: EffectContext, c: CardInstance) -> void:
	var s: MatchState = ctx.state
	var loc: int = RulesEngine.location_of(s, c)
	if loc < 0:
		return
	if MoveEffect.locked(s, loc):
		ctx.blocked(c, "locked")
		return
	var revive: Dictionary = _ability(s, c, "revive_once")
	if not revive.is_empty() and not c.used:
		c.used = true
		c.power_mods = int(revive.get("amount", 1)) - c.power_base
		c.power_ongoing = 0
		ctx.events.append(GameEvent.make("card_revived", {"player": c.owner, "uid": c.uid, "power": c.power()}))
		return
	s.locations[loc].cards[c.owner].erase(c)
	ReturnToHandEffect.reset(c)
	ctx.events.append(GameEvent.make("card_destroyed", {"player": c.owner, "uid": c.uid, "location": loc}))
	var saver: CardInstance = _saver(ctx, c.owner)
	if saver != null and s.players[c.owner].hand.size() < RulesEngine.MAX_HAND:
		saver.used = true
		s.players[c.owner].hand.append(c)
		ctx.events.append(GameEvent.make("card_returned", {"player": c.owner, "uid": c.uid, "location": loc}))
	else:
		s.players[c.owner].graveyard.append(c)


static func _ability(s: MatchState, c: CardInstance, effect: String) -> Dictionary:
	if c.is_hidden(s.turn):
		return {}
	for ab: Dictionary in (s.db.cards[c.def_id] as CardDef).abilities:
		if ab["effect"] == effect:
			return ab
	return {}


## اولین سیمرغ رو‌شده و مصرف‌نشده‌ی بازیکن p (سنگر ۰..۲، به ترتیب گذاشتن).
static func _saver(ctx: EffectContext, p: int) -> CardInstance:
	for l: LocationState in ctx.state.locations:
		for c: CardInstance in l.cards[p]:
			if not c.used and not ctx.unrevealed.has(c.uid) and not _ability(ctx.state, c, "return_first_destroyed").is_empty():
				return c
	return null
