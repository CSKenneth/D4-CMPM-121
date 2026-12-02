extends "res://tests/test_case.gd"


## A powerup defined here, not in core/: if Session can use it after one registration
## and no other change, the open/closed promise holds.
class Freeze:
	extends Powerup

	func _init() -> void:
		id = "freeze"
		duration = 5

	func apply(modifiers: Modifiers) -> void:
		modifiers.tick_scale *= 4.0


func _session_with(powerup: Powerup, grid := Vector2i(30, 30)) -> Session:
	var session := Session.new(grid)
	session.start()
	session.pickup = powerup
	session.pickup_cell = session.dragon.body[0] + Vector2i.RIGHT
	return session


func _eat_one(session: Session) -> void:
	session.food = session.dragon.body[0] + Vector2i.RIGHT
	session.tick()


func test_gear_second_ticks_faster_and_doubles_score() -> void:
	var session := _session_with(GearSecond.new())
	assert_almost_eq(session.tick_scale(), 1.0)
	session.tick()  # the head lands on the pickup
	assert_true(session.is_active("gear_second"))
	assert_almost_eq(session.tick_scale(), 0.5)
	_eat_one(session)
	assert_eq(session.score, 2)


func test_rubber_body_survives_a_bite_that_normally_ends_the_run() -> void:
	var session := _session_with(RubberBody.new())
	session.tick()
	session.dragon.body.assign(
		[Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5), Vector2i(6, 4)]
	)
	session.dragon.heading = Vector2i.RIGHT
	session.tick()  # the head enters (6, 5), which the body holds
	assert_true(not session.over)


func test_without_rubber_body_the_same_bite_ends_the_run() -> void:
	# The control for the test above: proves that test could fail.
	var session := Session.new(Vector2i(30, 30))
	session.start()
	session.dragon.body.assign(
		[Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5), Vector2i(6, 4)]
	)
	session.tick()
	assert_true(session.over)


func test_a_powerup_runs_out_after_its_duration() -> void:
	var session := _session_with(GearSecond.new(), Vector2i(200, 20))  # room to run
	session.tick()
	assert_true(session.is_active("gear_second"))
	var expired := []
	session.powerup_expired.connect(func(p): expired.append(p.id))
	for i in GearSecond.new().duration:
		session.food = Vector2i(1, 1)
		session.tick()
	assert_true(not session.is_active("gear_second"))
	assert_eq(expired, ["gear_second"])


func test_taking_a_powerup_again_refreshes_instead_of_stacking() -> void:
	var session := _session_with(GearSecond.new())
	session.tick()
	for i in 10:
		session.tick()
	session.pickup = GearSecond.new()
	session.pickup_cell = session.dragon.body[0] + Vector2i.RIGHT
	session.tick()
	assert_eq(session.active.size(), 1)
	assert_eq(session.active[0].left, GearSecond.new().duration)


func test_a_powerup_appears_after_every_third_fruit_and_never_on_the_dragon() -> void:
	var session := Session.new(Vector2i(30, 30))
	session.start()
	for i in Session.POWERUP_EVERY - 1:
		_eat_one(session)
	assert_true(session.pickup == null)
	_eat_one(session)
	assert_true(session.pickup != null)
	assert_true(not session.dragon.body.has(session.pickup_cell))
	assert_true(session.pickup_cell != session.food)
	assert_true(not session.board.is_solid(session.pickup_cell))


func test_collecting_emits_a_signal_and_clears_the_pickup() -> void:
	var session := _session_with(RubberBody.new())
	var got := []
	session.powerup_collected.connect(func(p): got.append(p.id))
	session.tick()
	assert_eq(got, ["rubber_body"])
	assert_true(session.pickup == null)


func test_a_fourth_powerup_needs_only_registration() -> void:
	var session := Session.new(Vector2i(30, 30))
	session.catalog = [Freeze]
	session.start()
	for i in Session.POWERUP_EVERY:
		_eat_one(session)
	assert_eq(session.pickup.id, "freeze")
	session.pickup_cell = session.dragon.body[0] + Vector2i.RIGHT
	session.tick()
	assert_almost_eq(session.tick_scale(), 4.0)


func test_every_registered_powerup_has_an_id_a_title_and_a_duration() -> void:
	var ids := {}
	for script in Powerups.all():
		var powerup: Powerup = script.new()
		assert_true(powerup.id != "powerup" and powerup.title != "Powerup")
		assert_true(powerup.duration > 0)
		assert_true(not ids.has(powerup.id))
		ids[powerup.id] = true


func test_same_seed_same_powerups() -> void:
	var picks := []
	for run in 2:
		var session := Session.new(Vector2i(30, 30), 7)
		session.start()
		for i in Session.POWERUP_EVERY:
			_eat_one(session)
		picks.append([session.pickup.id, session.pickup_cell])
	assert_eq(picks[0], picks[1])


func test_gear_third_grows_four_extra_per_fruit_at_normal_speed() -> void:
	var modifiers := Modifiers.new()
	GearThird.new().apply(modifiers)
	assert_eq(modifiers.growth_bonus, 4)
	assert_almost_eq(modifiers.tick_scale, 1.0)
	assert_true(modifiers.body_solid)
	var session := _session_with(GearThird.new())
	session.tick()
	assert_true(session.is_active("gear_third"))
	assert_almost_eq(session.tick_scale(), 1.0)


func test_gear_fourth_is_faster_and_bounces_off_walls() -> void:
	var modifiers := Modifiers.new()
	GearFourth.new().apply(modifiers)
	assert_true(modifiers.tick_scale < 1.0)
	assert_true(modifiers.wall_bounce)
	assert_true(modifiers.body_solid)


func test_gear_fourth_bounces_off_a_wall_instead_of_ending_the_run() -> void:
	var session := _session_with(GearFourth.new(), Vector2i(10, 10))
	for i in 3:
		session.tick()  # (6, 5) takes the pickup, then (7, 5), then (8, 5)
	session.tick()  # the next cell, (9, 5), is wall
	assert_true(not session.over)
	assert_true(session.dragon.heading != Vector2i.RIGHT)
	assert_true(not session.board.is_solid(session.dragon.body[0]))


func test_without_gear_fourth_the_same_wall_ends_the_run() -> void:
	# The control for the test above: proves that test could fail.
	var session := Session.new(Vector2i(10, 10))
	session.start()
	for i in 4:
		session.tick()
	assert_true(session.over)


func test_gear_fifth_is_one_and_a_half_times_faster_than_gear_second() -> void:
	var second := Modifiers.new()
	GearSecond.new().apply(second)
	var fifth := Modifiers.new()
	GearFifth.new().apply(fifth)
	assert_almost_eq(second.tick_scale / fifth.tick_scale, 1.5)
	assert_eq(fifth.growth_bonus, 1)
	assert_true(fifth.wall_bounce)
	assert_true(not fifth.body_solid)


func test_gear_fifth_bounces_off_a_wall_instead_of_ending_the_run() -> void:
	var session := _session_with(GearFifth.new(), Vector2i(10, 10))
	for i in 4:
		session.tick()  # takes the pickup, then runs at the wall at x = 9
	assert_true(not session.over)


func test_gear_fifth_pulls_nearby_food_one_cell_toward_the_head() -> void:
	var session := _session_with(GearFifth.new(), Vector2i(60, 30))
	session.tick()  # takes the pickup; the head is now at (31, 15)
	session.food = Vector2i(40, 15)  # inside the range of 12
	session.tick()  # the head moves to (32, 15) and the food slides to (39, 15)
	assert_eq(session.food, Vector2i(39, 15))


func test_gear_fifth_leaves_far_food_alone() -> void:
	var session := _session_with(GearFifth.new(), Vector2i(60, 30))
	session.tick()
	session.food = Vector2i(50, 15)  # more than 12 cells away
	session.tick()
	assert_eq(session.food, Vector2i(50, 15))


func test_gear_fifth_pulls_a_nearby_pickup_toward_the_head() -> void:
	var session := _session_with(GearFifth.new(), Vector2i(60, 30))
	session.tick()  # takes the first pickup; Gear Fifth is now running
	session.pickup = GearSecond.new()
	session.pickup_cell = Vector2i(40, 15)
	session.tick()
	assert_eq(session.pickup_cell, Vector2i(39, 15))
