## Gear Second: Luffy pumps his blood, so the whole world ticks faster and each fruit
## is worth double.
class_name GearSecond
extends Powerup


func _init() -> void:
	id = "gear_second"
	title = "Gear Second"
	duration = 60
	color = Color("ff5a5f")


func apply(modifiers: Modifiers) -> void:
	modifiers.tick_scale *= 0.5
	modifiers.score_multiplier *= 2
