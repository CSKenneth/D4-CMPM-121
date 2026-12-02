## Gear Third: Luffy inflates his body, so each fruit adds three extra segments and the
## dragon is drawn twice as wide. The width is only for show
## the rules still use one cell, so walls and bites are as fair as always.
class_name GearThird
extends Powerup


func _init() -> void:
	id = "gear_third"
	title = "Gear Third"
	duration = 85
	color = Color("ffc83d")


func apply(modifiers: Modifiers) -> void:
	modifiers.growth_bonus += 4
