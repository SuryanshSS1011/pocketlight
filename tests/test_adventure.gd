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


const CIRCUIT_MOVES := {0: 1, 1: 1, 5: 2, 6: 2, 10: 1, 11: 1}


func _solve_circuit(puzzle: CircuitPuzzle) -> void:
	for index in CIRCUIT_MOVES:
		for i in CIRCUIT_MOVES[index]:
			puzzle.rotate_tile(index)


func test_level_one_lights_the_lamp() -> void:
	game.start(false)
	assert_eq(game.progress.level, 0, "A new game starts at level 1")
	assert_eq(game.room_id, &"courtyard")
	assert_eq(game.progress.battery, 75.0, "Level 1 starts with its own charge")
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

	game.nearest = &"pond"
	game.interact()
	assert_eq(game.room_id, &"courtyard", "Moonpond belongs to the next level")

	await game.transition(&"workshop", &"from_courtyard")
	assert_true(game.entities.has("circuit") and game.entities.has("photograph"))
	game.nearest = &"circuit"
	game.interact()
	assert_eq(game.mode, "circuit")
	await _solve_circuit(game.screen)
	assert_true(game.progress.repaired and game.progress.lens and game.progress.speaker, "Repair installs the tools")
	await _finish_dialogue()
	assert_eq(game.mode, "play", "The level isn't won until the photograph is found")

	game._refresh_entities()
	assert_false(game.entities.photograph.visible, "The photograph hides under the dust")
	game.toggle_lens()
	game._refresh_entities()
	assert_true(game.entities.photograph.visible, "The lens picks it out")
	game.nearest = &"photograph"
	game.interact()
	assert_has(game.progress.memories, "photograph")
	await wait_physics_frames(1)
	game.end_dialogue()
	assert_eq(game.mode, "level_complete", "Finding the photograph wins the level")
	assert_true(game.screen is LevelCompleteScreen)
	assert_true(game.campaign.is_completed(0))
	assert_true(game.campaign.is_unlocked(1), "Level 2 unlocks")


func test_level_two_crossing() -> void:
	game.start_level(1)
	assert_eq(game.room_id, &"pond")
	assert_true(game.progress.repaired and game.progress.lens, "Level 2 starts with the tools")
	assert_has(game.progress.memories, "photograph")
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
	for wisp in game.room.wisps():
		wisp.visible = false
	game.player.position = Vector2(400, 430)
	game.player.route = path
	await wait_physics_frames(240)
	assert_gt(game.player.position.x, 840.0, "Milo walks across the bridge")
	game.nearest = &"archive"
	game.interact()
	assert_eq(game.room_id, &"pond", "The archive belongs to the next level")
	game.nearest = &"postcard"
	game.interact()
	await _finish_dialogue()
	game.nearest = &"pip"
	game.interact()
	assert_true(game.progress.delivered)
	await wait_physics_frames(1)
	game.end_dialogue()
	assert_eq(game.mode, "level_complete", "Returning the invitation wins the level")
	assert_true(game.campaign.is_unlocked(2))


func test_level_three_song_and_beacon() -> void:
	game.start_level(2)
	assert_eq(game.room_id, &"archive")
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
	await wait_seconds(2.0)
	assert_false(melody.previewing)
	var before: float = game.progress.battery
	melody.press((game.progress.SONG[0] + 1) % 3)
	assert_lt(game.progress.battery, before, "A wrong note costs a little charge")
	for length in game.progress.ROUNDS:
		for i in length:
			melody.press(game.progress.SONG[i])
	assert_true(game.progress.tuned and "song" in game.progress.memories, "Three rounds restore the song")
	await _finish_dialogue()
	assert_eq(game.progress.memories.size(), 3)
	game.nearest = &"beacon"
	game.interact()
	assert_eq(game.mode, "ending")
	assert_true(game.campaign.is_completed(2), "The finale completes the last level")


func test_level_select_lists_unlocked_levels() -> void:
	game.show_levels()
	assert_eq(game.mode, "levels")
	game.campaign.finish(0, [], [], 60.0)
	game.show_levels()
	game.start_level(1)
	assert_eq(game.mode, "play")
	assert_eq(game.progress.level, 1)


func test_continue_goes_to_next_unfinished_level() -> void:
	game.campaign.finish(0, [], [], 60.0)
	game.start(true)
	assert_eq(game.progress.level, 1, "Continue picks up at the first unfinished level")
	assert_eq(game.room_id, &"pond")


func test_restart_level_resets_its_state() -> void:
	game.start_level(1)
	game.progress.pip_joined = true
	game.progress.battery = 10.0
	game.restart_level()
	assert_false(game.progress.pip_joined)
	assert_eq(game.progress.battery, 80.0)
	assert_eq(game.level_time, 0.0)


func test_replay_resets_only_that_levels_stars() -> void:
	game.campaign.finish(0, ["courtyard_bench"], [], 60.0)
	game.campaign.finish(1, ["pond_dock"], [], 60.0)
	game.start_level(0)
	assert_false("courtyard_bench" in game.progress.stars, "This level's stars can be caught again")
	assert_has(game.progress.stars, "pond_dock", "Other levels' stars stay found")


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
	await game.transition(&"workshop", &"from_courtyard")
	game.nearest = &"courtyard"
	game.interact()
	await wait_physics_frames(2)
	assert_eq(game.room_id, &"courtyard")
	assert_lt(game.player.position.y, 360.0, "Leaving the workshop lands by its door")


func test_hud_shows_level_stars_and_memories() -> void:
	game.start_level(1)
	assert_eq(game.hud.level_badge.text, "LEVEL 2")
	assert_eq(game.hud.star_label.text, "0/3")
	game.progress.record_star("pond_dock")
	game.hud.refresh()
	assert_eq(game.hud.star_label.text, "1/3")
	assert_true(game.hud.lens_pill.visible, "Tools show once Milo has them")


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


func _hop_toward(direction: Vector2, frames := 40) -> void:
	game.player.touch_axis = direction
	await wait_physics_frames(4)
	game.player.jump()
	await wait_physics_frames(frames)
	game.player.touch_axis = Vector2.ZERO
	await wait_physics_frames(4)


func test_bench_blocks_walking_but_not_jumping() -> void:
	game.start(false)
	game.player.position = Vector2(148, 660)
	game.player.touch_axis = Vector2(0, -1)
	await wait_physics_frames(40)
	game.player.touch_axis = Vector2.ZERO
	assert_gt(game.player.position.y, 612.0, "Walking stops at the bench")
	await _hop_toward(Vector2(0, -1), 34)
	assert_lt(game.player.position.y, 568.0, "A jump clears the bench")


func test_jumping_grabs_a_star() -> void:
	game.start(false)
	var star: LanternStar = game.room.find_child("PathStar", true, false)
	game.player.position = star.position
	assert_false("courtyard_high" in game.progress.stars, "Standing under a star doesn't collect it")
	await wait_physics_frames(3)
	assert_false("courtyard_high" in game.progress.stars)
	game.player.jump()
	await wait_physics_frames(40)
	assert_has(game.progress.stars, "courtyard_high", "A jump under the star grabs it")
	assert_true(star.collected)


func test_thump_shakes_a_star_loose() -> void:
	game.start(false)
	var star: LanternStar = game.room.find_child("TreeStar", true, false)
	assert_false(star.is_showing(false), "The tree star starts hidden")
	game.player.position = star.position + Vector2(-60, 20)
	game.player.jump()
	await wait_physics_frames(45)
	assert_true(star.revealed, "Landing nearby shakes it loose")


func test_landing_in_water_returns_to_the_bank() -> void:
	game.start(false)
	await game.transition(&"pond", Vector2(480, 560))
	var start: Vector2 = game.player.position
	await _hop_toward(Vector2(1, 0), 40)
	assert_lt(game.player.position.x, 515.0, "Milo is back on the bank after a splash")
	assert_false(game.room.low_obstacle_at(game.player.position, game.progress).size() > 0, "Not standing in water")
	assert_lt(game.player.position.distance_to(start), 60.0)


func test_water_is_too_wide_to_skip_the_bridge() -> void:
	game.start(false)
	await game.transition(&"pond", Vector2(500, 440))
	game.player.touch_axis = Vector2(1, 0)
	Input.action_press(&"run")
	await wait_physics_frames(4)
	game.player.jump()
	await wait_physics_frames(45)
	Input.action_release(&"run")
	game.player.touch_axis = Vector2.ZERO
	assert_lt(game.player.position.x, 600.0, "Even a running jump can't cross before the bridge is fixed")


func test_stars_save_and_restore() -> void:
	var Progress = load("res://scripts/progress.gd")
	var state = Progress.new()
	assert_true(state.record_star("pond_dock"))
	assert_false(state.record_star("pond_dock"))
	assert_false(state.record_star("nope"))
	var restored = Progress.new()
	restored.restore(state.serialize())
	assert_eq(restored.stars, ["pond_dock"])


func test_flat_battery_is_a_loss_and_retry_restores() -> void:
	game.start(false)
	game.progress.collect("photograph")
	await game.transition(&"workshop", &"from_courtyard")
	game.progress.battery = 0.5
	game.progress.repaired = true
	game.progress.lens = true
	game.lens_on = true
	game._process(5.0)
	assert_eq(game.mode, "game_over", "An empty battery ends the run")
	assert_true(game.screen is GameOverScreen)
	game.retry_from_checkpoint()
	assert_eq(game.mode, "play")
	assert_eq(game.room_id, &"workshop", "Retry returns to the last room entered")
	assert_gte(game.progress.battery, 60.0, "Retry starts with a working charge")
	assert_has(game.progress.memories, "photograph", "Progress from before the checkpoint is kept")


func test_splash_costs_battery() -> void:
	game.start(false)
	await game.transition(&"pond", Vector2(480, 560))
	game.progress.battery = 60.0
	await _hop_toward(Vector2(1, 0), 40)
	assert_lt(game.progress.battery, 54.0, "A dunk drains the handheld (minus a little lamplight)")


func test_win_state_reached_by_finishing_the_story() -> void:
	game.start(false)
	for id in ["postcard", "song", "photograph"]:
		game.progress.collect(id)
	game.progress.tuned = true
	game.progress.delivered = true
	game.show_ending()
	assert_eq(game.mode, "ending")
	assert_true(game.progress.finished)


func test_finale_constellation_grows_with_discoveries() -> void:
	game.start(false)
	for id in ["postcard", "song", "photograph"]:
		game.progress.collect(id)
	game.progress.record_star("pond_dock")
	game.progress.record_star("archive_high")
	game.show_ending()
	assert_true(game.screen is FinaleScreen, "The beacon opens the finale")
	assert_eq(game.screen.found_count(), 5, "3 memories and 2 stars light 5 points")
	game.screen.on_back()
	assert_true(game.screen is EndingScreen, "Skipping goes to the ending card")
	assert_eq(game.mode, "ending")


func test_finale_plays_through_to_the_card() -> void:
	game.start(false)
	game.show_ending()
	await wait_seconds(11.5)
	var finale: FinaleScreen = game.screen
	assert_true(finale._note.text.contains("Same place, next summer."), "Milo writes the line")
	assert_true(finale._continue.visible)
	finale._continue.pressed.emit()
	assert_true(game.screen is EndingScreen)


func test_darkness_drains_and_lamps_recharge() -> void:
	game.start(false)
	game.progress.pip_joined = true
	await game.transition(&"pond", Vector2(300, 470))
	for wisp in game.room.wisps():
		wisp.visible = false
	game.progress.battery = 50.0
	game._process(2.0)
	assert_eq(game.light_state, "dark")
	assert_lt(game.progress.battery, 50.0, "Moonpond's darkness drains the light")
	var lamp: LampLight = game.room.lamps()[0]
	game.player.position = lamp.position + Vector2(0, 20)
	var before: float = game.progress.battery
	game._process(1.0)
	assert_eq(game.light_state, "lamp")
	assert_gt(game.progress.battery, before + 5.0, "Lamplight recharges the handheld")


func test_courtyard_is_dark_until_the_lamp_is_fixed() -> void:
	game.start(false)
	for wisp in game.room.wisps():
		wisp.visible = false
	game.progress.battery = 50.0
	game._process(2.0)
	assert_lt(game.progress.battery, 50.0, "The unlit garden drains the light")
	game.progress.repaired = true
	var before: float = game.progress.battery
	game._process(2.0)
	assert_eq(game.progress.battery, before, "Once the lamp is fixed the garden is safe")


func test_courtyard_wisp_leaves_when_the_lamp_is_lit() -> void:
	game.start(false)
	assert_eq(game.room.wisps().filter(func(w): return w.visible).size(), 1, "A wisp guards the dark path")
	game.progress.repaired = true
	await game.transition(&"courtyard", &"from_workshop")
	assert_eq(game.room.wisps().filter(func(w): return w.visible).size(), 0)
	assert_eq(game.room.lamps().size(), 2, "The garden lamp lights up")


func _wisp_room() -> ShadowWisp:
	game.start(false)
	game.progress.pip_joined = true
	await game.transition(&"pond", Vector2(300, 470))
	var wisp: ShadowWisp = game.room.find_child("WispPath", true, false)
	wisp.speed = 0.0
	return wisp


func test_wisp_touch_drains_and_knocks_back() -> void:
	var wisp := await _wisp_room()
	game.player.position = wisp.position + Vector2(10, 0)
	var before: float = game.progress.battery
	game._process(0.016)
	assert_lt(game.progress.battery, before - 10.0, "A wisp drinks a chunk of light")
	assert_gt(game.player.hurt_for, 0.0, "Milo gets a moment of safety")
	await wait_physics_frames(10)
	assert_gt(game.player.position.distance_to(wisp.position), 30.0, "Milo is pushed away")


func test_jumping_over_a_wisp_is_safe() -> void:
	var wisp := await _wisp_room()
	game.player.position = wisp.position + Vector2(10, 0)
	game.player.height = 50.0
	game.player.vertical_speed = 10.0
	var before: float = game.progress.battery
	game._process(0.016)
	assert_gt(game.progress.battery, before - 1.0, "No drain while sailing over a wisp")


func test_lens_holds_wisps_back() -> void:
	var wisp := await _wisp_room()
	game.progress.repaired = true
	game.progress.lens = true
	game.lens_on = true
	game.player.position = wisp.position + Vector2(120, 0)
	for i in 30:
		game._process(0.05)
	assert_gt(wisp.cowed, 0.6, "The lens's light makes the wisp shrink back")
	game.player.position = wisp.position + Vector2(10, 0)
	var before: float = game.progress.battery
	game._process(0.016)
	assert_gt(game.progress.battery, before - 2.0, "A cowed wisp can't drain")


func test_wisps_fade_once_the_room_is_restored() -> void:
	game.start(false)
	game.progress.tuned = true
	await game.transition(&"archive", &"from_pond")
	for wisp in game.room.wisps():
		assert_false(wisp.visible, "Archive wisps are gone after the song is restored")


func _land_on(stone: MusicStone) -> void:
	game.player.position = stone.position
	game.player.jump()
	await wait_physics_frames(40)


func test_music_stones_wake_a_star_in_lens_order() -> void:
	game.start_level(1)
	game.progress.pip_joined = true
	game.progress.bridge = true
	await game.transition(&"pond", Vector2(1000, 650))
	for wisp in game.room.wisps():
		wisp.visible = false
	game.lens_on = true
	game._update_stars()
	var stones := {}
	for stone in game.room.music_stones():
		stones[stone.note] = stone
		assert_gt(stone.hint, 0, "The lens numbers the stones")
	var star: LanternStar = game.room.find_child("StonesStar", true, false)
	var wrong: int = (game.progress.STONE_ORDER[0] + 1) % 3
	await _land_on(stones[wrong])
	assert_true(game.stone_notes.is_empty(), "A wrong first stone resets")
	for note in game.progress.STONE_ORDER:
		await _land_on(stones[note])
	assert_true(star.revealed, "Hopping the stones in order wakes the star")


func test_pip_boost_reaches_the_high_star() -> void:
	game.start(false)
	game.progress.pip_joined = true
	game.progress.bridge = true
	game.progress.delivered = true
	await game.transition(&"archive", &"from_pond")
	for wisp in game.room.wisps():
		wisp.visible = false
	var star: LanternStar = game.room.find_child("HighStar", true, false)
	game.player.position = star.position
	game.player.jump()
	await wait_physics_frames(45)
	assert_false("archive_high" in game.progress.stars, "A normal jump falls short")
	game.nearest = &"pip"
	game.interact()
	assert_gt(game.player.boost_for, 0.0, "Pip offers a boost")
	game.end_dialogue()
	game.player.position = star.position
	game.player.jump()
	await wait_physics_frames(50)
	assert_has(game.progress.stars, "archive_high", "The boosted jump reaches it")
