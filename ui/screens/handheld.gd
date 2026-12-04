class_name Handheld
extends Screen
## Milo's handheld: tools, echo journal, memories and the garden map.

const LCD_PAPER := Color("bfcba0")
var page := "tools"


func build() -> void:
	shade()
	if page == "map":
		_map()
		return
	var device := Control.new()
	add_child(device)
	if UI.compact:
		device.scale = Vector2.ONE * 1.9
		device.position = Vector2(-572, -328)
	UI.image(load("res://assets/device.png"), Rect2(90, 45, 1100, 700), device)
	var lcd := UI.panel(Rect2(423, 248, 430, 270), device, "LcdPanel")
	var progress = game.progress
	var titles := {"tools": "Field kit", "memories": "Memories", "echoes": "Echo journal"}
	UI.label(titles.get(page, "Echo journal"), Rect2(18, 7, 280, 42), lcd, "LcdHeadingLabel")
	UIArt.battery(lcd, Vector2(314, 20), func(): return progress.battery, UI.LCD_INK, Color("587344"))
	UI.label("%d%%" % ceili(progress.battery), Rect2(350, 13, 58, 31), lcd, "LcdLabel").horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UI.rule(Rect2(18, 57, 390, 2), lcd, Color("839571"))
	var first: Control
	match page:
		"tools":
			first = _tool_row(lcd, 74, "Garden map", "Open", func(): _go("map"))
			_tool_row(lcd, 134, "Lens", ("On" if game.lens_on else "Off") if progress.lens else "Needs repair", func(): game.toggle_lens(); _go("tools"), game.lens_on)
			_tool_row(lcd, 194, "Speaker", ("On" if game.speaker_on else "Off") if progress.speaker else "Needs repair", func(): game.toggle_speaker(); _go("tools"), game.speaker_on)
		"echoes":
			var hints := ["Look near the garden lantern", "Listen beside Moonpond", "Use both tools in the archive"]
			for i in 3:
				var id: String = ["garden_echo", "pond_echo", "archive_echo"][i]
				if id in progress.echoes:
					var b := _lcd_button(lcd, Rect2(18, 75 + i * 59, 390, 47), game.ECHOES[id][0], func(): _go(id), true)
					if first == null:
						first = b
				else:
					UI.label(hints[i], Rect2(22, 75 + i * 59, 386, 47), lcd, "LcdLabel", 20).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		"memories":
			var names := ["Pip’s invitation", "Nia’s first melody", "Milo’s photograph"]
			for i in 3:
				var id: String = ["postcard", "song", "photograph"][i]
				UI.label(("✓ " if id in progress.memories else "○ ") + names[i], Rect2(18, 66 + i * 35, 390, 34), lcd, "LcdLabel")
			var counts: Array[int] = game.hud.level_stars()
			UI.label("★ Stars this level  %d / %d" % [counts[0], counts[1]], Rect2(18, 170, 390, 34), lcd, "LcdLabel")
			first = _lcd_button(lcd, Rect2(18, 209, 390, 44), "Back to tools", func(): _go("tools"))
		_:
			if page in progress.echoes:
				UI.wrapped(game.ECHOES[page][2], Rect2(18, 70, 389, 125), lcd, "LcdLabel")
				first = _lcd_button(lcd, Rect2(18, 209, 390, 44), "Back to echoes", func(): _go("echoes"))
	var tall := UI.compact
	UI.button("Echoes %d/3" % progress.echoes.size(), Rect2(866, 690, 215, 88) if tall else Rect2(866, 680, 215, 52), self, func(): _go("echoes"))
	UI.button("Memories", Rect2(199, 690, 225, 88) if tall else Rect2(199, 680, 225, 52), self, func(): _go("memories"))
	var close := UI.button("Put away", Rect2(448, 690, 394, 88) if tall else Rect2(448, 680, 394, 52), self, func(): game.resume(), "AccentButton")
	focus_later(first if first else close)
	if page == "tools":
		Juice.pop_in(device)


func _go(next: String) -> void:
	game.show_device(next)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"handheld") and not event.is_echo():
		get_viewport().set_input_as_handled()
		game.resume()
		return
	super(event)


func on_back() -> void:
	if page == "tools":
		game.resume()
	elif page in ["garden_echo", "pond_echo", "archive_echo"]:
		_go("echoes")
	else:
		_go("tools")


func _lcd_button(parent: Control, rect: Rect2, text: String, callback: Callable, active := false) -> Button:
	var b := UI.button(text, rect, parent, callback, "LcdButton")
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if active:
		b.add_theme_stylebox_override("normal", b.get_theme_stylebox("pressed"))
	return b


func _tool_row(parent: Control, y: int, title: String, state: String, callback: Callable, active := false) -> Button:
	var row := _lcd_button(parent, Rect2(18, y, 390, 49), "", callback, active)
	UIArt.tool_icon(row, Vector2(22, 24), title, UI.LCD_INK)
	UI.label(title, Rect2(43, 0, 185, 49), row, "LcdLabel").vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var status := UI.label(state, Rect2(225, 0, 149, 49), row, "LcdLabel", 18)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.tooltip_text = title + (" — " + state if not state.is_empty() else "")
	return row


func _map() -> void:
	var root := UI.panel(Rect2(70, 46, 1140, 708), self, "MapPanel")
	UI.label("Garden map", Rect2(50, 21, 680, 63), root, "InkHeadingLabel", 46)
	var info := Levels.info(game.progress.level)
	var guide := UI.label("Level %d · %s  —  lit plaques are this level’s rooms" % [game.progress.level + 1, info.name], Rect2(52, 84, 670, 28), root, "InkLabel", 20)
	guide.modulate.a = 0.7
	var location := UI.label(game.ROOM_NAMES[String(game.room_id)], Rect2(700, 44, 390, 43), root, "InkHeadingLabel", 26)
	location.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var chart := UI.image(load("res://assets/garden-map.svg"), Rect2(50, 130, 1040, 470), root)
	for spot in [["courtyard", "Lantern Garden", Vector2(73, 355)], ["workshop", "Nia’s Workshop", Vector2(257, 171)], ["pond", "Moonpond", Vector2(507, 347)], ["archive", "Old Archive", Vector2(768, 211)]]:
		var plaque := UI.panel(Rect2(spot[2], Vector2(185, 36)), chart, "PlaquePanel")
		plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var in_level: bool = spot[0] in info.rooms
		var room_level := Levels.index_of_room(spot[0])
		var name_label := UI.label(spot[1] if in_level or game.campaign.is_unlocked(room_level) else "Level %d" % (room_level + 1), Rect2(4, 0, 177, 36), plaque, "PlaqueLabel")
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if not in_level:
			plaque.modulate.a = 0.45
		else:
			var found := UI.label(_room_finds(spot[0]), Rect2(spot[2] + Vector2(0, 38), Vector2(185, 26)), chart, "InkLabel", 16)
			found.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if game.progress.bridge:
		var bridge := Control.new()
		bridge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bridge.draw.connect(func():
			bridge.draw_line(Vector2(521, 274), Vector2(743, 274), Color("725745"), 15, true)
			bridge.draw_line(Vector2(521, 274), Vector2(743, 274), Color("b98e64"), 10, true)
			for x in range(530, 744, 13):
				bridge.draw_line(Vector2(x, 269), Vector2(x, 279), Color("82614c"), 1, true))
		chart.add_child(bridge)
	var crossing := UI.panel(Rect2(533, 211, 198, 39), chart, "PlaquePanel")
	var crossing_text := UI.label("Crossing open" if game.progress.bridge else "Crossing closed", Rect2(4, 0, 190, 39), crossing, "PlaqueLabel", 19)
	crossing_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crossing_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var pins := {"courtyard": Vector2(193, 320), "workshop": Vector2(418, 153), "pond": Vector2(536, 310), "archive": Vector2(926, 192)}
	UIArt.map_pin(chart, pins[String(game.room_id)])
	UIArt.map_pin(root, Vector2(65, 666), 0.7)
	UI.label("You are here", Rect2(88, 632, 250, 42), root, "InkLabel", 20).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var counts: Array[int] = game.hud.level_stars()
	var tally := UI.label("★ %d / %d stars this level    ◉ %d / 3 echoes" % [counts[0], counts[1], game.progress.echoes.size()], Rect2(330, 632, 420, 42), root, "InkLabel", 20)
	tally.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var back := UI.button("Back to handheld", Rect2(767, 620, 323, 62), root, func(): _go("tools"), "AccentButton")
	Juice.pop_in(root)
	focus_later(back)


## "★ 1/3  ◉ 1/1" for one room: Lantern Stars (and the room's echo, if it has one) found there.
func _room_finds(room: String) -> String:
	var prefix := room + "_"
	var total := 0
	var found := 0
	for id in game.progress.STAR_IDS:
		if id.begins_with(prefix):
			total += 1
			if id in game.progress.stars:
				found += 1
	var text := "★ %d/%d" % [found, total]
	var echo: String = {"courtyard": "garden_echo", "pond": "pond_echo", "archive": "archive_echo"}.get(room, "")
	if not echo.is_empty():
		text += "   ◉ %d/1" % (1 if echo in game.progress.echoes else 0)
	return text
