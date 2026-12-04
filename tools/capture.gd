extends Node
## Dev tool: renders key screens to PNG for visual review.
## xvfb-run godot --path . res://tools/capture.tscn -- --out=/tmp/shots
## Store-page clip: add --write-movie /tmp/clip/f.png --fixed-fps 30 before the scene and
## pass -- --clip to play a short scripted walk instead.

var out := "user://shots"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	if "--wisps" in OS.get_cmdline_user_args():
		_wisps_clip.call_deferred()
	elif "--stars" in OS.get_cmdline_user_args():
		_stars_clip.call_deferred()
	elif "--jump" in OS.get_cmdline_user_args():
		_jump_clip.call_deferred()
	elif "--clip" in OS.get_cmdline_user_args():
		_clip.call_deferred()
	else:
		_run.call_deferred()


## Moonpond at night: Milo hops a shadow wisp, gets caught by the next pass, then
## recharges in lamplight (pass -- --wisps).
func _wisps_clip() -> void:
	var game: Game = load("res://scenes/main.tscn").instantiate()
	game.test_mode = true
	add_child(game)
	game.start(false)
	game.progress.repaired = true
	game.progress.lens = true
	game.progress.speaker = true
	game.progress.pip_joined = true
	game.progress.battery = 72
	game._wisp_hint_shown = false
	await game.transition(&"pond", Vector2(180, 690))
	var wisp: ShadowWisp = game.room.find_child("WispPath", true, false)
	wisp.position = wisp.origin + Vector2(40, 0)
	wisp.speed = 0.0
	await get_tree().create_timer(0.4).timeout
	game.player.touch_axis = Vector2(1, 0)
	await get_tree().create_timer(0.55).timeout
	game.player.jump()
	await get_tree().create_timer(0.9).timeout
	game.player.touch_axis = Vector2(-1, 0)
	await get_tree().create_timer(1.1).timeout
	game.player.touch_axis = Vector2.ZERO
	await get_tree().create_timer(1.0).timeout
	game.toggle_lens()
	wisp.speed = 45.0
	game.player.touch_axis = Vector2(0.2, -1)
	await get_tree().create_timer(1.2).timeout
	game.player.touch_axis = Vector2.ZERO
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()


## Milo grabs a lantern star, hops the bench for another, then thumps one out of the tree.
func _stars_clip() -> void:
	var game: Game = load("res://scenes/main.tscn").instantiate()
	game.test_mode = true
	add_child(game)
	game.start(false)
	game._star_hint_shown = true
	var path_star: Node2D = game.room.find_child("PathStar", true, false)
	game.player.position = path_star.position + Vector2(-150, 10)
	await get_tree().create_timer(0.5).timeout
	game.player.touch_axis = Vector2(1, 0)
	await get_tree().create_timer(0.62).timeout
	game.player.jump()
	await get_tree().create_timer(0.5).timeout
	game.player.touch_axis = Vector2.ZERO
	await get_tree().create_timer(0.9).timeout
	game.player.position = Vector2(148, 680)
	game.player.touch_axis = Vector2(0, -1)
	await get_tree().create_timer(0.35).timeout
	game.player.jump()
	await get_tree().create_timer(0.6).timeout
	game.player.touch_axis = Vector2.ZERO
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()


## Milo hops along the courtyard path (pass -- --jump).
func _jump_clip() -> void:
	var game: Game = load("res://scenes/main.tscn").instantiate()
	game.test_mode = true
	add_child(game)
	game.start(false)
	game.player.position = Vector2(380, 560)
	await get_tree().create_timer(0.4).timeout
	game.player.touch_axis = Vector2(1, 0)
	for i in 3:
		game.player.jump()
		await get_tree().create_timer(0.7).timeout
	game.player.touch_axis = Vector2.ZERO
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()


## Milo crosses the courtyard at dusk, switches on the lens and finds the garden echo.
func _clip() -> void:
	var game: Game = load("res://scenes/main.tscn").instantiate()
	game.test_mode = true
	add_child(game)
	game.start(false)
	game.progress.repaired = true
	game.progress.lens = true
	game.progress.speaker = true
	await game.transition(&"courtyard", Vector2(260, 600))
	await get_tree().create_timer(0.6).timeout
	var echo: Interactable = game.entities.garden_echo
	game.walk_to(echo.approach_point(game.player.position))
	await get_tree().create_timer(1.4).timeout
	game.toggle_lens()
	await get_tree().create_timer(1.8).timeout
	game.player.route.clear()
	game.nearest = &"garden_echo"
	game.interact()
	await get_tree().create_timer(2.6).timeout
	get_tree().quit()


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)


func _run() -> void:
	var game: Game = load("res://scenes/main.tscn").instantiate()
	game.test_mode = true
	add_child(game)
	game.campaign.finish(0, ["courtyard_bench", "courtyard_high", "workshop_rafter"], ["garden_echo"], 154.0)
	game.show_title()
	await _shot("01_title")
	game.show_levels()
	await _shot("01b_levels")
	game.start_level(0)
	await get_tree().create_timer(2.6).timeout
	await _shot("02_courtyard")
	game.player.position = game.entities.nia.approach_point(Vector2(400, 300))
	game.nearest = &"nia"
	game.interact()
	await get_tree().create_timer(1.0).timeout
	await _shot("03_dialogue")
	game.end_dialogue()
	await game.transition(&"workshop", &"from_courtyard")
	game.nearest = &"circuit"
	game.interact()
	for index in [0, 1, 5]:
		game.screen.rotate_tile(index)
	await _shot("07_circuit")
	game.resume()
	game.progress.repaired = true
	game.progress.lens = true
	game.progress.speaker = true
	game.lens_on = true
	game.progress.battery = 22
	await get_tree().create_timer(2.6).timeout
	await _shot("07c_workshop_lens")
	game.show_device()
	await _shot("04_handheld")
	game.show_device("map")
	await _shot("05_map")
	game.resume()
	game.progress.collect("photograph")
	game.progress.record_star("courtyard_bench")
	game.level_time = 131
	game.complete_level()
	await _shot("06_level_complete")
	game.start_level(1)
	game.progress.pip_joined = true
	game.progress.bridge = true
	await game.transition(&"pond", Vector2(1000, 640))
	game.lens_on = true
	game.speaker_on = true
	await get_tree().create_timer(2.6).timeout
	await _shot("08_pond")
	game.start_level(2)
	game.speaker_on = true
	game.nearest = &"melody"
	game.interact()
	game.progress.melody_round = 1
	game.screen._update_round()
	game.screen.press(game.progress.SONG[0])
	game.screen.press(game.progress.SONG[1])
	await _shot("09_melody")
	game.resume()
	game._battery_ran_out()
	await _shot("13_game_over")
	game.show_pause()
	game.resume()
	game.show_pause()
	await _shot("14_pause")
	game.resume()
	game.show_guide()
	await _shot("12_guide")
	get_tree().quit()
