extends GutTest
## Plays the whole adventure through the real game scene: movement, rooms, puzzles,
## dialogue and the ending.

var game: Game


func before_each() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.test_mode = true
	add_child_autofree(game)
	await wait_physics_frames(2)


func _finish_dialogue() -> void:
	assert_eq(game.mode, "dialogue", "A conversation should be showing")
	await wait_physics_frames(1)
	game.end_dialogue()
	assert_eq(game.mode, "play")


func test_full_playthrough() -> void:
	game.start(false)
	assert_true(game.entities.has("nia") and game.entities.has("workshop"), "Courtyard has Nia and the workshop door")
	assert_eq(game.player.sprite.sprite_frames.get_animation_names().size(), 4, "Milo has four facing directions")
	for direction in ["0", "1", "2", "3"]:
		assert_eq(game.player.sprite.sprite_frames.get_frame_count(direction), 6)

	game.click_world(game.entities.nia.position + Vector2(0, -115))
	assert_eq(String(game.pending), "nia", "Clicking a character's head targets them")

	game.player.position = Vector2(400, 500)
	var before_x: float = game.player.position.x
	game.player.touch_axis = Vector2(1, 0)
	await wait_physics_frames(30)
	assert_gt(game.player.position.x, before_x + 40, "Milo walks across the courtyard")
	game.player.touch_axis = Vector2.ZERO
	var release: Vector2 = game.player.position
	await wait_physics_frames(12)
	assert_lt(game.player.velocity.length(), 1.0, "Milo brakes when input stops")
	assert_lt(game.player.position.distance_to(release), 12.0)

	game.nearest = &"nia"
	game.interact()
	assert_eq(game.mode, "dialogue")
	await wait_physics_frames(2)
	assert_true(game.screen.text_label.text.begins_with("Milo? You made it"), "Dialogue comes from the .dialogue file")
	await _finish_dialogue()

	await game.transition(&"workshop", &"from_courtyard")
	assert_true(game.entities.has("circuit") and game.entities.has("photograph"))
	game.nearest = &"circuit"
	game.interact()
	assert_eq(game.mode, "circuit")
	var puzzle: CircuitPuzzle = game.screen
	puzzle.rotate_dial(0)
	puzzle.rotate_dial(1)
	puzzle.rotate_dial(1)
	puzzle.rotate_dial(2)
	assert_true(game.progress.repaired and game.progress.lens and game.progress.speaker, "Repair installs the tools")
	await _finish_dialogue()

	await game.transition(&"courtyard", Vector2(330, 482))
	assert_false(game.echo_visible("garden_echo"), "Echo hidden with the lens off")
	game.toggle_lens()
	assert_true(game.echo_visible("garden_echo"), "Lens reveals the echo")
	game.nearest = &"garden_echo"
	game.interact()
	assert_has(game.progress.echoes, "garden_echo")
	await _finish_dialogue()

	await game.transition(&"pond", Vector2(360, 530))
	game.nearest = &"pip"
	game.interact()
	await _finish_dialogue()
	assert_true(game.progress.pip_joined)
	game.lens_on = true
	game.pip_arriving = false
	game.nearest = &"lever"
	game.interact()
	assert_true(game.progress.bridge, "Pip and Milo open the crossing together")
	await _finish_dialogue()
	var path: PackedVector2Array = game.nav.get_point_path(Vector2i(20, 21), Vector2i(48, 21))
	assert_false(path.is_empty(), "The crossing is navigable")
	game.player.position = Vector2(400, 430)
	game.player.route = path
	await wait_physics_frames(240)
	assert_gt(game.player.position.x, 840.0, "Milo walks across the bridge")

	game.nearest = &"postcard"
	game.interact()
	await _finish_dialogue()
	game.nearest = &"pip"
	game.interact()
	assert_true(game.progress.delivered)
	await _finish_dialogue()

	await game.transition(&"archive", &"from_pond")
	game.lens_on = true
	assert_false(game.echo_visible("archive_echo"), "Archive echo needs both tools")
	game.speaker_on = true
	assert_true(game.echo_visible("archive_echo"))
	game.nearest = &"melody"
	game.interact()
	assert_eq(game.mode, "melody")
	var melody: MelodyPuzzle = game.screen
	melody.preview()
	assert_true(melody.previewing and melody.keys[0].text.begins_with("♪"), "Recording marks notes visually")
	melody.press(0)
	assert_true(game.progress.notes.is_empty(), "Input during the recording is ignored")
	await wait_seconds(2.1)
	assert_false(melody.previewing)
	melody.press(0)
	melody.press(2)
	melody.press(1)
	assert_true(game.progress.tuned and "song" in game.progress.memories)
	await _finish_dialogue()

	game.progress.collect("photograph")
	game.nearest = &"beacon"
	game.interact()
	assert_eq(game.mode, "ending")


func test_handheld_pauses_play() -> void:
	game.start(false)
	game.pending = &"nia"
	game.show_device()
	assert_true(String(game.pending).is_empty(), "Opening the handheld cancels queued interactions")
	assert_eq(game.mode, "device")
	assert_false(game.hud.visible)
	var battery: float = game.progress.battery
	game._process(10)
	assert_eq(game.progress.battery, battery, "Power pauses in the handheld")
	game.show_device("map")
	assert_eq(game.mode, "device")
	game.resume()
	assert_eq(game.mode, "play")


func test_doors_send_milo_to_the_right_side() -> void:
	game.start(false)
	game.progress.repaired = true
	game.progress.pip_joined = true
	game.progress.bridge = true
	await game.transition(&"archive", &"from_pond")
	game.nearest = &"pond"
	game.interact()
	await wait_physics_frames(2)
	assert_eq(game.room_id, &"pond")
	assert_gt(game.player.position.x, 900.0, "Leaving the archive lands on the far bank")


func test_menus_open() -> void:
	game.show_controls(true)
	assert_eq(game.mode, "controls")
	game.show_cast()
	assert_eq(game.mode, "cast")
	game.show_title()
	assert_eq(game.mode, "title")


func test_every_action_has_keyboard_and_gamepad() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down", "run", "jump", "interact", "handheld", "lens", "speaker", "pause", "back"]:
		assert_true(InputMap.has_action(action), action)
		var events := InputMap.action_get_events(action)
		assert_true(events.any(func(e): return e is InputEventKey), "%s has a key" % action)
		assert_true(events.any(func(e): return e is InputEventJoypadButton or e is InputEventJoypadMotion), "%s has a gamepad binding" % action)


func test_every_dialogue_cue_exists() -> void:
	var source := FileAccess.get_file_as_string("res://scripts/game.gd")
	var regex := RegEx.create_from_string("say\\(\"([a-z_]+)\"")
	var cues := FileAccess.get_file_as_string("res://dialogue/garden.dialogue")
	for match in regex.search_all(source):
		assert_true(cues.contains("~ " + match.get_string(1)), "Cue %s is written" % match.get_string(1))
	for echo in Game.ECHOES:
		assert_true(cues.contains("~ " + echo), "Echo cue %s is written" % echo)


func test_milo_stands_beside_characters() -> void:
	game.start(false)
	var nia: Interactable = game.entities.nia
	var left := nia.approach_point(nia.position - Vector2(300, 0))
	var right := nia.approach_point(nia.position + Vector2(300, 0))
	assert_lt(left.x, nia.position.x - 60.0, "Approaching from the left stops on the left")
	assert_gt(right.x, nia.position.x + 60.0, "Approaching from the right stops on the right")
	game.player.position = left
	game.nearest = &"nia"
	game.interact()
	assert_eq(game.player.direction, 1, "Milo turns to face Nia")
	assert_false(game.screen.at_top, "The box stays at the bottom when nobody is behind it")


func test_jump_hops_and_lands() -> void:
	game.start(false)
	game.player.position = Vector2(400, 500)
	var ground: Vector2 = game.player.position
	game.player.jump()
	await wait_physics_frames(8)
	assert_true(game.player.is_airborne(), "Milo leaves the ground")
	assert_gt(game.player.height, 20.0, "The hop has visible height")
	assert_lt(game.player.sprite.position.y, -70.0, "The sprite rises while the body stays on the ground")
	assert_lt(game.player.position.distance_to(ground), 1.0, "Jumping alone doesn't move Milo across the floor")
	game.player.jump()
	await wait_physics_frames(60)
	assert_false(game.player.is_airborne(), "Milo lands")
	assert_eq(game.player.height, 0.0)


func test_jump_only_in_play() -> void:
	game.start(false)
	game.show_device()
	game.player.jump()
	await wait_physics_frames(4)
	assert_false(game.player.is_airborne(), "No jumping from inside a menu")
