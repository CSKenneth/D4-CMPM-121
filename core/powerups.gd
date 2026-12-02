## The registry of powerups. Adding one is a class in core/powerups/ plus one line in
## all(); Session only loops over what all() returns, so no rule changes (open/closed).
class_name Powerups
extends RefCounted


## Every powerup class the game can drop. (A function, not a const: GDScript does not
## treat class names as constant expressions.)
static func all() -> Array:
	return [GearSecond, RubberBody, GearThird, GearFourth, GearFifth]
