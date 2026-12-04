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
	await _shot("01_title")
	game.start(false)
	await get_tree().create_timer(1.5).timeout
	await _shot("02_courtyard")
	game.player.position = game.entities.nia.approach_point(Vector2(400, 300))
	game.nearest = &"nia"
	game.interact()
	await get_tree().create_timer(1.0).timeout
	await _shot("03_dialogue")
	game.end_dialogue()
	game.show_device()
	await _shot("04_handheld")
	game.show_device("map")
	await _shot("05_map")
	game.resume()
	game.show_controls(false)
	await _shot("06_settings")
	game.resume()
	await game.transition(&"workshop", &"from_courtyard")
	game.nearest = &"circuit"
	game.interact()
	await _shot("07_circuit")
	game.resume()
	game.say("photograph")
	await get_tree().create_timer(1.0).timeout
	await _shot("07b_milo_dialogue")
	game.end_dialogue()
	game.progress.repaired = true
	game.progress.lens = true
	game.progress.speaker = true
	game.progress.pip_joined = true
	game.progress.bridge = true
	await game.transition(&"pond", &"from_courtyard")
	game.lens_on = true
	await _shot("08_pond")
	game.player.position = game.entities.pip.approach_point(Vector2.ZERO)
	game.nearest = &"pip"
	game.interact()
	await get_tree().create_timer(1.0).timeout
	await _shot("08b_pip_dialogue")
	game.end_dialogue()
	await game.transition(&"archive", &"from_pond")
	game.speaker_on = true
	game.nearest = &"melody"
	game.interact()
	await _shot("09_melody")
	for id in ["postcard", "song", "photograph"]:
		game.progress.collect(id)
	for id in ["garden_echo", "pond_echo"]:
		game.progress.echoes.append(id)
	for id in game.progress.STAR_IDS.slice(0, 6):
		game.progress.record_star(id)
	game.show_ending()
	await get_tree().create_timer(2.0).timeout
	await _shot("10a_finale_meteors")
	await get_tree().create_timer(9.0).timeout
	await _shot("10b_finale_note")
	game.show_ending_card()
	await _shot("10_ending")
	game.show_guide()
	await _shot("12_guide")
	game._battery_ran_out()
	await _shot("13_game_over")
	game.show_title()
	game.show_cast()
	await _shot("11_cast")
	get_tree().quit()
