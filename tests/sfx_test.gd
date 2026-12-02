extends "res://tests/test_case.gd"


func test_every_sound_the_app_plays_exists_on_disk() -> void:
	for event in Sound.FILES:
		assert_true(FileAccess.file_exists(Sound.FILES[event]))


func test_the_core_has_a_signal_for_each_sound() -> void:
	# Sound.listen maps these signals to events; renaming one in Session must fail here.
	var session := Session.new(Vector2i(10, 10))
	for name in ["ate_fruit", "powerup_collected", "powerup_expired", "crashed"]:
		assert_true(session.has_signal(name))
