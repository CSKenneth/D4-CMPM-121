## One run at the game: the board and the dragon on it, from the first tick until the
## run ends. Rules that involve more than the dragon (food, score, what the dragon can
## run into) belong here, so Dragon stays about movement and app/ only draws.
class_name Session
extends RefCounted

## What the app listens to. The core only emits; it never knows who hears (dependency
## inversion), so sound, effects, and the HUD all hang off these.
signal ate_fruit
signal powerup_collected(powerup: Powerup)
signal powerup_expired(powerup: Powerup)
signal crashed

const GROWTH := 2
const POWERUP_EVERY := 3  # a powerup appears after every third fruit
const NO_PICKUP := Vector2i(-1, -1)

var board: Board
var dragon: Dragon

## food and growth
var food: Vector2i
var score := 0
var rng := RandomNumberGenerator.new()

## powerups: one pickup on the board at a time, plus the ones currently running
var catalog: Array = Powerups.all()  # a test (or a new mode) may swap this
var pickup: Powerup = null
var pickup_cell := NO_PICKUP
var active: Array[Dictionary] = []  # {"powerup": Powerup, "left": ticks remaining}
var fruits_eaten := 0

## start and end
var started := false
var over := false


func _init(grid_size: Vector2i, seed_value := 121) -> void:
	board = Board.bordered(grid_size)
	dragon = Dragon.new(grid_size)
	rng.seed = seed_value
	food = _free_cell()


## One step of the rules. TODO for D4: food, growth, and collisions with the dragon's
## own body and with solid tiles (board.is_solid). Each needs the dragon and something
## else, which is why they go here rather than in Dragon.tick.
func tick() -> void:
	if not started or over:
		return
	var mods := modifiers()
	if mods.wall_bounce:
		_bounce_off_wall()
	dragon.tick()
	var head := dragon.body[0]
	if board.is_solid(head) or (mods.body_solid and dragon.body.slice(1).has(head)):
		over = true
		crashed.emit()
		return
	if mods.magnet_range > 0.0:
		_attract(head, mods.magnet_range)
	if head == food:
		score += mods.score_multiplier
		fruits_eaten += 1
		dragon.grow(GROWTH + mods.growth_bonus)
		food = _free_cell()
		if fruits_eaten % POWERUP_EVERY == 0 and pickup == null:
			_spawn_pickup()
		ate_fruit.emit()
	_run_down()  # before collecting, so a new powerup gets its full duration
	if pickup != null and head == pickup_cell:
		_collect()


## The combined effect of every active powerup, rebuilt each call so nothing goes stale.
func modifiers() -> Modifiers:
	var mods := Modifiers.new()
	for entry in active:
		entry.powerup.apply(mods)
	return mods


## How long the adapter should wait between ticks, as a multiple of its base interval.
func tick_scale() -> float:
	return modifiers().tick_scale


func is_active(id: String) -> bool:
	return active.any(func(entry): return entry.powerup.id == id)


func _spawn_pickup() -> void:
	pickup = catalog[rng.randi_range(0, catalog.size() - 1)].new()
	pickup_cell = _free_cell()


func _collect() -> void:
	var taken := pickup
	pickup = null
	pickup_cell = NO_PICKUP
	for entry in active:
		if entry.powerup.id == taken.id:  # eating a second one refreshes the first
			entry.left = taken.duration
			powerup_collected.emit(taken)
			return
	active.append({"powerup": taken, "left": taken.duration})
	powerup_collected.emit(taken)


func _run_down() -> void:
	for entry in active.duplicate():
		entry.left -= 1
		if entry.left <= 0:
			active.erase(entry)
			powerup_expired.emit(entry.powerup)


## Gear Fourth: if the next step would hit a wall, turn to a free side instead. With no
## free side (a corner, or a tight coil) it does nothing, so the run still ends fairly.
func _bounce_off_wall() -> void:
	var head := dragon.body[0]
	var ahead := dragon.next_heading()
	if not board.is_solid(head + ahead):
		return
	var sides: Array[Vector2i] = [Vector2i(ahead.y, -ahead.x), Vector2i(-ahead.y, ahead.x)]
	for side in sides:
		var cell := head + side
		if not board.is_solid(cell) and not dragon.body.has(cell):
			dragon.bounce(side)
			return


## Gear Fifth: food and pickups within reach slide one cell toward the head each tick.
func _attract(head: Vector2i, reach: float) -> void:
	if (food - head).length() <= reach:
		food = _pull_toward(food, head, pickup_cell)
	if pickup != null and (pickup_cell - head).length() <= reach:
		pickup_cell = _pull_toward(pickup_cell, head, food)


## One step from cell toward the head along the longer gap. It stops short of walls, the
## body, and the other item, so nothing ever ends up somewhere it could not spawn.
func _pull_toward(cell: Vector2i, head: Vector2i, other: Vector2i) -> Vector2i:
	var gap := head - cell
	var step := Vector2i(signi(gap.x), 0)
	if absi(gap.y) > absi(gap.x):
		step = Vector2i(0, signi(gap.y))
	var next := cell + step
	if next != head and (board.is_solid(next) or dragon.body.has(next) or next == other):
		return cell
	return next


#random cell that isn't under the dragon
func _free_cell() -> Vector2i:
	var open: Array[Vector2i] = []
	for cell in board.tiles:
		if (
			not board.is_solid(cell)
			and not dragon.body.has(cell)
			and cell != food
			and cell != pickup_cell
		):
			open.append(cell)
	return open[rng.randi_range(0, open.size() - 1)]


func start() -> void:
	started = true


func steer(direction: Vector2i) -> void:
	start()
	dragon.turn(direction)
