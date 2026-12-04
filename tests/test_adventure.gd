extends SceneTree
var failures := 0
func check(value: bool,reason: String) -> void:
	if not value:
		failures += 1
		push_error(reason)
func _initialize() -> void:
	var state = load("res://scripts/progress.gd").new()
	check(not state.complete(),"An empty journey must not be complete")
	state.drain(60,false,false)
	check(state.battery==100,"Walking and exploring must not cost battery")
	state.drain(10,true,true)
	check(state.battery<90,"Powered tools must drain battery")
	check(not state.rotate(0),"One repaired switch must not complete the circuit")
	state.rotate(1)
	state.rotate(1)
	check(state.rotate(2),"Right-down-right must repair the circuit")
	check(state.press_note(2)==-1 and state.notes.is_empty(),"Incorrect notes must reset the melody")
	check(state.press_note(0)==0 and state.press_note(2)==0 and state.press_note(1)==1,"Low-high-middle must restore the song")
	for id in ["postcard","song","photograph"]:
		check(state.collect(id),"Each memory must be collectible once")
	check(not state.collect("postcard"),"Memories must not duplicate")
	check(not state.complete(),"Pip must receive his postcard before the ending")
	state.delivered = true
	check(state.complete(),"All character resolutions must unlock the ending")
	check(state.record_echo("garden_echo") and not state.record_echo("garden_echo") and not state.record_echo("unknown"),"Optional echoes must be valid and unique")
	state.finished = true
	var restored = load("res://scripts/progress.gd").new()
	restored.restore(state.serialize())
	check(restored.complete() and restored.memories.size()==3,"Saved memories and story resolutions must survive restore")
	check(restored.finished and restored.echoes == ["garden_echo"],"The ending and collected echoes must survive a reload")
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child.call_deferred(game)
	await process_frame
	await process_frame
	game.start(false)
	check(game.entities.has("nia") and game.entities.has("workshop"),"The courtyard must have Nia and an explorable workshop")
	check(game.player.sprite.sprite_frames.get_animation_names().size()==4,"Milo needs four facing directions")
	for direction in ["0","1","2","3"]:
		check(game.player.sprite.sprite_frames.get_frame_count(direction)==6,"Every direction must have a walk loop")
	game.click_world(game.entities.nia.point+Vector2(0,-115))
	check(game.pending=="nia","Clicking a character’s visible head must interact, not just walk there")
	game.player.position = Vector2(400,500)
	var before_x: float = game.player.position.x
	game.player.touch_axis = Vector2(1,0)
	for frame in range(30): await physics_frame
	check(game.player.position.x>before_x+40,"Real character movement must cross the courtyard")
	game.player.touch_axis = Vector2.ZERO
	var release_position: Vector2 = game.player.position
	for frame in range(12): await physics_frame
	check(game.player.velocity.length()<1 and game.player.position.distance_to(release_position)<12,"Milo must brake promptly when movement is released")
	game.transition("workshop",Vector2(640,600))
	check(game.entities.has("circuit") and game.entities.has("photograph"),"The workshop must support repair and exploration")
	game.show_circuit()
	game.rotate_circuit(0)
	game.rotate_circuit(1)
	game.rotate_circuit(1)
	game.rotate_circuit(2)
	check(game.progress.repaired and game.progress.lens and game.progress.speaker,"Nia's repair must install the tools")
	while game.mode=="dialogue": game.next_dialogue()
	game.transition("courtyard",Vector2(330,482))
	check(not game.echo_visible("garden_echo"),"A garden echo must be hidden with the lens off")
	game.toggle_lens()
	check(game.echo_visible("garden_echo"),"The lens must uncover the garden echo")
	game.nearest = "garden_echo"
	game.interact()
	check("garden_echo" in game.progress.echoes and not game.echo_visible("garden_echo"),"Collecting a revealed echo must archive it and remove its marker")
	while game.mode=="dialogue": game.next_dialogue()
	game.transition("pond",Vector2(360,530))
	game.nearest = "pip"
	game.interact()
	while game.mode=="dialogue": game.next_dialogue()
	for frame in range(90): await process_frame
	game.lens_on = true
	game.pip_arriving = false
	game.nearest = "lever"
	game.interact()
	check(game.progress.bridge,"Pip and Milo must open the crossing together")
	while game.mode=="dialogue": game.next_dialogue()
	var path: PackedVector2Array = game.nav.get_point_path(Vector2i(20,21),Vector2i(48,21))
	check(not path.is_empty(),"The opened crossing must be physically navigable")
	game.player.position = Vector2(400,430)
	game.player.route = game.nav.get_point_path(Vector2i(20,21),Vector2i(48,21))
	for frame in range(240): await physics_frame
	check(game.player.position.x>840,"Milo must actually walk across the restored bridge")
	game.nearest = "postcard"
	game.interact()
	while game.mode=="dialogue": game.next_dialogue()
	game.nearest = "pip"
	game.interact()
	check(game.progress.delivered,"Pip must react to receiving his postcard")
	while game.mode=="dialogue": game.next_dialogue()
	game.transition("archive",Vector2(500,400))
	game.lens_on = true
	check(not game.echo_visible("archive_echo"),"The archive echo needs both tools")
	game.speaker_on = true
	check(game.echo_visible("archive_echo"),"Both tools must reveal the archive echo")
	game.show_melody()
	game.preview_melody()
	check(game.previewing_melody and game.note_buttons[0].text.begins_with("♪"),"The reference recording must mark the first note visually")
	game.press_note(0)
	check(game.progress.notes.is_empty(),"Input during recording must not alter the attempt")
	await create_timer(2.1).timeout
	check(not game.previewing_melody,"The player must regain control after the reference recording")
	game.press_note(0)
	game.press_note(2)
	game.press_note(1)
	check(game.progress.tuned and "song" in game.progress.memories,"The archive puzzle must recover Nia's song")
	while game.mode=="dialogue": game.next_dialogue()
	game.progress.collect("photograph")
	game.nearest = "beacon"
	game.interact()
	check(game.mode=="ending","The beacon must reach the complete ending")
	game.resume()
	game.pending = "beacon"
	game.show_device()
	check(game.pending.is_empty(),"Opening the handheld must cancel queued interactions")
	check(game.mode=="device" and not game.hud.visible,"Handheld must pause play and hide the HUD")
	var before_battery: float = game.progress.battery
	game._process(10)
	check(game.progress.battery==before_battery,"Power must pause in the handheld")
	game.show_device("map")
	check(game.mode=="device","Map navigation must stay inside the handheld")
	game.resume()
	game.show_controls(true)
	check(game.mode=="controls","Controls must be available from home")
	game.sound_enabled = false
	game.music.stop()
	game.song.stop()
	game.chime.stop()
	await create_timer(0.3).timeout
	game.queue_free()
	await process_frame
	await process_frame
	print("2D ADVENTURE TESTS: "+("PASS" if failures==0 else str(failures)+" FAILURES"))
	quit.call_deferred(failures)
