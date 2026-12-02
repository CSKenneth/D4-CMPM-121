## Gear Fifth (Sun God Nika): the world runs 1.5 times faster than under Gear Second,
## each fruit adds one extra segment, walls bounce the dragon aside, and the body passes
## through itself. The white look, the extra limbs and the rubber floor are only for
## show (app/main.gd).
class_name GearFifth
extends Powerup


func _init() -> void:
	id = "gear_fifth"
	title = "Gear Fifth"
	duration = 300
	color = Color("ffffff")


func apply(modifiers: Modifiers) -> void:
	modifiers.growth_bonus += 1
	modifiers.tick_scale *= 1.0 / 3.0
	modifiers.body_solid = false
	modifiers.wall_bounce = true
	modifiers.magnet_range = 12.0
