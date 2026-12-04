class_name TitleScreen
extends Screen
## Home screen: continue, new game, settings, cast.

var confirm: Control


func build() -> void:
	var cover := UI.image(load("res://assets/cover.png"), Rect2(0, 0, 1280, 800), self)
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([Color("081522"), Color("081522cc"), Color("08152213")])
	var scrim := GradientTexture2D.new()
	scrim.gradient = gradient
	scrim.width = 1280
	scrim.height = 8
	UI.image(scrim, Rect2(0, 0, 1280, 800), self).stretch_mode = TextureRect.STRETCH_SCALE
	var title := UI.label("Pocketlight", Rect2(72, 143, 720, 137), self, "DisplayLabel")
	var subtitle := UI.label("The Lantern Garden", Rect2(79, 271, 610, 59), self, "SubtitleLabel")
	var tagline := UI.label("Some memories need a little light", Rect2(81, 367, 630, 54), self, "TaglineLabel")
	var has_save: bool = game.has_save()
	var start := UI.button("Continue" if has_save else "Play", Rect2(80, 465, 412, 68), self, func(): game.start(has_save), "AccentButton")
	start.add_theme_font_override("font", get_theme_font("font", "TitleLabel"))
	start.add_theme_font_size_override("font_size", 28)
	var row_y := 549
	if has_save:
		UI.button("New game", Rect2(80, 549, 412, 52), self, _ask_new_game)
		row_y = 615
	UI.button("Settings", Rect2(80, row_y, 200, 56), self, func(): game.show_controls(true))
	UI.button("Meet the cast", Rect2(292, row_y, 200, 56), self, func(): game.show_cast())
	UI.label("v1.0  ·  Made with Godot", Rect2(80, 750, 400, 26), self, "MutedLabel", 14)
	focus_later(start)
	var delay := 0.0
	for node in [title, subtitle, tagline]:
		Juice.pop_in(node, delay)
		delay += 0.12


func _ask_new_game() -> void:
	confirm = Control.new()
	confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(confirm)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.06, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirm.add_child(dim)
	var box := UI.panel(Rect2(380, 260, 520, 260), confirm)
	UI.label("Start a new game?", Rect2(32, 22, 456, 54), box, "TitleLabel", 34)
	UI.wrapped("Your current save, memories and echoes will be replaced.", Rect2(32, 84, 456, 60), box, "BodyLabel", 20)
	var keep := UI.button("Keep my save", Rect2(32, 172, 220, 56), box, _close_confirm, "AccentButton")
	UI.button("Start over", Rect2(268, 172, 220, 56), box, func(): game.new_game())
	Juice.pop_in(box)
	focus_later(keep)


func _close_confirm() -> void:
	if is_instance_valid(confirm):
		confirm.queue_free()
	confirm = null
	build_focus()


func build_focus() -> void:
	for child in get_children():
		if child is Button:
			focus_later(child)
			return


func on_back() -> void:
	if is_instance_valid(confirm):
		_close_confirm()
