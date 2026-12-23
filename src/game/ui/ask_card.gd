class_name AskCard
extends LightOffer
## یک پرسش ساده با دو دکمه؛ جواب را به on_answer می‌دهد.

var texts: Array[String] = []
var on_answer: Callable


static func make(title: String, text: String, yes_text: String, no_text: String, answer: Callable) -> AskCard:
	var card: AskCard = AskCard.new()
	card.texts = [title, text, yes_text, no_text]
	card.on_answer = answer
	return card


func _ready() -> void:
	super._ready()
	name = "AskCard"


func _keys() -> Array[String]:
	return texts


func _remember(_settings: SettingsStore) -> void:
	pass


func _answer(wants: bool) -> void:
	Sfx.play("select" if wants else "back")
	queue_free()
	on_answer.call(wants)
