## The knobs a powerup may turn. Session builds a fresh one every tick from the active
## powerups, so a powerup never edits Session itself and a new knob is one line here.
class_name Modifiers
extends RefCounted

var growth_bonus := 0  # extra segments per fruit
var score_multiplier := 1  # points per fruit
var tick_scale := 1.0  # multiplies the time between ticks; below 1 is faster
var body_solid := true  # false: the dragon cannot bite itself
var wall_bounce := false  # true: a wall ahead turns the dragon aside instead of ending the run
var magnet_range := 0.0  # food and pickups within this many cells slide toward the head
