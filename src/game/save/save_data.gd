class_name SaveData
extends RefCounted
## Local player progress. Serialized by SaveStore as versioned JSON.

const VERSION: int = 1
const MAX_KHAN: int = 7

## Highest completed khan of story chapter 1 (0..7).
var story_khan: int = 0
var wins: int = 0
var losses: int = 0


func to_dict() -> Dictionary:
	return {"version": VERSION, "story_khan": story_khan, "wins": wins, "losses": losses}


## Reads a dictionary leniently: wrong types fall back to defaults, values are clamped.
static func from_dict(d: Dictionary) -> SaveData:
	var s: SaveData = SaveData.new()
	s.story_khan = clampi(_int_or(d.get("story_khan"), 0), 0, MAX_KHAN)
	s.wins = maxi(_int_or(d.get("wins"), 0), 0)
	s.losses = maxi(_int_or(d.get("losses"), 0), 0)
	return s


## JSON numbers parse as float, so accept an int or a whole-number float.
static func _int_or(value: Variant, fallback: int) -> int:
	if value is int:
		return value
	if value is float and is_finite(value) and absf(value) < 1e15 and value == floorf(value):
		return int(value)
	return fallback
