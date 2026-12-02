## Rubber Body: bites bounce off, so the dragon can cross its own body.
class_name RubberBody
extends Powerup


func _init() -> void:
	id = "rubber_body"
	title = "Rubber Body"
	duration = 40
	color = Color("3fc1ff")


func apply(modifiers: Modifiers) -> void:
	modifiers.body_solid = false
