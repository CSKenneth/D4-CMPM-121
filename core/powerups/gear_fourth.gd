## Gear Fourth (Boundman): Luffy's body turns to coiled rubber coated in Haki. The world
## runs faster, the dragon is drawn as wide as Gear Third, and walls bounce it aside
## instead of ending the run. The width and the dark tint are only for show (app/main.gd).
class_name GearFourth
extends Powerup


func _init() -> void:
	id = "gear_fourth"
	title = "Gear Fourth"
	duration = 100
	color = Color("2b1b3d")


func apply(modifiers: Modifiers) -> void:
	modifiers.tick_scale *= 0.7
	modifiers.wall_bounce = true
