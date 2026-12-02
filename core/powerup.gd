## The Strategy interface every powerup implements. A powerup says what it changes by
## editing a Modifiers; Session never asks which powerup it is (open/closed).
## To add one: extend Powerup in core/powerups/ and register it in Powerups.ALL.
class_name Powerup
extends RefCounted

## Short word the rules, the tests, and the HUD use.
var id := "powerup"
## What the player sees and hears about it.
var title := "Powerup"
## Ticks it lasts after pickup.
var duration := 50
## Tint of the pickup in the world (the app draws one shared mesh in this color).
var color := Color.WHITE


## Change the modifiers while this powerup is active.
func apply(_modifiers: Modifiers) -> void:
	pass
