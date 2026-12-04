class_name TitleScreen
extends Screen
## Home screen: continue, choose a level, new game, settings, cast.

var confirm: Control


func build() -> void:
	var cover := UI.image(load("res://assets/cover.png"), Rect2(0, 0, 1280, 800), self)
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if not game.reduced_motion:
		cover.pivot_offset = Vector2(900, 400)
		var drift := cover.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		drift.tween_property(cover, "scale", Vector2.ONE * 1.06, 14.0)
		drift.tween_property(cover, "scale", Vector2.ONE, 14.0)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([Color("081522"), Color("081522cc"), Color("08152213")])
	var scrim := GradientTexture2D.new()
	scrim.gradient = gradient
	scrim.width = 1280
	scrim.height = 8
	UI.image(scrim, Rect2(0, 0, 1280, 800), self).stretch_mode = TextureRect.STRETCH_SCALE
	var motes := Fireflies.new()
	motes.enabled = not game.reduced_motion
	UI.place(motes, Rect2(0, 0, 1280, 800), self)
	var title := UI.label("Pocketlight", Rect2(72, 143, 720, 137), self, "DisplayLabel")
	var subtitle := UI.label("The Lantern Garden", Rect2(79, 271, 610, 59), self, "SubtitleLabel")
	var tagline := UI.label("Some memories need a little light", Rect2(81, 367, 630, 54), self, "TaglineLabel")
	var has_save: bool = game.has_progress()
	var start := UI.button("Continue" if has_save else "Play", Rect2(80, 465, 412, 68), self, func(): game.start(has_save), "AccentButton")
	start.add_theme_font_override("font", get_theme_font("font", "TitleLabel"))
	start.add_theme_font_size_override("font_size", 28)
	if has_save:
		start.tooltip_text = _continue_hint()
	UI.button("Choose level", Rect2(80, 549, 200, 56), self, func(): game.show_levels())
	if has_save:
		UI.button("New game", Rect2(292, 549, 200, 56), self, _ask_new_game)
	else:
		UI.button("Meet the cast", Rect2(292, 549, 200, 56), self, func(): game.show_cast())
	UI.button("Settings", Rect2(80, 615, 200, 56), self, func(): game.show_controls(true))
	if has_save:
		UI.button("Meet the cast", Rect2(292, 615, 200, 56), self, func(): game.show_cast())
	var done: int = game.campaign.completed.size()
	UI.label("%d of %d levels complete" % [done, Levels.count()] if has_save else "%d short levels" % Levels.count(), Rect2(80, 690, 412, 30), self, "MutedLabel", 17)
	UI.label("v1.0  ·  Made with Godot", Rect2(80, 750, 400, 26), self, "MutedLabel", 14)
	focus_later(start)
	var delay := 0.0
	for node in [title, subtitle, tagline]:
		Juice.pop_in(node, delay)
		delay += 0.12


func _continue_hint() -> String:
	var data: Dictionary = game.read_save()
	var index: int = int(data.get("progress", {}).get("level", game.campaign.next_unfinished())) if not data.is_empty() else game.campaign.next_unfinished()
	return "Level %d: %s" % [index + 1, Levels.info(index).name]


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
	UI.wrapped("Unlocked levels, stars and best times will be reset.", Rect2(32, 84, 456, 60), box, "BodyLabel", 20)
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


## Drifting lantern motes over the cover art.
class Fireflies extends Control:
	var enabled := true
	var t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if enabled:
			t += delta
			queue_redraw()

	func _draw() -> void:
		if not enabled:
			return
		for i in 28:
			var base := Vector2(fmod(i * 197.0, 1280.0), fmod(i * 131.0 + 90.0, 800.0))
			var p := base + Vector2(sin(t * 0.4 + i) * 22.0, fmod(-t * (8.0 + i % 5 * 3.0), 800.0))
			p.y = fposmod(p.y, 800.0)
			var glow := 0.35 + sin(t * 1.7 + i * 1.3) * 0.3
			draw_circle(p, 5.0, Color(1, 0.8, 0.45, glow * 0.15))
			draw_circle(p, 1.6, Color(1, 0.9, 0.6, glow))
