class_name StrongerDeck
extends RefCounted
## پیشنهاد دسته پس از باخت. دسته‌ی تازه در یک جای خالی می‌نشیند و دسته‌ی قبلی دست نمی‌خورد.


static func available(path: String = "") -> bool:
	var save: SaveData = PlayerData.load(path)
	return save.empty_slot() >= 0 and DeckBuilder.outgrew_starter(save.deck, save.player.collection.cards.keys(), PlayerData.content().cards)


static func take(path: String = "") -> void:
	var save: SaveData = PlayerData.load(path)
	var better: Array[String] = DeckBuilder.build(save.player.collection.cards.keys(), PlayerData.content().cards, DeckBuilder.load_strength())
	var slot: int = save.empty_slot()
	if slot < 0 or not PlayerData.deck_valid(better, save.player.collection):
		return
	save.select_deck(slot)
	save.deck = better
	PlayerData.save(save, path)
