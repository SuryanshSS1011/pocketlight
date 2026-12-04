class_name Game
extends Node2D
## Runs Pocketlight: loads room scenes, routes interactions, owns saving and settings,
## and opens UI screens. Story state lives in Progress (scripts/progress.gd); dialogue
## text lives in dialogue/garden.dialogue; room layouts live in scenes/rooms/.

signal room_changed(id: StringName)

const Progress = preload("res://scripts/progress.gd")
const Actor = preload("res://scripts/actor.gd")
const DIALOGUE: Resource = preload("res://dialogue/garden.dialogue")
const SAVE := "user://lantern-garden-2d.json"
const SAVE_PENDING := "user://lantern-garden-2d.tmp"
const SETTINGS := "user://settings-2d.cfg"
const ROOMS := {
	&"courtyard": preload("res://scenes/rooms/courtyard.tscn"),
	&"workshop": preload("res://scenes/rooms/workshop.tscn"),
	&"pond": preload("res://scenes/rooms/pond.tscn"),
	&"archive": preload("res://scenes/rooms/archive.tscn"),
}
const ROOM_NAMES := {"courtyard": "The Lantern Garden", "workshop": "Nia’s Workshop", "pond": "Moonpond", "archive": "The Old Archive"}
## id: [journal title, tool that reveals it, quote]
const ECHOES := {
	"garden_echo": ["Nia’s first light", "lens", "Nia: ‘I made this lantern so you could find us when the road brought you back.’"],
	"pond_echo": ["A promise at Moonpond", "speaker", "Pip: ‘If you miss next summer, I’ll keep the letter. There’s always a summer after that.’"],
	"archive_echo": ["The blank page", "both", "Milo: ‘I left a page for the next trip. I think I was afraid there wouldn’t be one.’"],
}
const INTERACT_RANGE := 88.0
const TOUCH_CENTER := Vector2(115, 685)
const SONG: AudioStream = preload("res://assets/memory-song.wav")

var progress = Progress.new()
var mode := "title"
var room_id: StringName = &"courtyard"
var room: Room
var player: CharacterBody2D
var nav: AStarGrid2D
## id -> Interactable for the current room.
var entities: Dictionary = {}
var nearest: StringName = &""
var pending: StringName = &""
var lens_on := false
var speaker_on := false
var pip_arriving := false
var low_power_warned := false
var room_visited: Array[String] = []
var time := 0.0

# Settings
var sound_enabled := true
var volumes := {"Master": 0.7, "Music": 0.8, "SFX": 0.9, "UI": 0.7}
var reduced_motion := false:
	set(value):
		reduced_motion = value
		Juice.reduced_motion = value
		if camera_rig:
			camera_rig.reduced_motion = value

var hud: Hud
var screen: Screen
var screen_layer: CanvasLayer
var fader: Fader
var camera_rig: CameraRig
var lens_overlay: LensOverlay
var gloom_overlay: GloomOverlay
## "lamp", "dark" or "safe": where Milo is standing, shown in the HUD.
var light_state := "safe"
var song_player: AudioStreamPlayer
var touch_index := -1
var test_mode := false


func _ready() -> void:
	test_mode = test_mode or "--test" in OS.get_cmdline_user_args()
	UI.compact = DisplayServer.is_touchscreen_available() or DisplayServer.window_get_size().y < 520
	song_player = AudioStreamPlayer.new()
	song_player.stream = SONG
	song_player.bus = &"SFX"
	song_player.volume_db = -8
	song_player.finished.connect(func():
		if sound_enabled and speaker_on: song_player.play())
	add_child(song_player)
	hud = Hud.new()
	hud.game = self
	add_child(hud)
	screen_layer = CanvasLayer.new()
	screen_layer.layer = 5
	add_child(screen_layer)
	fader = Fader.new()
	add_child(fader)
	camera_rig = CameraRig.new()
	add_child(camera_rig)
	camera_rig.reduced_motion = reduced_motion
	lens_overlay = LensOverlay.new()
	lens_overlay.game = self
	add_child(lens_overlay)
	gloom_overlay = GloomOverlay.new()
	gloom_overlay.game = self
	add_child(gloom_overlay)
	load_settings()
	load_room(&"courtyard", &"default")
	show_title()


# --- Rooms ---------------------------------------------------------------------------------

func load_room(id: StringName, spawn: Variant = &"default") -> void:
	if is_instance_valid(room):
		remove_child(room)
		room.queue_free()
	room_id = id
	if String(id) not in room_visited:
		room_visited.append(String(id))
	room = ROOMS[id].instantiate()
	add_child(room)
	move_child(room, 0)
	room.apply_flags(progress)
	if camera_rig:
		camera_rig.reset()
	entities.clear()
	for item in room.actors.get_children():
		if item is Interactable:
			entities[String(item.id)] = item
	pending = &""
	nearest = &""
	player = CharacterBody2D.new()
	player.set_script(Actor)
	player.game = self
	var point: Vector2 = spawn if spawn is Vector2 else room.spawn_point(spawn)
	player.position = Vector2(clampf(point.x, 110, 1180), clampf(point.y, 160, 755))
	room.actors.add_child(player)
	nav = room.build_navigation(progress)
	if id == &"pond" and progress.pip_joined:
		_place_pip_on_plate(not progress.bridge and pip_arriving)
	_refresh_entities()
	hud.refresh()
	_take_checkpoint()
	room_changed.emit(id)
	queue_redraw()


func _place_pip_on_plate(walking: bool) -> void:
	if not walking and entities.has("pip"):
		entities.pip.position = room.spawn_point(&"pip_plate")


## Walk through a door: fade out, swap rooms, fade in.
func transition(id: StringName, spawn: Variant = &"default") -> void:
	lens_on = false
	speaker_on = false
	song_player.stop()
	Sfx.play(&"door")
	if not test_mode and is_inside_tree():
		mode = "transition"
		await fader.fade_out()
	load_room(id, spawn)
	play_music()
	save_game()
	if mode == "transition":
		mode = "play"
	hud.show_room_card(ROOM_NAMES[String(id)])
	if not test_mode:
		await fader.fade_in()


func echo_visible(id: String) -> bool:
	if id not in ECHOES or id in progress.echoes:
		return false
	match ECHOES[id][1]:
		"lens": return lens_on
		"speaker": return speaker_on and progress.bridge
		"both": return lens_on and speaker_on
	return false


func _refresh_entities() -> void:
	for id in entities:
		var item: Interactable = entities[id]
		var show := true
		if item.kind == "echo":
			show = echo_visible(id)
		elif id in ["postcard", "photograph"]:
			show = id not in progress.memories
		elif id == "battery":
			var battery_id := "garden" if room_id == &"courtyard" else String(room_id)
			show = battery_id not in progress.batteries and (room_id != &"courtyard" or (progress.lens and lens_on))
		item.visible = show
	if room_id == &"pond" and entities.has("pip"):
		entities.pip.set_expression(0 if not progress.bridge else (3 if progress.delivered else 2))


# --- Frame update --------------------------------------------------------------------------

func _process(delta: float) -> void:
	time += delta
	if mode != "play":
		return
	if progress.drain(delta, lens_on, speaker_on) or _update_light(delta):
		_battery_ran_out()
		return
	if progress.battery > 25:
		low_power_warned = false
	elif not low_power_warned:
		low_power_warned = true
		Sfx.play(&"low_battery")
		toast("Battery low. Switch off tools you are not using.")
	_refresh_entities()
	_update_stars()
	nearest = &""
	var closest := 100.0
	for id in entities:
		var item: Interactable = entities[id]
		if not item.visible:
			continue
		var distance := player.position.distance_to(item.position)
		if distance < closest:
			closest = distance
			nearest = id
	if not pending.is_empty():
		if not entities.has(pending) or not entities[pending].visible:
			pending = &""
		elif player.position.distance_to(entities[pending].position) < INTERACT_RANGE:
			nearest = pending
			pending = &""
			player.route.clear()
			interact()
	if room_id == &"pond" and pip_arriving and entities.has("pip"):
		var target := room.spawn_point(&"pip_plate")
		var pip: Interactable = entities.pip
		pip.position = pip.position.move_toward(target, 95 * delta)
		if pip.position.distance_to(target) < 3:
			pip_arriving = false
	hud.refresh()
	queue_redraw()


## Loss state: the battery is flat. Play stops on the game-over screen.
func _battery_ran_out() -> void:
	progress.battery = 0
	lens_on = false
	speaker_on = false
	song_player.stop()
	Sfx.play(&"low_battery", 0.7)
	if not test_mode and sound_enabled:
		Music.stop(1.5)
	open_screen(GameOverScreen.new(), "game_over")


## Darkness, lamps and shadow wisps. Returns true if the light just ran out.
func _update_light(delta: float) -> bool:
	if not is_instance_valid(room) or not is_instance_valid(player):
		return false
	var soft := 0.5 if progress.gentle else 1.0
	if room.in_lamplight(player.position):
		light_state = "lamp"
		var lamp: LampLight = room.lamps().filter(func(l): return l.covers(player.position))[0]
		progress.battery = minf(100.0, progress.battery + lamp.recharge * delta)
	elif room.darkness > 0.0:
		light_state = "dark"
		progress.battery = maxf(0.0, progress.battery - room.darkness * soft * delta)
	else:
		light_state = "safe"
	for wisp in room.wisps():
		if not wisp.visible:
			continue
		if wisp.gone_when_flag != "" and bool(progress.get(wisp.gone_when_flag)) and wisp.is_active():
			wisp.dissolve()
			Sfx.play(&"echo_found", 0.8)
			continue
		wisp.step(delta, player.position, lens_on)
		if player.hurt_for <= 0.0 and wisp.touches(player.position, player.height):
			progress.battery = maxf(0.0, progress.battery - ShadowWisp.DRAIN * (0.6 if progress.gentle else 1.0))
			player.knock_back(player.position - wisp.position)
			Sfx.play(&"gloom")
			if camera_rig:
				camera_rig.shake(6.0)
			if not _wisp_hint_shown:
				_wisp_hint_shown = true
				toast("A shadow wisp drank some light! Jump over them, or shine the lens to hold them back.")
	return progress.battery <= 0.0


var _wisp_hint_shown := false


## Snapshot taken whenever Milo enters a room; "Try again" returns here.
var checkpoint := {}


func _take_checkpoint() -> void:
	checkpoint = {"progress": progress.serialize().duplicate(true), "room": room_id, "position": player.position, "visited": room_visited.duplicate()}


## Restart from the last room entry with at least a working charge, so a loss never loops.
func retry_from_checkpoint() -> void:
	if checkpoint.is_empty():
		new_game()
		return
	progress.restore(checkpoint.progress.duplicate(true))
	progress.battery = maxf(progress.battery, 60.0)
	room_visited = checkpoint.visited.duplicate()
	lens_on = false
	speaker_on = false
	close_screen()
	mode = "play"
	hud.visible = true
	load_room(checkpoint.room, checkpoint.position)
	play_music()
	save_game()
	toast("Fresh batteries. Back to where the light was.")


func _draw() -> void:
	if mode == "title":
		return
	if room_id == &"courtyard" and progress.repaired:
		for i in 5:
			draw_circle(Vector2(810, 405), 35 + i * 13, Color(1, 0.75, 0.32, 0.025 + (0.0 if reduced_motion else sin(time * 2.0) * 0.006)))
	if room_id == &"pond":
		if not progress.bridge and lens_on:
			for i in 5:
				draw_circle(Vector2(546 + i * 48, 435 + sin(i) * 12), 14, Color(0.88, 0.92, 0.65, 0.65))
		if progress.pip_joined:
			draw_circle(Vector2(442, 522), 23, Color(0.91, 0.75, 0.40, 0.22))
	if room_id == &"archive" and speaker_on:
		for i in 5:
			var radius := fmod(time * 45 + i * 40, 180)
			draw_arc(Vector2(650, 327), radius, 0, TAU, 48, Color(0.52, 0.83, 0.9, (1 - radius / 180) * 0.22), 2)
	for i in (0 if reduced_motion else 20):
		var p := Vector2(100 + fmod(i * 113.0, 1090), 275 + fmod(i * 89.0, 465))
		p += Vector2(sin(time * .6 + i) * 8, cos(time * .5 + i) * 6)
		draw_circle(p, 1.2 + sin(time + i) * 0.5, Color(1, 0.86, 0.49, 0.25 + sin(time * 1.2 + i) * 0.18))
	for id in ECHOES:
		if entities.has(id) and echo_visible(id):
			var center: Vector2 = entities[id].position - Vector2(0, 30)
			var glow := Color("f7da8a") if ECHOES[id][1] == "lens" else Color("a7e6e0")
			draw_circle(center, 19, Color(glow, 0.14))
			draw_arc(center, 14 if reduced_motion else 14 + sin(time * 3) * 2, 0, TAU, 24, glow, 2.0, true)
			draw_colored_polygon(PackedVector2Array([center + Vector2(0, -8), center + Vector2(6, 0), center + Vector2(0, 8), center + Vector2(-6, 0)]), glow)
	if is_instance_valid(player) and not player.route.is_empty():
		var destination: Vector2 = player.route[-1]
		var marker := Color("fff0c6") if pending.is_empty() else Color("efba71")
		draw_arc(destination, 12, 0, TAU, 28, Color(marker, 0.84), 2, true)
		draw_circle(destination, 3, marker, true, -1, true)
		if not reduced_motion:
			for i in range(2, mini(player.route.size() - 1, 13), 3):
				draw_circle(player.route[i], 2.2, Color(marker, 0.54), true, -1, true)
	if not nearest.is_empty() and entities.has(nearest):
		var ring_radius := 29.0 if reduced_motion else 29.0 + sin(time * 4.0) * 1.5
		draw_arc(entities[nearest].position + Vector2(0, 5), ring_radius, 0, TAU, 36, Color(0.98, 0.86, 0.56, 0.7), 2)


# --- Input ---------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if mode != "play":
		return
	if event.is_action_pressed(&"interact"):
		interact()
	elif event.is_action_pressed(&"jump") and not event.is_echo():
		player.jump()
	elif event.is_action_pressed(&"handheld"):
		show_device()
	elif event.is_action_pressed(&"lens"):
		toggle_lens()
	elif event.is_action_pressed(&"speaker"):
		toggle_speaker()
	elif event.is_action_pressed(&"pause"):
		show_pause()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		click_world(to_world(event.position))
	elif event is InputEventScreenTouch:
		if event.pressed and touch_index == -1 and event.position.distance_to(TOUCH_CENTER) < 84:
			touch_index = event.index
			player.touch_axis = ((event.position - TOUCH_CENTER) / 52).limit_length()
		elif not event.pressed and event.index == touch_index:
			player.touch_axis = Vector2.ZERO
			touch_index = -1
		elif event.pressed:
			click_world(to_world(event.position))
	elif event is InputEventScreenDrag and event.index == touch_index:
		player.touch_axis = ((event.position - TOUCH_CENTER) / 52).limit_length()


## Screen position to room position (accounts for camera zoom and shake).
func to_world(screen_point: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_point


func click_world(point: Vector2) -> void:
	pending = &""
	var best := INF
	for id in entities:
		var item: Interactable = entities[id]
		if item.visible and item.hit(point):
			var distance := point.distance_squared_to(item.hit_center())
			if distance < best:
				best = distance
				pending = id
	if not pending.is_empty():
		if player.position.distance_to(entities[pending].position) < INTERACT_RANGE:
			nearest = pending
			pending = &""
			player.route.clear()
			player.velocity = Vector2.ZERO
			interact()
			return
		point = entities[pending].approach_point(player.position)
	walk_to(point)


func walk_to(point: Vector2) -> void:
	var start_cell := Vector2i(player.position / Room.CELL)
	var end_cell := Vector2i(clampi(int(point.x / Room.CELL), 0, Room.GRID.x - 1), clampi(int(point.y / Room.CELL), 0, Room.GRID.y - 1))
	player.route.clear()
	if nav.is_in_boundsv(start_cell):
		if not nav.is_point_solid(end_cell):
			player.route = nav.get_point_path(start_cell, end_cell)
		else:
			var candidates: Array[Vector2i] = []
			for x in range(maxi(0, end_cell.x - 5), mini(Room.GRID.x, end_cell.x + 6)):
				for y in range(maxi(0, end_cell.y - 5), mini(Room.GRID.y, end_cell.y + 6)):
					if not nav.is_point_solid(Vector2i(x, y)):
						candidates.append(Vector2i(x, y))
			candidates.sort_custom(func(a, b): return Vector2(a - end_cell).length_squared() < Vector2(b - end_cell).length_squared())
			for cell in candidates:
				player.route = nav.get_point_path(start_cell, cell)
				if not player.route.is_empty():
					break
	if player.route.is_empty():
		pending = &""
		toast("That path is blocked. Try another way.")
	elif player.route.size() > 1 and player.position.distance_to(player.route[0]) < 16:
		player.route.remove_at(0)


# --- Story ---------------------------------------------------------------------------------

func interact() -> void:
	if mode != "play" or not entities.has(nearest):
		return
	var id := String(nearest)
	var item: Interactable = entities[id]
	player.face(item.position if item.kind == "npc" else item.hit_center())
	if item.kind == "echo":
		if echo_visible(id) and progress.record_echo(id):
			_discovery(item, &"echo_found")
			save_game()
			say(id)
		return
	if item.kind == "door":
		if id == "pond" and room_id == &"courtyard" and not progress.repaired:
			toast("The crossing is dark. Nia can repair your handheld first.")
		elif id == "archive" and not progress.bridge:
			toast("The archive is across the water. Find a way over the pond.")
		else:
			transition(item.target_room, item.target_spawn)
		return
	match id:
		"nia":
			say("nia_hints" if progress.repaired else "nia_intro")
		"lamp":
			say("lamp_lit" if progress.repaired else "lamp_dark")
		"tree":
			toast("The lens reveals a pair of spare batteries behind the blossoms." if lens_on else "Something glints between the roots. Try the handheld’s lens.")
		"circuit":
			if progress.repaired:
				say("nia_circuit_done")
			else:
				open_screen(CircuitPuzzle.new(), "circuit")
		"battery":
			var battery_id := "garden" if room_id == &"courtyard" else String(room_id)
			if battery_id in progress.batteries or (room_id == &"courtyard" and not lens_on):
				return
			progress.batteries.append(battery_id)
			progress.battery = minf(100, progress.battery + 35)
			_discovery(item)
			item.visible = false
			toast("Fresh batteries. Charge is now %d%%." % ceili(progress.battery))
			save_game()
		"photograph":
			if progress.collect("photograph"):
				_discovery(item)
				save_game()
				say("photograph")
		"pip":
			talk_pip()
		"lever":
			if progress.bridge:
				toast("Pip has secured the crossing. It is safe to return whenever you like.")
			elif not lens_on:
				toast("The mechanism has a hidden connection. Switch on your lens to inspect it.")
			elif not progress.pip_joined:
				toast("The lever needs a friend on the pressure plate. Ask Pip for help.")
			elif pip_arriving:
				toast("Give Pip a moment to reach the plate.")
			else:
				progress.bridge = true
				load_room(&"pond", player.position)
				_place_pip_on_plate(false)
				camera_rig.shake(7.0)
				Sfx.play(&"puzzle_solved", 0.9)
				save_game()
				say("pip_bridge")
		"postcard":
			if progress.bridge and progress.collect("postcard"):
				_discovery(item)
				save_game()
				say("postcard")
		"melody":
			if not speaker_on:
				toast("The music pedestal is silent. Switch on the handheld’s speaker.")
			elif progress.tuned:
				say("melody_known")
			else:
				song_player.stop()
				open_screen(MelodyPuzzle.new(), "melody")
		"beacon":
			if progress.complete():
				show_ending()
			else:
				toast("The beacon needs Pip’s returned postcard, the song, and Milo’s photograph.")


func talk_pip() -> void:
	if "postcard" in progress.memories and not progress.delivered:
		progress.delivered = true
		save_game()
		say("pip_delivered")
	elif not progress.pip_joined:
		progress.pip_joined = true
		pip_arriving = true
		save_game()
		say("pip_meet")
	elif _boost_target() != null:
		player.boost_for = 8.0
		entities.pip.set_expression(2)
		say("pip_boost")
	else:
		say("pip_together" if progress.delivered else "pip_waiting")


## An uncollected star in this room that only a Pip boost can reach.
func _boost_target() -> LanternStar:
	for star in room.stars():
		if star.needs_boost and String(star.id) not in progress.stars:
			return star
	return null


func boost_used() -> void:
	Sfx.play(&"jump", 1.25)
	if entities.has("pip"):
		entities.pip.set_expression(3)


# --- Jumping: stars, thumps and splashes -----------------------------------------------------

var _star_hint_shown := false
const SPLASH_COST := 12.0
var _splash_hint_shown := false


func _update_stars() -> void:
	if not is_instance_valid(room) or not is_instance_valid(player):
		return
	for stone in room.music_stones():
		stone.hint = (Progress.MELODY.find(stone.note) + 1) if progress.gentle and progress.tuned and "pond_stones" not in progress.stars else 0
	for star in room.stars():
		star.lens_on = lens_on
		star.collected = String(star.id) in progress.stars
		if not star.is_showing(lens_on):
			continue
		if not _star_hint_shown and player.position.distance_to(star.position) < 260:
			_star_hint_shown = true
			toast("A lantern star hangs just out of reach. Jump to grab it (Space / B).")
		if star.can_grab(player.position, player.height):
			collect_star(star)


func collect_star(star: LanternStar) -> void:
	if not progress.record_star(String(star.id)):
		return
	star.collected = true
	var found: int = progress.stars.size()
	var total: int = Progress.STAR_IDS.size()
	Sfx.play(&"star", 1.0 + found * 0.04)
	hud.burst(star.position - Vector2(0, star.current_height()))
	if camera_rig:
		camera_rig.shake(3.0)
	toast("Lantern star %d of %d" % [found, total])
	save_game()
	if found == total:
		say("stars_all")


## Called by Milo after every safe landing. A landing near a hidden star shakes it loose,
## and landing on a singing stone plays its note.
func player_landed(at: Vector2) -> void:
	if not is_instance_valid(room):
		return
	for stone in room.music_stones():
		if stone.hit(at):
			_play_stone(stone)
	for star in room.stars():
		if star.hidden_until_thump and not star.revealed and String(star.id) not in progress.stars \
				and at.distance_to(star.position) < star.thump_radius:
			star.reveal()
			Sfx.play(&"thump")
			if camera_rig and not reduced_motion:
				camera_rig.shake(4.0)
			toast("Something shook loose!")


var stone_notes: Array[int] = []


func _play_stone(stone: MusicStone) -> void:
	stone.ring()
	Sfx.play([&"note_low", &"note_middle", &"note_high"][stone.note])
	if not progress.tuned or "pond_stones" in progress.stars:
		if not progress.tuned:
			toast("The stone hums a note, as if it’s waiting for a song.")
		return
	stone_notes.append(stone.note)
	var expected: int = Progress.MELODY[stone_notes.size() - 1]
	if stone.note != expected:
		stone_notes.clear()
		Sfx.play(&"back", 0.8)
		toast("The tune slips away. Start again from the first note.")
		return
	if stone_notes.size() == Progress.MELODY.size():
		stone_notes.clear()
		for star in room.stars():
			if star.id == &"pond_stones":
				star.reveal()
		for s in room.music_stones():
			s.ring()
		Sfx.play(&"puzzle_solved")
		toast("Nia’s melody rings across the water, and a star rises from the stones!")


## Called by Milo when he comes down in water or on top of a low obstacle.
func bad_landing(surface: String, at: Vector2) -> void:
	if surface == "water":
		Sfx.play(&"splash")
		# A dunk soaks the handheld: one of the ways the battery (and the game) can run out.
		progress.battery = maxf(progress.battery - SPLASH_COST * (0.5 if progress.gentle else 1.0), 0.0)
		if progress.battery <= 0.0:
			_battery_ran_out()
			return
		hud.burst(at, Color("9fd6e8"))
		if not _splash_hint_shown:
			_splash_hint_shown = true
			toast("Splash! The handheld got wet and lost some charge. Milo scrambles back to dry ground.")
	else:
		Sfx.play(&"thump", 0.8)
		toast("No room to land there.")


func _discovery(item: Node2D, sound: StringName = &"pickup") -> void:
	Sfx.play(sound)
	Juice.collect(item)
	hud.burst(item.position - Vector2(0, 30))


## Called by CircuitPuzzle when every dial lines up.
func finish_circuit() -> void:
	progress.repaired = true
	progress.lens = true
	progress.speaker = true
	progress.battery = 100
	Sfx.play(&"puzzle_solved")
	save_game()
	say("nia_repaired")


## Called by MelodyPuzzle when the tune is repeated correctly.
func finish_melody() -> void:
	progress.collect("song")
	Sfx.play(&"puzzle_solved")
	save_game()
	say("melody_solved")


func toggle_lens() -> void:
	if not progress.lens:
		toast("Nia can install a lens after the workshop circuit is repaired.")
		return
	lens_on = not lens_on
	Sfx.ui(&"lens_on" if lens_on else &"lens_off")
	toast("The lens reveals forgotten connections and hidden batteries." if lens_on else "Lens off. You are saving power.")


func toggle_speaker() -> void:
	if not progress.speaker:
		toast("The handheld needs Nia’s speaker upgrade first.")
		return
	speaker_on = not speaker_on
	Sfx.ui(&"speaker_on" if speaker_on else &"lens_off")
	if speaker_on and sound_enabled:
		song_player.play()
	else:
		song_player.stop()
	toast("The speaker traces forgotten music. The archive is listening." if speaker_on else "Speaker off. You are saving power.")


func current_objective() -> String:
	if progress.finished: return "Explore the garden and find any echoes you missed."
	if not progress.repaired: return "Repair the lantern circuit." if room_id == &"workshop" else "Find Nia beside the workshop door."
	if not progress.pip_joined: return "Find Pip beside the broken Moonpond crossing."
	if not progress.bridge: return "Use the lens. Let Pip hold the crossing plate."
	if "postcard" not in progress.memories: return "Explore the far shore for Pip’s postcard."
	if not progress.delivered: return "Return the postcard to Pip."
	if not progress.tuned: return "Listen to the archive’s forgotten melody."
	if "photograph" not in progress.memories: return "The workshop holds one more memory."
	return "Bring every memory to the archive’s save beacon."


func toast(text: String) -> void:
	hud.toast(text)


# --- Screens -------------------------------------------------------------------------------

func open_screen(next: Screen, next_mode: String) -> Screen:
	close_screen()
	mode = next_mode
	hud.visible = false
	if is_instance_valid(player):
		player.route.clear()
		player.touch_axis = Vector2.ZERO
	pending = &""
	touch_index = -1
	screen = next
	screen.game = self
	screen_layer.add_child(screen)
	screen.build()
	return screen


func close_screen() -> void:
	if is_instance_valid(screen):
		screen.queue_free()
		screen_layer.remove_child(screen)
	screen = null


func resume() -> void:
	close_screen()
	if camera_rig:
		camera_rig.release()
	hud.visible = true
	mode = "play"
	hud.refresh()


## Start a dialogue cue from dialogue/garden.dialogue.
## The dialogue box sits at the bottom unless it would hide someone in the conversation
## and the top position would not.
func _dialogue_box_on_top(feet: Array[float]) -> bool:
	var hidden_low := false
	var hidden_high := false
	for y in feet:
		var screen_feet := camera_rig.settled_screen_point(Vector2(0, y)).y
		hidden_low = hidden_low or screen_feet > 505.0
		hidden_high = hidden_high or screen_feet - 150.0 < 300.0
	return hidden_low and not hidden_high


func say(cue: String) -> void:
	var speaker := cue.get_slice("_", 0)
	var focus_point := player.position
	if entities.has(speaker) and entities[speaker].visible:
		focus_point = (player.position + entities[speaker].position) / 2.0
	camera_rig.focus(focus_point - Vector2(0, 60))
	var feet: Array[float] = [player.position.y]
	if entities.has(speaker) and entities[speaker].visible:
		feet.append(entities[speaker].position.y)
	var balloon := DialogueBalloon.new()
	balloon.at_top = _dialogue_box_on_top(feet)
	open_screen(balloon, "dialogue")
	balloon.start(DIALOGUE, cue, [self, progress])


## Skip the rest of the current conversation (used by tests and the Skip button).
func end_dialogue() -> void:
	if mode == "dialogue" and screen is DialogueBalloon:
		screen.finish()


func show_title() -> void:
	mode = "title"
	lens_on = false
	speaker_on = false
	song_player.stop()
	if not test_mode:
		Music.play(&"title")
	open_screen(TitleScreen.new(), "title")


func show_pause() -> void:
	if mode != "play":
		return
	save_game()
	open_screen(PauseMenu.new(), "pause")


func show_controls(from_home := false) -> void:
	var settings: SettingsScreen = SettingsScreen.new()
	settings.from_home = from_home
	open_screen(settings, "controls")


func show_cast() -> void:
	open_screen(CastScreen.new(), "cast")


func show_device(page := "tools") -> void:
	if mode not in ["play", "device"]:
		return
	var handheld: Handheld = Handheld.new()
	handheld.page = page
	open_screen(handheld, "device")


func show_ending() -> void:
	progress.finished = true
	lens_on = false
	speaker_on = false
	song_player.stop()
	Sfx.play(&"puzzle_solved")
	if not test_mode and sound_enabled:
		Music.play(&"ending", 2.0)
	save_game()
	open_screen(FinaleScreen.new(), "ending")


## After the finale (or its Skip): the closing card with the run's summary.
func show_ending_card() -> void:
	open_screen(EndingScreen.new(), "ending")


func start(continue_save: bool) -> void:
	var gentle: bool = progress.gentle
	progress = Progress.new()
	progress.gentle = gentle
	low_power_warned = false
	pip_arriving = false
	room_visited.clear()
	var target_room: StringName = &"courtyard"
	var spawn: Variant = &"default"
	if continue_save:
		var data := read_save()
		if not data.is_empty():
			progress.restore(data.get("progress", {}))
			progress.gentle = gentle
			# Never continue straight into another blackout.
			progress.battery = maxf(progress.battery, 40.0)
			var saved_room := StringName(str(data.get("room", "courtyard")))
			if ROOMS.has(saved_room):
				target_room = saved_room
			var point = data.get("position", [])
			if point is Array and point.size() == 2 and typeof(point[0]) in [TYPE_INT, TYPE_FLOAT] and typeof(point[1]) in [TYPE_INT, TYPE_FLOAT]:
				spawn = Vector2(float(point[0]), float(point[1]))
			var visited = data.get("visited", [])
			if visited is Array:
				for id in visited:
					if str(id) in ROOM_NAMES and str(id) not in room_visited:
						room_visited.append(str(id))
	load_room(target_room, spawn)
	resume()
	play_music()
	toast("Welcome back. Your discoveries are safe in the handheld." if continue_save else "Find Nia by the workshop. She knows what this garden has forgotten.")
	hud.show_room_card(ROOM_NAMES[String(target_room)])
	if not continue_save and not test_mode:
		show_guide()


func show_guide() -> void:
	open_screen(GuideScreen.new(), "guide")


func new_game() -> void:
	clear_save()
	start(false)


func play_music() -> void:
	if sound_enabled and not test_mode:
		Music.play(room_id)


## Ground under Milo, for footstep sounds.
func surface_at(point: Vector2) -> StringName:
	match room_id:
		&"workshop": return &"footstep_wood"
		&"archive": return &"footstep_stone"
		&"pond":
			return &"footstep_wood" if progress.bridge and point.x > 505 and point.x < 815 else &"footstep_grass"
	return &"footstep_grass"


# --- Saving --------------------------------------------------------------------------------

func read_save() -> Dictionary:
	var file := FileAccess.open(SAVE, FileAccess.READ)
	if file == null:
		return {}
	var data = JSON.parse_string(file.get_as_text())
	if data is Dictionary and data.get("progress") is Dictionary:
		return data
	return {}


func has_save() -> bool:
	return not read_save().is_empty()


func clear_save() -> void:
	if not test_mode and FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)


func save_game() -> void:
	if test_mode or not is_instance_valid(player):
		return
	var file := FileAccess.open(SAVE_PENDING, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"progress": progress.serialize(), "room": String(room_id), "position": [player.position.x, player.position.y], "visited": room_visited}))
	file.flush()
	var result := file.get_error()
	file.close()
	if result == OK:
		DirAccess.rename_absolute(SAVE_PENDING, SAVE)


func apply_audio() -> void:
	Sfx.enabled = sound_enabled
	for bus in volumes:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0:
			AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.001, volumes[bus])))
			AudioServer.set_bus_mute(index, not sound_enabled and bus == "Master")


func save_settings() -> void:
	apply_audio()
	if test_mode:
		return
	var settings := ConfigFile.new()
	settings.set_value("audio", "enabled", sound_enabled)
	for bus in volumes:
		settings.set_value("audio", bus.to_lower(), volumes[bus])
	settings.set_value("game", "gentle", progress.gentle)
	settings.set_value("game", "reduced_motion", reduced_motion)
	settings.set_value("display", "fullscreen", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	settings.save(SETTINGS)


func load_settings() -> void:
	var settings := ConfigFile.new()
	if test_mode or settings.load(SETTINGS) != OK:
		apply_audio()
		return
	sound_enabled = bool(settings.get_value("audio", "enabled", true))
	for bus in volumes:
		var fallback: float = settings.get_value("audio", "volume", volumes[bus]) if bus == "Master" else volumes[bus]
		volumes[bus] = clampf(float(settings.get_value("audio", bus.to_lower(), fallback)), 0, 1)
	progress.gentle = bool(settings.get_value("game", "gentle", false))
	reduced_motion = bool(settings.get_value("game", "reduced_motion", false))
	apply_audio()
