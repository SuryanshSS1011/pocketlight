extends Node2D

const Progress = preload("res://scripts/progress.gd")
const Actor = preload("res://scripts/actor.gd")
const UIArt = preload("res://scripts/ui_art.gd")
const LCD_INK := Color("223a32")
const LCD_PAPER := Color("bfcba0")
const INK := Color("292839")
const PAPER := Color("fff0d1")
const GOLD := Color("eac783")
const MUTED := Color("bac9c7")
const NIGHT := Color("162530")
const SAVE := "user://lantern-garden-2d.json"
const SAVE_PENDING := "user://lantern-garden-2d.tmp"
const ROOM_NAMES := {"courtyard":"The Lantern Garden","workshop":"Nia’s Workshop","pond":"Moonpond","archive":"The Old Archive"}
var progress = Progress.new()
var mode := "title"
var room := "courtyard"
var player: CharacterBody2D
var world: Node2D
var entities: Dictionary = {}
var obstacles: Array[Rect2] = []
var nav := AStarGrid2D.new()
var overlay: Control
var hud: Control
var title_font: Font
var interface_font := FontVariation.new()
var italic_font := FontFile.new()
var objective: Label
var battery_icon: Control
var tool_status: Label
var battery_label: Label
var room_label: Label
var prompt: Button
var toast_label: Label
var nearest := ""
var pending := ""
var lens_on := false
var speaker_on := false
var time := 0.0
var toast_time := 0.0
var music: AudioStreamPlayer
var song: AudioStreamPlayer
var chime: AudioStreamPlayer
var sound_enabled := true
var reduced_motion := false
var volume := 0.7
var compact_ui := false
var test_mode := false
var capture_mode := false
var dialogue_lines: Array[String] = []
var dialogue_index := 0
var dialogue_text: Label
var dialogue_done: Callable
var pip_arriving := false
var touch_index := -1
var touch_origin := Vector2.ZERO
var touch_knob: Panel
const TOUCH_CENTER := Vector2(115,685)
var controls_home := false
var room_visited: Array[String] = []
var circuit_faces: Array[Control] = []
var circuit_status: Label
var note_status: Label
var note_buttons: Array[Button] = []
var previewing_melody := false
var low_power_warned := false
const ECHOES := {
	"garden_echo": ["Nia’s first light","lens","Nia: ‘I made this lantern so you could find us when the road brought you back.’"],
	"pond_echo": ["A promise at Moonpond","speaker","Pip: ‘If you miss next summer, I’ll keep the letter. There’s always a summer after that.’"],
	"archive_echo": ["The blank page","both","Milo: ‘I left a page for the next trip. I think I was afraid there wouldn’t be one.’"],
}

func _ready() -> void:
	test_mode = "--test" in OS.get_cmdline_user_args()
	capture_mode = Array(OS.get_cmdline_user_args()).any(func(arg): return str(arg).begins_with("--capture"))
	compact_ui = DisplayServer.is_touchscreen_available() or DisplayServer.window_get_size().y < 520
	var interface_face := FontFile.new()
	interface_face.data = FileAccess.get_file_as_bytes("res://assets/interface-font.bin")
	interface_face.fallbacks = [ThemeDB.fallback_font]
	interface_font.base_font = interface_face
	interface_font.variation_opentype = {"weight": 650}
	interface_font.variation_embolden = 0.35
	italic_font.data = FileAccess.get_file_as_bytes("res://assets/italic-font.bin")
	var storybook := FontVariation.new()
	storybook.base_font = preload("res://assets/storybook.ttf")
	storybook.variation_opentype = {"weight": 650, "optical_size": 36}
	title_font = storybook
	_audio()
	_ui()
	load_settings()
	load_room("courtyard",Vector2(480,620))
	show_title()
	if capture_mode:
		start(false)
		await get_tree().create_timer(0.8).timeout
		var image_path := "res://../low-battery-2d-gameplay.png"
		for capture_room in ["workshop","pond","archive"]:
			if "--capture-"+capture_room in OS.get_cmdline_user_args():
				progress.repaired = true
				progress.lens = true
				progress.speaker = true
				progress.bridge = true
				progress.pip_joined = true
				load_room(capture_room,Vector2(900,580) if capture_room=="pond" else Vector2(600,610))
				toast_time = 0
				toast_label.visible = false
				image_path = "res://../low-battery-2d-"+capture_room+".png"
				await get_tree().create_timer(0.3).timeout
		if "--capture-device" in OS.get_cmdline_user_args():
			show_device()
			image_path = "res://../low-battery-2d-handheld.png"
			await get_tree().create_timer(0.2).timeout
		RenderingServer.force_draw()
		get_viewport().get_texture().get_image().save_png(image_path)
		music.stop()
		song.stop()
		get_tree().quit()

func _audio() -> void:
	music = AudioStreamPlayer.new()
	music.stream = load("res://assets/garden-ambience.wav")
	music.volume_db = -23
	add_child(music)
	music.finished.connect(func():
		if sound_enabled and mode != "title": music.play())
	song = AudioStreamPlayer.new()
	song.stream = load("res://assets/memory-song.wav")
	song.volume_db = -19
	add_child(song)
	song.finished.connect(func():
		if sound_enabled and speaker_on: song.play())
	chime = AudioStreamPlayer.new()
	chime.stream = load("res://assets/discovery.wav")
	chime.volume_db = -14
	add_child(chime)

func panel(rect: Rect2,parent: Node,color: Color = NIGHT) -> Panel:
	var control := Panel.new()
	control.position = rect.position
	control.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color,0.96)
	style.border_color = Color("817d79") if color == NIGHT else color.darkened(0.28)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	control.add_theme_stylebox_override("panel",style)
	parent.add_child(control)
	return control

func label(value: String,rect: Rect2,parent: Node,font_size: int = 20,color: Color = PAPER,serif: bool = false) -> Label:
	var control := Label.new()
	control.text = value
	control.position = rect.position
	control.size = rect.size
	control.add_theme_font_size_override("font_size",font_size)
	control.add_theme_color_override("font_color",color)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.add_theme_font_override("font",title_font if serif else interface_font)
	parent.add_child(control)
	return control

func button(value: String,rect: Rect2,parent: Node,callback: Callable,accent: bool = false) -> Button:
	var control := Button.new()
	control.text = value
	control.position = rect.position
	control.size = rect.size
	control.add_theme_font_override("font",interface_font)
	control.add_theme_font_size_override("font_size",25 if compact_ui and mode != "device" else 19)
	if compact_ui and mode != "device": control.size.y = maxf(rect.size.y,70)
	for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		control.add_theme_color_override(state,NIGHT if accent else PAPER)
	var style := StyleBoxFlat.new()
	style.bg_color = GOLD if accent else Color("342e46")
	style.border_color = Color("8a7e97")
	style.set_border_width_all(1)
	style.set_corner_radius_all(13)
	style.shadow_color = Color("0a161d")
	style.shadow_size = 3
	style.shadow_offset = Vector2(0,3)
	control.add_theme_stylebox_override("normal",style)
	var hover := style.duplicate()
	hover.bg_color = Color("f8da98") if accent else Color("514661")
	control.add_theme_stylebox_override("hover",hover)
	control.add_theme_stylebox_override("pressed",hover)
	var focus := style.duplicate()
	focus.draw_center = false
	focus.shadow_size = 0
	focus.border_color = PAPER
	focus.set_border_width_all(3)
	control.add_theme_stylebox_override("focus",focus)
	control.pressed.connect(callback)
	parent.add_child(control)
	return control

func image(texture: Texture2D,rect: Rect2,parent: Node) -> TextureRect:
	var control := TextureRect.new()
	control.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	control.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	control.texture = texture
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(control)
	control.position = rect.position
	control.size = rect.size
	return control

func _ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(hud)
	var heading := panel(Rect2(24,20,565,96),hud)
	room_label = label("",Rect2(18,4,525,42),heading,33,PAPER,true)
	objective = label("",Rect2(18,51,525,35),heading,17,MUTED)
	var status := panel(Rect2(980,20,276,86),hud)
	battery_icon = UIArt.battery(status,Vector2(15,21),func(): return progress.battery,MUTED,GOLD)
	battery_label = label("",Rect2(57,10,65,41),status,22,GOLD)
	battery_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tool_status = label("",Rect2(15,55,215,24),status,15,MUTED)
	button("Handheld",Rect2(1107,28,134,55),hud,show_device)
	button("Pause",Rect2(1134,119,122,54) if compact_ui else Rect2(1166,119,90,42),hud,show_pause)
	prompt = button("",Rect2(380,690,520,90) if compact_ui else Rect2(430,704,420,55),hud,interact,true)
	prompt.visible = false
	toast_label = label("",Rect2(230,620,820,68),hud,21,PAPER)
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_color_override("font_shadow_color",NIGHT)
	toast_label.add_theme_constant_override("shadow_offset_y",2)
	if DisplayServer.is_touchscreen_available():
		var joy := panel(Rect2(40,610,150,150),hud,Color("293c45"))
		joy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ring := joy.get_theme_stylebox("panel") as StyleBoxFlat
		ring.set_corner_radius_all(75)
		touch_knob = panel(Rect2(48,48,54,54),joy,Color("716780"))
		touch_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var knob_style := touch_knob.get_theme_stylebox("panel") as StyleBoxFlat
		knob_style.set_corner_radius_all(27)

func modal() -> Control:
	previewing_melody = false
	if is_instance_valid(overlay): overlay.queue_free()
	hud.visible = false
	player.route.clear()
	pending = ""
	touch_index = -1
	player.touch_axis = Vector2.ZERO
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.get_parent().add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.025,0.045,0.065,0.66)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	return overlay

func show_title() -> void:
	mode = "title"
	lens_on = false
	speaker_on = false
	music.stop()
	song.stop()
	var root := modal()
	var cover := image(load("res://assets/cover.png"),Rect2(0,0,1280,800),root)
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,0.45,1.0])
	gradient.colors = PackedColorArray([Color("081522"),Color("081522cc"),Color("08152213")])
	var scrim := GradientTexture2D.new()
	scrim.gradient = gradient
	scrim.width = 1280
	scrim.height = 8
	image(scrim,Rect2(0,0,1280,800),root).stretch_mode = TextureRect.STRETCH_SCALE
	label("Pocketlight",Rect2(72,143,720,137),root,99,PAPER,true)
	label("The Lantern Garden",Rect2(79,271,610,59),root,38,GOLD,true)
	var italic := FontVariation.new()
	italic.base_font = italic_font
	italic.variation_opentype = {"weight": 450}
	var tagline := label("Some memories need a little light",Rect2(81,367,630,54),root,29,PAPER)
	tagline.add_theme_font_override("font",italic)
	var saved := read_save()
	var has_save := not saved.is_empty()
	var start_button := button("Continue" if has_save else "Play",Rect2(80,465,412,68),root,func(): start(has_save),true)
	start_button.add_theme_font_override("font",title_font)
	start_button.add_theme_font_size_override("font_size",28)
	start_button.grab_focus.call_deferred()
	button("Controls & settings",Rect2(80,549,226,59),root,func(): show_controls(true))
	button("Meet the cast",Rect2(324,549,168,59),root,show_cast)

func start(continue_save: bool) -> void:
	var gentle_preference: bool = progress.gentle
	progress = Progress.new()
	low_power_warned = false
	progress.gentle = gentle_preference
	room_visited.clear()
	room = "courtyard"
	var position_start := Vector2(480,620)
	if continue_save:
		var data := read_save()
		if not data.is_empty():
			progress.restore(data.get("progress",{}))
			room = str(data.get("room","courtyard"))
			if room not in ROOM_NAMES: room = "courtyard"
			var point = data.get("position",[480,620])
			if point is Array and point.size()==2 and (point[0] is float or point[0] is int) and (point[1] is float or point[1] is int):
				position_start = Vector2(float(point[0]),float(point[1]))
			var visited = data.get("visited",[])
			if visited is Array:
				for id in visited:
					if str(id) in ROOM_NAMES and str(id) not in room_visited: room_visited.append(str(id))
	progress.gentle = gentle_preference
	load_room(room,position_start)
	resume()
	if sound_enabled: music.play()
	toast("Welcome back. Your discoveries are safe in the handheld." if continue_save else "Find Nia by the workshop. She knows what this garden has forgotten.")

func resume() -> void:
	if is_instance_valid(overlay): overlay.queue_free()
	hud.visible = true
	mode = "play"
	update_hud()

func show_pause() -> void:
	if mode != "play": return
	save_game()
	mode = "pause"
	var root := panel(Rect2(400,165,480,470),modal())
	label("A little breathing room",Rect2(28,22,420,60),root,36,PAPER,true)
	label("Your memories are safe.",Rect2(28,100,420,40),root,21,MUTED)
	var back := button("Continue exploring",Rect2(28,166,424,52),root,resume,true)
	back.grab_focus.call_deferred()
	button("Controls & settings",Rect2(28,236,424,52),root,func(): show_controls(false))
	button("Return home",Rect2(28,306,424,52),root,show_title)
	label("Progress saves after discoveries.",Rect2(28,391,425,32),root,17,MUTED)

func show_controls(home: bool = false) -> void:
	controls_home = home
	mode = "controls"
	var root := panel(Rect2(250,85,780,630),modal())
	label("Controls & settings",Rect2(32,18,710,60),root,42,PAPER,true)
	label("Move: WASD / arrows, or click a path\nRun: hold Shift   ·   Interact: E or click an object\nHandheld: H   ·   Lens: L   ·   Speaker: M\nPause / close: Escape   ·   Dialogue: Enter\n\nTouch: drag the left pad to move. Tap a path\nor object to walk there and interact.",Rect2(32,96,710,230),root,22)
	button("Gentle battery: "+("ON" if progress.gentle else "OFF"),Rect2(32,339,345,48),root,func():
		progress.gentle = not progress.gentle
		save_settings()
		show_controls(home))
	button("Sound: "+("ON" if sound_enabled else "OFF"),Rect2(399,339,345,48),root,func():
		sound_enabled = not sound_enabled
		if not sound_enabled: music.stop(); song.stop()
		elif not home: music.play()
		save_settings()
		show_controls(home))
	label("Sound volume",Rect2(32,410,240,30),root,19,MUTED)
	var slider := HSlider.new()
	slider.position = Vector2(270,410)
	slider.size = Vector2(474,32)
	slider.min_value = 0
	slider.max_value = 1
	slider.step = 0.05
	slider.value = volume
	slider.value_changed.connect(func(value: float):
		volume = value
		AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.001,volume)))
		save_settings())
	root.add_child(slider)
	button("Ambient motion: "+("Reduced" if reduced_motion else "Full"),Rect2(32,458,345,62),root,func():
		reduced_motion = not reduced_motion
		save_settings()
		show_controls(home))
	var back := button("Back",Rect2(399,458,345,62),root,show_title if home else back_to_pause,true)
	back.grab_focus.call_deferred()

func back_to_pause() -> void:
	resume()
	show_pause()

func show_cast() -> void:
	mode = "cast"
	var root := panel(Rect2(90,70,1100,660),modal())
	label("Every memory belongs to someone.",Rect2(36,20,1030,65),root,43,PAPER,true)
	for i in range(3):
		var person: String = ["milo","pip","nia"][i]
		image(portrait(person),Rect2(35+i*355,100,300,315),root)
		label(["Milo · The keeper","Pip · The courier","Nia · The tinkerer"][i],Rect2(35+i*355,420,320,35),root,23,GOLD)
		var description := label(["He remembers places through\nthe things people leave behind.","He knows the garden’s shortcuts\nand never leaves a friend behind.","She repairs forgotten machines\nand hears stories in their songs."][i],Rect2(35+i*355,464,322,76),root,18)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var back := button("Back home",Rect2(380,572,340,48),root,show_title,true)
	back.grab_focus.call_deferred()

func atlas(path: String,rect: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = load("res://assets/"+path+".png")
	texture.region = rect
	return texture

func cast_frame(person: String,expression: int = 0) -> Texture2D:
	var texture: Texture2D = load("res://assets/cast.png")
	var cell := Vector2(texture.get_width()/4.0,texture.get_height()/2.0)
	return atlas("cast",Rect2(Vector2(expression,0 if person=="pip" else 1)*cell,Vector2(cell.x,cell.y-22 if person=="pip" else cell.y)))

func portrait(person: String,expression: int = 0) -> Texture2D:
	if person=="milo":
		var texture: Texture2D = load("res://assets/milo.png")
		return atlas("milo",Rect2(0,0,texture.get_width()/6.0,texture.get_height()/4.0*0.73))
	var cast_texture: Texture2D = load("res://assets/cast.png")
	var cell := Vector2(cast_texture.get_width()/4.0,cast_texture.get_height()/2.0)
	return atlas("cast",Rect2(Vector2(expression,0 if person=="pip" else 1)*cell,Vector2(cell.x,cell.y*0.7)))

func prop(index: int) -> Texture2D:
	return atlas("props",[Rect2(0,0,650,610),Rect2(680,0,410,600),Rect2(1100,0,436,600),Rect2(10,630,630,380),Rect2(700,630,410,390),Rect2(1170,600,366,424)][index])

func npc(person: String,point: Vector2) -> Sprite2D:
	var node := Sprite2D.new()
	node.texture = cast_frame(person)
	node.scale = Vector2.ONE*(150.0/node.texture.get_height())
	node.position = point
	node.offset.y = -node.texture.get_height()*0.41
	world.add_child(node)
	return node

func add_entity(id: String,title: String,point: Vector2,kind: String,index: int = -1) -> void:
	var node: Node2D
	if id in ["nia","pip"]:
		node = npc(id,point)
	elif index>=0:
		var item := Sprite2D.new()
		item.texture = prop(index)
		var height_px := 130.0 if index in [1,2] else (55.0 if index in [4,5] else 210.0)
		item.scale = Vector2.ONE*height_px/item.texture.get_height()
		item.offset.y = -item.texture.get_height()*0.38
		item.position = point
		world.add_child(item)
		node = item
	else:
		node = Node2D.new()
		node.position = point
		world.add_child(node)
	entities[id] = {"title":title,"point":point,"kind":kind,"node":node}

func obstacle(rect: Rect2) -> void:
	obstacles.append(rect)
	var body := StaticBody2D.new()
	var collider := CollisionShape2D.new()
	var bounds := RectangleShape2D.new()
	bounds.size = rect.size
	collider.shape = bounds
	collider.position = rect.get_center()
	body.add_child(collider)
	world.add_child(body)

func load_room(id: String,spawn: Vector2) -> void:
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	room = id
	if room not in room_visited: room_visited.append(room)
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	entities.clear()
	obstacles.clear()
	pending = ""
	nearest = ""
	var background := Sprite2D.new()
	background.texture = load("res://assets/"+room+".png")
	background.centered = false
	background.scale = Vector2(1280.0/background.texture.get_width(),800.0/background.texture.get_height())
	background.z_index = -20
	world.add_child(background)
	obstacle(Rect2(-50,-50,1380,180))
	obstacle(Rect2(-50,780,1380,60))
	obstacle(Rect2(-50,0,140,800))
	obstacle(Rect2(1200,0,100,800))
	match room:
		"courtyard":
			obstacle(Rect2(360,90,590,105))
			add_entity("nia","Talk to Nia",Vector2(510,337),"npc")
			add_entity("workshop","Enter the workshop",Vector2(647,203),"door")
			add_entity("lamp","Inspect the garden lamp",Vector2(810,455),"lamp",1)
			add_entity("pond","Follow the Moonpond path",Vector2(1120,450),"door")
			add_entity("tree","Look behind the flowering tree",Vector2(975,625),"secret",0)
			add_entity("garden_echo","Read the lantern’s inscription",Vector2(330,482),"echo")
			obstacle(Rect2(957,610,36,24))
			if progress.lens and "garden" not in progress.batteries: add_entity("battery","Take spare batteries",Vector2(1015,649),"battery",5)
		"workshop":
			obstacle(Rect2(160,120,940,120))
			add_entity("nia","Ask Nia about the handheld",Vector2(478,360),"npc")
			add_entity("circuit","Repair the lantern circuit",Vector2(680,286),"circuit",2)
			add_entity("photograph","Inspect the old photograph",Vector2(1040,447),"memory",4)
			add_entity("courtyard","Return to the courtyard",Vector2(650,728),"door")
			if "workshop" not in progress.batteries: add_entity("battery","Take spare batteries",Vector2(320,412),"battery",5)
		"pond":
			obstacle(Rect2(515,100,290,304))
			obstacle(Rect2(515,474,290,362))
			if not progress.bridge: obstacle(Rect2(515,404,290,70))
			if progress.bridge:
				var bridge_sprite := Sprite2D.new()
				bridge_sprite.texture = load("res://assets/bridge.png")
				bridge_sprite.position = Vector2(660,435)
				bridge_sprite.scale = Vector2(365.0/bridge_sprite.texture.get_width(),125.0/bridge_sprite.texture.get_height())
				bridge_sprite.z_index = -5
				world.add_child(bridge_sprite)
			add_entity("pip","Talk to Pip",Vector2(385,505),"npc")
			add_entity("lever","Inspect the crossing lever",Vector2(454,454),"lever",2)
			add_entity("postcard","Recover Pip’s postcard",Vector2(965,622),"memory",4)
			add_entity("pond_echo","Listen to the old recording",Vector2(900,540),"echo")
			add_entity("archive","Enter the old archive",Vector2(1115,315),"door")
			add_entity("courtyard","Return to Nia’s garden",Vector2(147,545),"door")
			if "pond" not in progress.batteries: add_entity("battery","Take spare batteries",Vector2(1030,435),"battery",5)
		"archive":
			obstacle(Rect2(160,120,945,127))
			add_entity("melody","Inspect the music pedestal",Vector2(650,350),"melody",2)
			add_entity("beacon","Restore the save beacon",Vector2(985,305),"beacon",1)
			add_entity("archive_echo","Recover the blank page",Vector2(810,520),"echo")
			add_entity("pond","Return to Moonpond",Vector2(200,696),"door")
			add_entity("pip","Talk to Pip",Vector2(395,599),"npc")
	player = CharacterBody2D.new()
	player.set_script(Actor)
	player.game = self
	player.position = Vector2(clampf(spawn.x,110,1180),clampf(spawn.y,160,755))
	world.add_child(player)
	_build_navigation()
	update_hud()
	queue_redraw()

func _build_navigation() -> void:
	nav.region = Rect2i(0,0,64,40)
	nav.cell_size = Vector2(20,20)
	nav.offset = Vector2(10,10)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for x in range(64):
		for y in range(40):
			var point := Vector2(x*20+10,y*20+10)
			nav.set_point_solid(Vector2i(x,y),false)
			for bounds in obstacles:
				if bounds.grow(12).has_point(point): nav.set_point_solid(Vector2i(x,y),true); break

func walk_to(point: Vector2) -> void:
	var start_cell := Vector2i(player.position/20)
	var end_cell := Vector2i(clampi(int(point.x/20),0,63),clampi(int(point.y/20),0,39))
	player.route.clear()
	if nav.is_in_boundsv(start_cell):
		if not nav.is_point_solid(end_cell):
			player.route = nav.get_point_path(start_cell,end_cell)
		else:
			var candidates: Array[Vector2i] = []
			for x in range(maxi(0,end_cell.x-5),mini(64,end_cell.x+6)):
				for y in range(maxi(0,end_cell.y-5),mini(40,end_cell.y+6)):
					var cell := Vector2i(x,y)
					if not nav.is_point_solid(cell): candidates.append(cell)
			candidates.sort_custom(func(a,b): return Vector2(a-end_cell).length_squared()<Vector2(b-end_cell).length_squared())
			for cell in candidates:
				player.route = nav.get_point_path(start_cell,cell)
				if not player.route.is_empty(): break
	if player.route.is_empty():
		pending = ""
		toast("That path is blocked. Try another way.")
	elif player.route.size() > 1 and player.position.distance_to(player.route[0]) < 16:
		player.route.remove_at(0)

func echo_visible(id: String) -> bool:
	if id not in ECHOES or id in progress.echoes: return false
	match ECHOES[id][1]:
		"lens": return lens_on
		"speaker": return speaker_on and progress.bridge
		"both": return lens_on and speaker_on
	return false

func _process(delta: float) -> void:
	time += delta
	if toast_time>0:
		toast_time -= delta
		toast_label.visible = toast_time>0
	if mode != "play": return
	if is_instance_valid(touch_knob): touch_knob.position = Vector2(48,48)+player.touch_axis*39
	if progress.drain(delta,lens_on,speaker_on):
		progress.battery = 45
		lens_on = false
		speaker_on = false
		song.stop()
		toast("Nia lends you fresh batteries. Your discoveries are safe.")
		load_room("courtyard",Vector2(500,590))
		save_game()
	if progress.battery > 25:
		low_power_warned = false
	elif not low_power_warned:
		low_power_warned = true
		toast("Battery low. Switch off tools you are not using.")
	nearest = ""
	var closest := 100.0
	for id in entities:
		var item = entities[id]
		if item.kind=="echo" and not echo_visible(id): item.node.visible = false; continue
		if id in ["postcard","photograph"] and id in progress.memories: item.node.visible = false; continue
		if id=="battery" and ((room=="courtyard" and not lens_on) or ("garden" if room=="courtyard" else room) in progress.batteries): item.node.visible = false; continue
		item.node.visible = true
		var distance: float = player.position.distance_to(item.point)
		if distance<closest:
			closest = distance
			nearest = id
	if not pending.is_empty() and entities.has(pending) and not entities[pending].node.visible:
		pending = ""
	if not pending.is_empty() and entities.has(pending) and player.position.distance_to(entities[pending].point)<88:
		nearest = pending
		pending = ""
		player.route.clear()
		interact()
	if room=="pond" and progress.pip_joined and not progress.bridge:
		var pip: Sprite2D = entities.pip.node
		var target := Vector2(442,516)
		pip.position = pip.position.move_toward(target,95*delta)
		entities.pip.point = pip.position
		if pip.position.distance_to(target)<3: pip_arriving = false
	if room=="pond" and progress.bridge:
		entities.pip.node.texture = cast_frame("pip",2 if not progress.delivered else 3)
	for id in ["nia","pip"]:
		if entities.has(id):
			var sprite: Sprite2D = entities[id].node
			sprite.rotation = 0.0 if reduced_motion else sin(time*2.1)*0.012
	update_hud()
	queue_redraw()

func _draw() -> void:
	if mode=="title": return
	var lamp_point := Vector2(810,405)
	if room=="courtyard" and progress.repaired:
		for i in range(5): draw_circle(lamp_point,35+i*13,Color(1,0.75,0.32,0.025))
	if room=="pond":
		if not progress.bridge and lens_on:
			for i in range(5): draw_circle(Vector2(546+i*48,435+sin(i)*12),14,Color(0.88,0.92,0.65,0.65))
		if progress.pip_joined:
			draw_circle(Vector2(442,522),23,Color(0.91,0.75,0.40,0.22))
	if room=="archive" and speaker_on:
		for i in range(5):
			var radius := fmod(time*45+i*40,180)
			draw_arc(Vector2(650,327),radius,0,TAU,48,Color(0.52,0.83,0.9,(1-radius/180)*0.22),2)
	for i in range(0 if reduced_motion else 20):
		var p := Vector2(100+fmod(i*113.0,1090),275+fmod(i*89.0,465))
		p += Vector2(sin(time*.6+i)*8,cos(time*.5+i)*6)
		draw_circle(p,1.2+sin(time+i)*0.5,Color(1,0.86,0.49,0.25+sin(time*1.2+i)*0.18))
	for id in ECHOES:
		if entities.has(id) and echo_visible(id):
			var center: Vector2 = entities[id].point - Vector2(0,30)
			var glow := Color("f7da8a") if ECHOES[id][1] == "lens" else Color("a7e6e0")
			draw_circle(center,19,Color(glow,0.14))
			draw_arc(center,14 if reduced_motion else 14+sin(time*3)*2,0,TAU,24,glow,2.0,true)
			draw_colored_polygon(PackedVector2Array([center+Vector2(0,-8),center+Vector2(6,0),center+Vector2(0,8),center+Vector2(-6,0)]),glow)
	if is_instance_valid(player) and not player.route.is_empty():
		var destination: Vector2 = player.route[-1]
		var marker := Color("fff0c6") if pending.is_empty() else Color("efba71")
		draw_arc(destination,12,0,TAU,28,Color(marker,0.84),2,true)
		draw_circle(destination,3,marker,true,-1,true)
		if not reduced_motion:
			for i in range(2,mini(player.route.size()-1,13),3):
				draw_circle(player.route[i],2.2,Color(marker,0.54),true,-1,true)
	if not nearest.is_empty() and entities.has(nearest):
		var point: Vector2 = entities[nearest].point
		draw_arc(point+Vector2(0,5),29,0,TAU,36,Color(0.98,0.86,0.56,0.7),2)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if mode=="play":
			match event.keycode:
				KEY_E: interact()
				KEY_H: show_device()
				KEY_L: toggle_lens()
				KEY_M: toggle_speaker()
				KEY_ESCAPE: show_pause()
		elif mode=="device" and event.keycode==KEY_H: resume()
		elif mode=="melody" and event.keycode in [KEY_1,KEY_2,KEY_3]: press_note(event.keycode-KEY_1)
		elif mode=="dialogue" and event.keycode in [KEY_ENTER,KEY_E,KEY_SPACE]: next_dialogue()
		elif mode=="title" and event.keycode==KEY_C: show_controls(true)
		elif event.keycode==KEY_ESCAPE:
			if mode in ["controls","cast"] and controls_home: show_title()
			elif mode=="controls": back_to_pause()
			elif mode=="cast": show_title()
			elif mode=="dialogue": next_dialogue()
			elif mode!="title": resume()
	if mode != "play": return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		click_world(event.position)
	if event is InputEventScreenTouch:
		if event.pressed and touch_index==-1 and event.position.distance_to(TOUCH_CENTER)<84:
			touch_index = event.index
			touch_origin = TOUCH_CENTER
			player.touch_axis = ((event.position-touch_origin)/52).limit_length()
		elif not event.pressed and event.index==touch_index:
			player.touch_axis = Vector2.ZERO
			touch_index = -1
		elif event.pressed: click_world(event.position)
	if event is InputEventScreenDrag and event.index==touch_index:
		player.touch_axis = ((event.position-touch_origin)/52).limit_length()

func click_world(point: Vector2) -> void:
	pending = ""
	var best := INF
	for id in entities:
		var item = entities[id]
		if not item.node.visible: continue
		var hit_center: Vector2 = item.point-Vector2(0,67 if item.kind=="npc" else 38)
		var hit := Rect2(item.point-Vector2(55,155),Vector2(110,175)).has_point(point) if item.kind=="npc" else point.distance_to(hit_center)<58
		var distance := point.distance_squared_to(hit_center)
		if hit and distance < best:
			best = distance
			pending = id
	if not pending.is_empty():
		if player.position.distance_to(entities[pending].point)<88:
			nearest = pending
			pending = ""
			player.route.clear()
			player.velocity = Vector2.ZERO
			interact()
			return
		point = entities[pending].point+Vector2(0,35)
	walk_to(point)

func update_hud() -> void:
	if not is_instance_valid(room_label): return
	room_label.text = ROOM_NAMES[room]
	battery_label.text = "%d%%" % ceili(progress.battery)
	battery_icon.queue_redraw()
	battery_label.add_theme_color_override("font_color",Color("ef9e7f") if progress.battery <= 25 else GOLD)
	tool_status.text = "Lens + speaker active" if lens_on and speaker_on else ("Lens active" if lens_on else ("Speaker active" if speaker_on else "Power steady"))
	objective.text = current_objective()
	prompt.visible = mode=="play" and not nearest.is_empty()
	if not nearest.is_empty() and entities.has(nearest): prompt.text = entities[nearest].title

func current_objective() -> String:
	if progress.finished: return "Explore the garden and find any echoes you missed."
	if not progress.repaired: return "Repair the lantern circuit." if room=="workshop" else "Find Nia beside the workshop door."
	if not progress.pip_joined: return "Find Pip beside the broken Moonpond crossing."
	if not progress.bridge: return "Use the lens. Let Pip hold the crossing plate."
	if "postcard" not in progress.memories: return "Explore the far shore for Pip’s postcard."
	if not progress.delivered: return "Return the postcard to Pip."
	if not progress.tuned: return "Listen to the archive’s forgotten melody."
	if "photograph" not in progress.memories: return "The workshop holds one more memory."
	return "Bring every memory to the archive’s save beacon."

func toast(value: String) -> void:
	toast_label.text = value
	toast_time = 5.5
	toast_label.visible = true

func transition(id: String,spawn: Vector2) -> void:
	lens_on = false
	speaker_on = false
	song.stop()
	load_room(id,spawn)
	save_game()
	toast(ROOM_NAMES[id]+". Explore the paths and listen to your friends.")

func interact() -> void:
	if mode != "play" or not entities.has(nearest): return
	var id := nearest
	if id in ECHOES:
		if echo_visible(id) and progress.record_echo(id):
			var echo: Array = ECHOES[id]
			play_chime()
			save_game()
			dialogue("milo",[echo[2],"Echo saved: "+echo[0]+". You can revisit it in your handheld."])
		return
	match id:
		"nia":
			if not progress.repaired:
				dialogue("nia",["Milo? You made it. The last time I saw you, you ran back to the car before Pip could give you his letter.","The garden keeps pieces of that summer. The lights went out, and now I can’t find them. Meet me in the workshop.","Match the copper switches to their sockets. Once they connect, I can fit a lens and speaker to your handheld."])
			else:
				dialogue("nia",["Your lens can reveal things the garden has forgotten. Try it near the lantern or behind the flowering tree.","I left a recording at the archive’s music pedestal. Your speaker can play it back. Watch the note lights if you can’t hear it.","Bring the memories to the save beacon. I will keep fresh batteries here if you need them."])
		"workshop": transition("workshop",Vector2(640,647))
		"courtyard": transition("courtyard",Vector2(480,535))
		"pond":
			if room=="courtyard" and not progress.repaired: toast("The crossing is dark. Nia can repair your handheld first.")
			else: transition("pond",Vector2(255,570))
		"archive":
			if progress.bridge: transition("archive",Vector2(275,640))
		"lamp":
			dialogue("milo",["The lamp’s glow reaches all the way to the workshop window. Someone wanted this path to feel like home."] if progress.repaired else ["The garden lamp is waiting for power. Nia’s workshop has the circuit that controls it."])
		"tree":
			if lens_on: toast("The lens reveals a pair of spare batteries behind the blossoms.")
			else: toast("Something glints between the roots. Try the handheld’s lens.")
		"circuit":
			if not progress.repaired: show_circuit()
			else: dialogue("nia",["That circuit is running beautifully. Take a moment to enjoy what you fixed."])
		"battery":
			if room=="courtyard" and not lens_on: return
			var battery_id: String = "garden" if room=="courtyard" else room
			if battery_id in progress.batteries: return
			progress.batteries.append(battery_id)
			progress.battery = minf(100,progress.battery+35)
			entities.battery.node.visible = false
			toast("Fresh batteries. Charge is now %d%%." % ceili(progress.battery))
			play_chime()
			save_game()
		"photograph":
			if progress.collect("photograph"):
				dialogue("milo",["There is a photograph beneath the dust: a younger Milo, Nia, and Pip beneath a sky full of falling stars.","I thought I had forgotten this place. Maybe I only needed someone to help me remember."])
				play_chime()
				save_game()
		"pip": talk_pip()
		"lever":
			if progress.bridge: toast("Pip has secured the crossing. It is safe to return whenever you like.")
			elif not lens_on: toast("The mechanism has a hidden connection. Switch on your lens to inspect it.")
			elif not progress.pip_joined: toast("The lever needs a friend on the pressure plate. Ask Pip for help.")
			elif pip_arriving: toast("Give Pip a moment to reach the plate.")
			else:
				progress.bridge = true
				var hero_position := player.position
				load_room("pond",hero_position)
				entities.pip.node.position = Vector2(442,516)
				entities.pip.point = Vector2(442,516)
				dialogue("pip",["You found the connection! Hold the lever while I keep this plate down.","There. The bridge is latched. My postcard blew across the pond; would you help me bring it home?"])
				play_chime()
				save_game()
		"postcard":
			if progress.bridge and progress.collect("postcard"):
				dialogue("milo",["Pip’s postcard shows a meteor shower above the garden. On the back, he wrote: ‘Same place, next summer?’", "Pip has been carrying an invitation all this time. I should bring it back to him."])
				play_chime()
				save_game()
		"melody":
			if not speaker_on: toast("The music pedestal is silent. Switch on the handheld’s speaker.")
			elif progress.tuned: dialogue("nia",["That crooked little melody was the first machine I ever made. You brought its voice back."])
			else: show_melody()
		"beacon":
			if progress.complete(): show_ending()
			else: toast("The beacon needs Pip’s returned postcard, the song, and Milo’s photograph.")

func talk_pip() -> void:
	if "postcard" in progress.memories and not progress.delivered:
		progress.delivered = true
		dialogue("pip",["My invitation! I was afraid the garden had swallowed it.","That summer was not special because of the stars. It was special because you both came.","Nia’s music is still waiting in the archive. I will meet you there when you are ready."])
		save_game()
	elif not progress.pip_joined:
		progress.pip_joined = true
		pip_arriving = true
		dialogue("pip",["I deliver letters. I do not usually deliver myself into a pond.","This bridge needs two of us. I will stand on the pressure plate; you look for the lever’s hidden connection with your lens."])
		save_game()
	else:
		dialogue("pip",["A good shortcut is better with company. Find my postcard on the far shore." if not progress.delivered else "We have the invitation. We have each other. Let us bring the garden’s song home too."])

func dialogue(person: String,lines: Array,done: Callable = Callable()) -> void:
	mode = "dialogue"
	dialogue_lines.assign(lines)
	dialogue_index = 0
	dialogue_done = done
	var root := panel(Rect2(112,485,1056,270),modal(),Color("f5e7cb"))
	panel(Rect2(0,0,222,270),root,Color("342e46"))
	image(portrait(person,3 if person in ["nia","pip"] and progress.delivered else 0),Rect2(14,-22,196,280),root)
	var nameplate := label({"milo":"Milo","nia":"Nia","pip":"Pip"}[person],Rect2(252,17,600,46),root,33,INK,true)
	nameplate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIArt.rule(root,Rect2(253,66,765,1),Color("bfa888"))
	dialogue_text = label(dialogue_lines[0],Rect2(252,77,764,111),root,28 if compact_ui else 25,INK)
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label("%d / %d" % [1,dialogue_lines.size()],Rect2(252,199,100,34),root,18,Color("625063")).name = "DialoguePage"
	var next := button("Continue",Rect2(788,187,230,58),root,next_dialogue)
	next.grab_focus.call_deferred()

func next_dialogue() -> void:
	dialogue_index += 1
	if dialogue_index<dialogue_lines.size():
		dialogue_text.text = dialogue_lines[dialogue_index]
		dialogue_text.get_parent().get_node("DialoguePage").text = "%d / %d" % [dialogue_index+1,dialogue_lines.size()]
	else:
		resume()
		if dialogue_done.is_valid(): dialogue_done.call()

func show_circuit() -> void:
	mode = "circuit"
	var root := panel(Rect2(240,150,800,500),modal())
	label("Nia’s workbench",Rect2(32,18,730,64),root,42,PAPER,true)
	label("Turn each copper dial until it points at its socket.",Rect2(32,87,736,46),root,23,MUTED)
	circuit_faces.clear()
	var first: Button
	for i in range(3):
		var index := i
		var target: int = [1,2,1][i]
		var cell := button("",Rect2(106+i*202,151,184,170),root,func(): rotate_circuit(index))
		if i == 0: first = cell
		cell.tooltip_text = "Turn dial %d" % (i+1)
		circuit_faces.append(UIArt.dial(cell,Vector2(92,62),func(): return progress.circuit[index],target,func(): return progress.circuit[index]==target))
		var socket := label(["Right socket","Lower socket","Right socket"][i],Rect2(12,113,160,34),cell,21,GOLD)
		socket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	circuit_status = label("0 of 3 dials aligned.",Rect2(32,333,730,43),root,21,MUTED)
	circuit_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button("Leave workbench",Rect2(240,408,320,62),root,resume)
	first.grab_focus.call_deferred()

func rotate_circuit(index: int) -> void:
	var solved: bool = progress.rotate(index)
	for face in circuit_faces: face.queue_redraw()
	if solved:
		progress.repaired = true
		progress.lens = true
		progress.speaker = true
		progress.battery = 100
		play_chime()
		save_game()
		dialogue("nia",["There it is. You fixed the circuit, Milo. The courtyard lamp has its light back.","I have fitted your handheld with a lantern lens and a speaker. Open it to see your tools and map.","Pip is waiting beside Moonpond. You can also find old echoes around the garden. Try the lens near the lantern, and listen for a recording by the pond."])
	else:
		var aligned := 0
		for i in range(3):
			if progress.circuit[i] == [1,2,1][i]: aligned += 1
		circuit_status.text = "%d of 3 dials aligned." % aligned

func show_melody() -> void:
	mode = "melody"
	progress.notes.clear()
	song.stop()
	var root := panel(Rect2(225,135,830,530),modal())
	label("The archive remembers a song.",Rect2(32,20,760,60),root,39,PAPER,true)
	label("Play the recording, then repeat the notes in order.\nWatch the lights or listen for each pitch.",Rect2(32,105,760,85),root,22,MUTED)
	note_buttons.clear()
	for i in range(3):
		var note := i
		var key := button(["Low","Middle","High"][i],Rect2(65+i*240,198,220,123),root,func(): press_note(note))
		key.add_theme_constant_override("outline_size",0)
		var pitch_height := 10.0+i*11.0
		UIArt.rule(key,Rect2(39,88-pitch_height,5,pitch_height),Color("eac783"))
		var shortcut := label(str(i+1),Rect2(182,84,28,28),key,17,MUTED)
		shortcut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note_buttons.append(key)
	note_status = label("The recording is ready.",Rect2(32,347,760,45),root,21,MUTED)
	var listen := button("Play recording",Rect2(65,426,330,48),root,preview_melody)
	listen.grab_focus.call_deferred()
	button("Step away",Rect2(433,426,330,48),root,resume)

func preview_melody() -> void:
	if previewing_melody: return
	previewing_melody = true
	progress.notes.clear()
	var recording_overlay := overlay
	for i in range(Progress.MELODY.size()):
		var note: int = Progress.MELODY[i]
		var key := note_buttons[note]
		key.modulate = Color("f8df94")
		key.text = "♪ "+["Low","Middle","High"][note]
		note_status.text = "Recording · %d of 3" % (i+1)
		play_note(note)
		await get_tree().create_timer(0.65).timeout
		if mode!="melody" or overlay!=recording_overlay: return
		key.modulate = Color.WHITE
		key.text = ["Low","Middle","High"][note]
	previewing_melody = false
	note_status.text = "Your turn. Repeat the three notes."

func play_note(note: int) -> void:
	if sound_enabled:
		chime.pitch_scale = [0.7,1.0,1.45][note]
		chime.play()

func press_note(note: int) -> void:
	if previewing_melody: return
	play_note(note)
	var result: int = progress.press_note(note)
	if result<0: note_status.text = "That note didn’t match. Play the recording or try again."
	elif result==0: note_status.text = "The melody is taking shape: %d / 3 notes" % progress.notes.size()
	else:
		progress.collect("song")
		save_game()
		dialogue("nia",["That is it. The first little tune I ever made. I thought its crooked middle note was a mistake.","Pip laughed every time it played. That was when I realized a machine could hold a memory.","The song is safe in your handheld now. Bring it, the postcard, and Milo’s photograph to the beacon."])

func toggle_lens() -> void:
	if not progress.lens: toast("Nia can install a lens after the workshop circuit is repaired."); return
	lens_on = not lens_on
	toast("The lens reveals forgotten connections and hidden batteries." if lens_on else "Lens off. You are saving power.")

func toggle_speaker() -> void:
	if not progress.speaker: toast("The handheld needs Nia’s speaker upgrade first."); return
	speaker_on = not speaker_on
	if speaker_on and sound_enabled: song.play()
	else: song.stop()
	toast("The speaker traces forgotten music. The archive is listening." if speaker_on else "Speaker off. You are saving power.")

func lcd_button(value: String,rect: Rect2,parent: Node,callback: Callable,active: bool = false) -> Button:
	var control := button(value,rect,parent,callback)
	control.alignment = HORIZONTAL_ALIGNMENT_LEFT
	control.add_theme_font_size_override("font_size",21)
	for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		control.add_theme_color_override(state,LCD_INK)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("e3ecc0") if active else Color("ccd7ae")
	plate.border_color = Color("63795b")
	plate.set_border_width_all(1)
	plate.set_corner_radius_all(6)
	plate.content_margin_left = 13
	control.add_theme_stylebox_override("normal",plate)
	var hover := plate.duplicate()
	hover.bg_color = Color("e8efcb")
	control.add_theme_stylebox_override("hover",hover)
	control.add_theme_stylebox_override("pressed",hover)
	var focus := plate.duplicate()
	focus.draw_center = false
	focus.set_border_width_all(3)
	focus.border_color = LCD_INK
	control.add_theme_stylebox_override("focus",focus)
	return control

func tool_row(name_text: String, status: String, rect: Rect2, parent: Node, action: Callable, active: bool = false) -> Button:
	var row := lcd_button("",rect,parent,action,active)
	UIArt.tool_icon(row,Vector2(22,24),name_text,LCD_INK)
	label(name_text,Rect2(43,0,185,rect.size.y),row,21,LCD_INK).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var state := label(status,Rect2(225,0,149,rect.size.y),row,18,LCD_INK)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.tooltip_text = name_text + (" — "+status if not status.is_empty() else "")
	return row

func map_landmark(parent: Control, id: String, title: String, at: Vector2) -> void:
	var plaque := panel(Rect2(at,Vector2(185,36)),parent,Color("f3e5c4"))
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := label(title,Rect2(4,0,177,36),plaque,20,Color("433b37"),true)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if id not in room_visited:
		plaque.modulate.a = 0.84

func show_garden_map() -> void:
	var root := panel(Rect2(70,46,1140,708),modal(),Color("282637"))
	label("Lantern Garden",Rect2(50,21,680,63),root,46,PAPER,true)
	label("A field guide to the garden paths",Rect2(52,84,670,28),root,20,GOLD)
	var location := label(ROOM_NAMES[room],Rect2(700,44,390,43),root,26,PAPER,true)
	location.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var chart := image(load("res://assets/garden-map.svg"),Rect2(50,130,1040,470),root)
	map_landmark(chart,"courtyard","Lantern Garden",Vector2(73,355))
	map_landmark(chart,"workshop","Nia’s Workshop",Vector2(257,171))
	map_landmark(chart,"pond","Moonpond",Vector2(507,347))
	map_landmark(chart,"archive","Old Archive",Vector2(768,211))
	if progress.bridge:
		var bridge := Control.new()
		bridge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bridge.draw.connect(func():
			bridge.draw_line(Vector2(521,274),Vector2(743,274),Color("725745"),15,true)
			bridge.draw_line(Vector2(521,274),Vector2(743,274),Color("b98e64"),10,true)
			for x in range(530,744,13):
				bridge.draw_line(Vector2(x,269),Vector2(x,279),Color("82614c"),1,true)
		)
		chart.add_child(bridge)
	var crossing := panel(Rect2(533,211,198,39),chart,Color("f3e5c4"))
	var crossing_text := label("Crossing open" if progress.bridge else "Crossing closed",Rect2(4,0,190,39),crossing,19,Color("433b37"))
	crossing_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crossing_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var pin_positions := {"courtyard":Vector2(193,320),"workshop":Vector2(418,153),"pond":Vector2(536,310),"archive":Vector2(926,192)}
	UIArt.map_pin(chart,pin_positions[room])
	UIArt.map_pin(root,Vector2(65,666),0.7)
	var legend := label("You are here",Rect2(88,632,250,42),root,20,PAPER)
	legend.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var back := button("Back to handheld",Rect2(767,620,323,62),root,func(): show_device(),true)
	back.grab_focus.call_deferred()

func show_device(page: String = "tools") -> void:
	if mode not in ["play","device"]: return
	mode = "device"
	if page == "map":
		show_garden_map()
		return
	var root := modal()
	var device_root := Control.new()
	root.add_child(device_root)
	if compact_ui:
		device_root.scale = Vector2.ONE*1.9
		device_root.position = Vector2(-572,-328)
	image(load("res://assets/device.png"),Rect2(90,45,1100,700),device_root)
	var lcd := panel(Rect2(423,248,430,270),device_root,LCD_PAPER)
	var screen_name: String = {"tools":"Field kit","map":"Garden map","memories":"Memories","echoes":"Echo journal"}.get(page,"Echo journal")
	label(screen_name,Rect2(18,7,280,42),lcd,29,LCD_INK,true)
	UIArt.battery(lcd,Vector2(314,20),func(): return progress.battery,LCD_INK,Color("587344"))
	var meter := label("%d%%" % ceili(progress.battery),Rect2(350,13,58,31),lcd,21,LCD_INK)
	meter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIArt.rule(lcd,Rect2(18,57,390,2),Color("839571"))
	if page=="tools":
		var map_button := tool_row("Garden map","Open",Rect2(18,74,390,49),lcd,func(): show_device("map"))
		map_button.grab_focus.call_deferred()
		tool_row("Lens",("On" if lens_on else "Off") if progress.lens else "Needs repair",Rect2(18,134,390,49),lcd,func(): toggle_lens(); show_device(),lens_on)
		tool_row("Speaker",("On" if speaker_on else "Off") if progress.speaker else "Needs repair",Rect2(18,194,390,49),lcd,func(): toggle_speaker(); show_device(),speaker_on)

	elif page=="echoes":
		for i in range(3):
			var id: String = Progress.ECHO_IDS[i]
			var found: bool = id in progress.echoes
			if found:
				lcd_button(ECHOES[id][0],Rect2(18,75+i*59,390,47),lcd,func(): show_device(id),true)
			else:
				label(["Look near the garden lantern","Listen beside Moonpond","Use both tools in the archive"][i],Rect2(22,75+i*59,386,47),lcd,20,LCD_INK)
	elif page in progress.echoes:
		var echo_text := label(ECHOES[page][2],Rect2(18,70,389,125),lcd,21,LCD_INK)
		echo_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lcd_button("Back to echoes",Rect2(18,209,390,44),lcd,func(): show_device("echoes"))
	elif page=="memories":
		for i in range(3):
			var id: String = ["postcard","song","photograph"][i]
			label(("✓ " if id in progress.memories else "○ ")+["Pip’s invitation","Nia’s first melody","Milo’s photograph"][i],Rect2(18,72+i*43,390,41),lcd,21,LCD_INK)
		lcd_button("Back to tools",Rect2(18,209,390,44),lcd,func(): show_device())
	button("Echoes %d/3" % progress.echoes.size(),Rect2(866,690,215,88) if compact_ui else Rect2(866,680,215,49),root,func(): show_device("echoes"))
	var memories_button := button("Memories",Rect2(199,690,225,88) if compact_ui else Rect2(199,680,225,49),root,func(): show_device("memories"))
	var close_button := button("Put away",Rect2(448,690,394,88) if compact_ui else Rect2(448,680,394,49),root,resume,true)
	if compact_ui:
		memories_button.add_theme_font_size_override("font_size",28)
		close_button.add_theme_font_size_override("font_size",28)

func show_ending() -> void:
	progress.finished = true
	mode = "ending"
	lens_on = false
	speaker_on = false
	song.stop()
	var root := panel(Rect2(180,110,920,580),modal())
	var ending_title := label("Some things are worth saving",Rect2(38,25,846,70),root,46,PAPER,true)
	ending_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIArt.rule(root,Rect2(92,317,736,1),Color("a38a76"))
	for i in range(3): image(portrait(["milo","pip","nia"][i],3),Rect2(92+i*260,103,220,210),root)
	var text := label("The beacon clicks. Pip slips the invitation into Milo’s pocket, and Nia leaves the lantern on.\n\nOutside the car window, the first stars appear. Milo turns over the postcard and writes, “I’ll be there.”",Rect2(58,328,804,133),root,23)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label("Garden restored   •   %d of 3 echoes found" % progress.echoes.size(),Rect2(38,461,842,27),root,17,GOLD)
	button("Explore the garden again",Rect2(38,496,530,49),root,resume,true)
	button("Home",Rect2(592,496,290,49),root,show_title)
	play_chime()
	save_game()

func play_chime() -> void:
	if sound_enabled: chime.pitch_scale = 1; chime.play()

func read_save() -> Dictionary:
	var file := FileAccess.open(SAVE,FileAccess.READ)
	if file == null: return {}
	var data = JSON.parse_string(file.get_as_text())
	if data is Dictionary and data.get("progress") is Dictionary: return data
	return {}

func save_game() -> void:
	if test_mode or capture_mode: return
	var file := FileAccess.open(SAVE_PENDING,FileAccess.WRITE)
	if file == null: return
	file.store_string(JSON.stringify({"progress":progress.serialize(),"room":room,"position":[player.position.x,player.position.y],"visited":room_visited}))
	file.flush()
	var result := file.get_error()
	file.close()
	if result == OK:
		DirAccess.rename_absolute(SAVE_PENDING,SAVE)

func save_settings() -> void:
	if test_mode or capture_mode: return
	var settings := ConfigFile.new()
	settings.set_value("audio","enabled",sound_enabled)
	settings.set_value("audio","volume",volume)
	settings.set_value("game","gentle",progress.gentle)
	settings.set_value("game","reduced_motion",reduced_motion)
	settings.save("user://settings-2d.cfg")

func load_settings() -> void:
	if test_mode or capture_mode: return
	var settings := ConfigFile.new()
	if settings.load("user://settings-2d.cfg")!=OK:
		AudioServer.set_bus_volume_db(0,linear_to_db(volume))
		return
	sound_enabled = bool(settings.get_value("audio","enabled",true))
	volume = clampf(float(settings.get_value("audio","volume",0.7)),0,1)
	progress.gentle = bool(settings.get_value("game","gentle",false))
	reduced_motion = bool(settings.get_value("game","reduced_motion",false))
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.001,volume)))
