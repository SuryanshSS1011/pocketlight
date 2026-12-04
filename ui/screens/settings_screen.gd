class_name SettingsScreen
extends Screen
## Controls reference plus audio, accessibility and display options.

var from_home := false


func build() -> void:
	shade(0.8 if from_home else 0.66)
	var root := UI.panel(Rect2(190, 28, 900, 744), self)
	UI.label("Settings", Rect2(32, 18, 600, 60), root, "TitleLabel")
	UI.label("Controls", Rect2(32, 88, 400, 30), root, "GoldLabel")
	var bindings := [
		["Move", "WASD, arrows, left stick, or click"], ["Handheld", "H  ·  Y"],
		["Run", "Hold Shift  ·  RB"], ["Lens", "L  ·  X"],
		["Interact", "E  ·  A  ·  click"], ["Speaker", "M  ·  LB"],
		["Touch", "Drag the pad, or tap"], ["Pause", "Esc  ·  Start"],
	]
	for i in bindings.size():
		var at := Vector2(32 + (i % 2) * 470, 122 + (i / 2) * 37)
		UI.label(bindings[i][0], Rect2(at, Vector2(110, 32)), root, "MutedLabel", 19)
		UI.label(bindings[i][1], Rect2(at + Vector2(112, 0), Vector2(350, 32)), root, "BodyLabel", 20)
	UI.label("Sound", Rect2(32, 284, 400, 30), root, "GoldLabel")
	var first := _toggle(root, Rect2(32, 318, 260, 48), "Sound", func(): return game.sound_enabled, func(v):
		game.sound_enabled = v
		if not v:
			game.song_player.stop()
			Music.stop(0.3)
		elif not from_home:
			game.play_music())
	var y := 380
	for bus in [["Master", "Overall"], ["Music", "Music"], ["SFX", "Effects"], ["UI", "Interface"]]:
		_slider(root, y, bus[0], bus[1])
		y += 44
	UI.label("Comfort and display", Rect2(32, 562, 400, 30), root, "GoldLabel")
	_toggle(root, Rect2(32, 596, 260, 48), "Gentle battery", func(): return game.progress.gentle, func(v): game.progress.gentle = v)
	_toggle(root, Rect2(306, 596, 260, 48), "Reduced motion", func(): return game.reduced_motion, func(v): game.reduced_motion = v)
	if not OS.has_feature("mobile"):
		_toggle(root, Rect2(580, 596, 288, 48), "Fullscreen", func(): return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, func(v):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v else DisplayServer.WINDOW_MODE_WINDOWED))
	UI.button("Done", Rect2(580, 668, 288, 52), root, on_back, "AccentButton")
	Juice.pop_in(root)
	focus_later(first)


func _toggle(parent: Control, rect: Rect2, text: String, getter: Callable, setter: Callable) -> Button:
	var b := UI.button("", rect, parent, func(): pass)
	var update := func(): b.text = "%s: %s" % [text, "On" if getter.call() else "Off"]
	update.call()
	b.pressed.connect(func():
		setter.call(not getter.call())
		game.save_settings()
		update.call())
	return b


func _slider(parent: Control, y: int, bus: String, text: String) -> void:
	UI.label(text, Rect2(32, y, 200, 34), parent, "BodyLabel", 19)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 1
	slider.step = 0.05
	slider.value = game.volumes[bus]
	slider.focus_mode = Control.FOCUS_ALL
	UI.place(slider, Rect2(232, y + 4, 520, 30), parent)
	var readout := UI.label("%d%%" % roundi(slider.value * 100), Rect2(770, y, 98, 34), parent, "MutedLabel", 18)
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(func(v: float):
		game.volumes[bus] = v
		readout.text = "%d%%" % roundi(v * 100)
		game.apply_audio())
	slider.drag_ended.connect(func(_changed): game.save_settings(); Sfx.ui(&"confirm"))


func on_back() -> void:
	game.save_settings()
	if from_home:
		game.show_title()
	else:
		game.resume()
		game.show_pause()
