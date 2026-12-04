class_name GameOverScreen
extends Screen
## Loss state: the handheld's battery ran flat and the garden went dark.
## "Try again" returns to the moment Milo last entered a room, with a fresh charge;
## "Restart level" starts the level over.


func build() -> void:
	shade(0.88)
	var root := UI.panel(Rect2(250, 150, 780, 500), self)
	root.add_theme_stylebox_override("panel", Hud.glass(26, Color("ef7f63", 0.8), Color(0.06, 0.05, 0.12, 0.96)))
	var heading := UI.label("The lantern went out", Rect2(30, 32, 720, 70), root, "TitleLabel", 48)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lamp := Control.new()
	lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(lamp, Rect2(340, 104, 100, 76), root)
	lamp.draw.connect(func():
		# An unlit lantern and ten empty gauge cells.
		var ink := Color("ef7f63")
		var c := Vector2(50, 30)
		lamp.draw_rect(Rect2(c + Vector2(-14, -18), Vector2(28, 36)), ink, false, 2.5)
		lamp.draw_line(c + Vector2(-8, -24), c + Vector2(8, -24), ink, 2.5)
		lamp.draw_arc(c + Vector2(0, -24), 6, PI, TAU, 10, ink, 2.0)
		lamp.draw_line(c + Vector2(-3, 6), c + Vector2(3, 0), Color(ink, 0.6), 2.0)
		for i in 10:
			lamp.draw_rect(Rect2(2 + i * 9.8, 64, 8, 10), Color(1, 1, 1, 0.1)))
	var body := UI.wrapped("The handheld ran out of power and the garden slipped into the dark.\nDarkness, wisps, tools and the pond all drain the light. Rest in lamplight, jump the wisps, and grab spare batteries.", Rect2(50, 184, 680, 150), root, "BodyLabel", 20)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var counts: Array[int] = game.hud.level_stars()
	var found := "Level %d   •   Stars this level: %d of %d   •   Time %s" % [game.progress.level + 1, counts[0], counts[1], Levels.format_time(game.level_time)]
	UI.label(found, Rect2(30, 340, 720, 32), root, "MutedLabel", 19).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var retry := UI.button("Try again", Rect2(40, 396, 300, 62), root, func(): game.retry_from_checkpoint(), "AccentButton")
	retry.tooltip_text = "Back to when you last entered this room, with a fresh charge"
	UI.button("Restart level", Rect2(352, 396, 220, 62), root, func(): game.restart_level())
	UI.button("Levels", Rect2(584, 396, 156, 62), root, func(): game.show_levels())
	Juice.pop_in(root)
	focus_later(retry)


func on_back() -> void:
	game.retry_from_checkpoint()
