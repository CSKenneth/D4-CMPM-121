## Engine adapter: keeps the clock, passes keys to the Session, and draws what it holds.
## It never decides rules: those live in core/session.gd.
extends Node3D

const GRID := Vector2i(48, 48)  # your call: bigger grids make the dragon feel finer
const TICK_SECONDS := 0.1
const CAMERA_OFFSET := Vector3(0, 11, 7.5)  # above and behind the head
const DIRECTIONS := {
	"ui_up": Vector2i.UP,
	"ui_down": Vector2i.DOWN,
	"ui_left": Vector2i.LEFT,
	"ui_right": Vector2i.RIGHT,
}
const WASD := {
	KEY_W: Vector2i.UP,
	KEY_S: Vector2i.DOWN,
	KEY_A: Vector2i.LEFT,
	KEY_D: Vector2i.RIGHT,
}

var session := Session.new(GRID)
var meshes := {}  # kit piece name -> Mesh, shared by everything that shows it (Flyweight)
var segments: Array[MeshInstance3D] = []
var camera := Camera3D.new()
var food_node := MeshInstance3D.new()
var pickup_node := MeshInstance3D.new()
var sound := Sound.new()
var score_label := Label.new()
var message_label := Label.new()
var powerup_label := Label.new()
var limbs: Array[MeshInstance3D] = []
var patches: Array[MeshInstance3D] = []
var food_arrow := Polygon2D.new()
var pickup_arrow := Polygon2D.new()
var _clock := 0.0
var _haki := StandardMaterial3D.new()
var _cloud := StandardMaterial3D.new()
var _rubber := StandardMaterial3D.new()
var _limb_mesh := BoxMesh.new()
var _patch_mesh := BoxMesh.new()


func _ready() -> void:
	meshes = Stage.load_kit()
	_build_stage()
	_draw_dragon()
	food_node.mesh = meshes["food"]
	add_child(food_node)
	pickup_node.mesh = meshes["powerup"]
	add_child(pickup_node)
	add_child(sound)
	sound.listen(session)
	powerup_label.position = Vector2(16, 76)
	add_child(powerup_label)
	score_label.position = Vector2(16, 12)
	add_child(score_label)
	message_label.position = Vector2(16, 40)
	message_label.add_theme_font_size_override("font_size", 28)
	add_child(message_label)
	_draw_food()
	_draw_message()

	_haki.albedo_color = Color(0.08, 0.04, 0.14, 0.65)
	_haki.metallic = 0.6
	_haki.roughness = 0.25
	_haki.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_cloud.albedo_color = Color("ffffff")
	_cloud.roughness = 0.2
	_cloud.emission_enabled = true
	_cloud.emission = Color("fffbe8")
	_cloud.emission_energy_multiplier = 0.5
	_rubber.albedo_color = Color("ff7ab8")
	_rubber.roughness = 0.2
	_limb_mesh.size = Vector3(1.0, 0.14, 0.14)
	_patch_mesh.size = Vector3(1.8, 0.06, 1.8)

	for arrow in [food_arrow, pickup_arrow]:
		arrow.polygon = PackedVector2Array([Vector2(18, 0), Vector2(-12, -13), Vector2(-12, 13)])
		arrow.visible = false
		add_child(arrow)


## Input arrives as events, so even a tap shorter than one frame is never missed.
func _unhandled_input(event: InputEvent) -> void:
	if session.over:
		if event.is_action_pressed("ui_accept"):  # Enter or Space
			_restart()
		return
	for action in DIRECTIONS:
		if event.is_action_pressed(action):
			session.steer(DIRECTIONS[action])
	if event is InputEventKey and event.pressed and not event.echo:
		if WASD.has(event.physical_keycode):
			session.steer(WASD[event.physical_keycode])


func _process(delta: float) -> void:
	_clock += delta
	# The core decides how fast time runs (Gear Second); this only keeps the clock.
	while _clock >= TICK_SECONDS * session.tick_scale():
		_clock -= TICK_SECONDS * session.tick_scale()
		session.tick()
		_draw_dragon()
		_draw_food()
		_draw_message()
	_squash_and_stretch()
	_follow(delta)
	_update_arrows()


## One arrow for the fruit and one for the pickup, each shown only while its target is offscreen
func _update_arrows() -> void:
	_point_at(food_arrow, session.food, Color("b36bff"))
	if session.pickup != null:
		_point_at(pickup_arrow, session.pickup_cell, session.pickup.color)
	else:
		pickup_arrow.visible = false


## Park an arrow on the screen edge, pointing from the head toward a cell that is off-screen.
func _point_at(arrow: Polygon2D, cell: Vector2i, tint: Color) -> void:
	var world := _center(cell)
	var view := get_viewport().get_visible_rect().size
	var margin := 40.0
	var spot := camera.unproject_position(world)
	var seen := (
		not camera.is_position_behind(world)
		and Rect2(Vector2.ZERO, view).grow(-margin).has_point(spot)
	)
	arrow.visible = not seen
	if seen:
		return
	var head := _center(session.dragon.body[0])
	var dir := Vector2(world.x - head.x, world.z - head.z).normalized()
	var half := view / 2.0 - Vector2(margin, margin)
	var reach := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	arrow.position = view / 2.0 + dir * reach
	arrow.rotation = dir.angle()
	arrow.color = tint


func _draw_food() -> void:
	food_node.position = _center(session.food)
	score_label.text = "Score: %d" % session.score
	_draw_pickup()


## The pickup is one shared mesh tinted per powerup, and the HUD lists what is running.
func _draw_pickup() -> void:
	pickup_node.visible = session.pickup != null
	if session.pickup != null:
		pickup_node.position = _center(session.pickup_cell)
		var tint := StandardMaterial3D.new()
		tint.albedo_color = session.pickup.color
		tint.emission_enabled = true
		tint.emission = session.pickup.color
		pickup_node.material_override = tint
	var lines: Array[String] = []
	for entry in session.active:
		lines.append("%s (%d)" % [entry.powerup.title, entry.left])
	powerup_label.text = "\n".join(lines)


func _restart() -> void:
	session = Session.new(GRID, randi())  # a fresh seed, so the food differs each run
	sound.listen(session)
	_clock = 0.0
	_draw_dragon()
	_draw_food()
	_draw_message()


func _draw_message() -> void:
	if session.over:
		message_label.text = (
			"YOU CRASHED AND DIED... Score: %d\nPress Enter to restart" % session.score
		)
	elif not session.started:
		message_label.text = "Press an arrow key to start"
	else:
		message_label.text = ""


## Sky, light, and tiles live in app/stage.gd; the camera follows the head.
func _build_stage() -> void:
	add_child(Stage.new(session.board.tiles, meshes))
	add_child(camera)
	camera.position = _center(session.dragon.body[0]) + CAMERA_OFFSET


## Ease toward the head each frame, so the camera glides while the dragon steps.
func _follow(delta: float) -> void:
	var target := _center(session.dragon.body[0]) + CAMERA_OFFSET
	camera.position = camera.position.lerp(target, 1 - exp(-3 * delta))
	camera.look_at(camera.position - CAMERA_OFFSET)


## Cartoon bounce: each segment squashes and stretches in a wave along the body.
func _squash_and_stretch() -> void:
	if not session.is_active("gear_fifth"):
		return
	var t := Time.get_ticks_msec() / 1000.0
	for i in segments.size():
		var bounce := 1.0 + 0.18 * sin(t * 14.0 + i * 0.7)
		segments[i].scale = Vector3(2.0 - bounce, bounce, 1.0)


## Only straight pieces grow limbs, and only one in every six, so the turns stay clean.
func _has_limbs(placed: Array, i: int) -> bool:
	return Kit.Piece.keys()[placed[i][0]] == "STRAIGHT" and i % 6 == 2


## Two arms stick out sideways from each limbed segment while Gear Fifth runs.
func _draw_limbs(placed: Array) -> void:
	var body := session.dragon.body
	var used := 0
	if session.is_active("gear_fifth"):
		for i in body.size():
			if not _has_limbs(placed, i):
				continue
			var r: float = placed[i][1] * PI / 2
			var side := Vector3(cos(r), 0, -sin(r))
			for direction in [1, -1]:
				if used == limbs.size():
					var limb := MeshInstance3D.new()
					limb.mesh = _limb_mesh
					limb.material_override = _cloud
					add_child(limb)
					limbs.append(limb)
				var at: Vector3 = _center(body[i]) + side * (0.5 * direction)
				limbs[used].position = at + Vector3(0, 0.35, 0)
				limbs[used].rotation.y = r
				used += 1
	for j in limbs.size():
		limbs[j].visible = j < used


## A pink rubber pad under every body cell. It moves with the body, so a cell stops
## being rubber the moment the dragon leaves it.
func _draw_rubber() -> void:
	var on := session.is_active("gear_fifth")
	var body := session.dragon.body
	while on and patches.size() < body.size():
		var patch := MeshInstance3D.new()
		patch.mesh = _patch_mesh
		patch.material_override = _rubber
		add_child(patch)
		patches.append(patch)
	for i in patches.size():
		var shown := on and i < body.size()
		patches[i].visible = shown
		if shown:
			patches[i].position = _center(body[i]) + Vector3(0, 0.03, 0)


func _draw_dragon() -> void:
	var body := session.dragon.body
	while segments.size() < body.size():
		var segment := MeshInstance3D.new()
		add_child(segment)
		segments.append(segment)
	var placed := Kit.layout(body)
	for i in segments.size():
		var segment := segments[i]
		segment.visible = i < body.size()
		if not segment.visible:
			continue
		var cell := body[i]
		segment.mesh = meshes[Kit.Piece.keys()[placed[i][0]].to_lower()]
		segment.position = _center(cell)
		segment.rotation.y = placed[i][1] * PI / 2
		var wide := session.is_active("gear_third") or session.is_active("gear_fourth")
		segment.scale = Vector3(2, 1, 1) if wide else Vector3.ONE
		segment.material_overlay = _haki if session.is_active("gear_fourth") else null
		var white := session.is_active("gear_fifth") and i > 0
		segment.material_override = _cloud if white else null

	_draw_limbs(placed)
	_draw_rubber()


func _center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x + 0.5, 0, cell.y + 0.5)
