class_name LevelCompleteScreen
extends Screen
## The win card at the end of a level: stars caught, time, what unlocked, and where next.


func build() -> void:
	shade(0.78)
	var index: int = game.progress.level
	var info := Levels.info(index)
	var root := UI.panel(Rect2(290, 110, 700, 580), self)
	root.add_theme_stylebox_override("panel", Hud.glass(26, Color(UI.GOLD, 0.9), Color(0.07, 0.06, 0.16, 0.95)))
	var kicker := UI.label("Level %d complete" % (index + 1), Rect2(30, 28, 640, 34), root, "GoldLabel", 24)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title := UI.label(String(info.name), Rect2(30, 62, 640, 70), root, "TitleLabel", 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ids: Array = info.stars
	var found := 0
	for id in ids:
		if id in game.progress.stars:
			found += 1
	var row := Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(row, Rect2(0, 150, 700, 90), root)
	var total := ids.size()
	row.draw.connect(func():
		var spacing := 90.0
		var start := 350.0 - (total - 1) * spacing / 2.0
		for s in total:
			var c := Vector2(start + s * spacing, 45)
			if s < found:
				row.draw_circle(c, 40, Color(UI.GOLD, 0.12))
			Hud._draw_star(row, c, 32, UI.GOLD if s < found else Color(UI.MUTED, 0.45), s < found))
	if not game.reduced_motion:
		row.pivot_offset = Vector2(350, 45)
		Juice.pop_in(row, 0.25)
	var summary := "%d of %d lantern stars   ·   Time %s" % [found, total, Levels.format_time(game.level_time)]
	UI.label(summary, Rect2(30, 252, 640, 32), root, "BodyLabel", 21).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var best: float = game.campaign.best_time.get(info.id, game.level_time)
	var extra := "Best time %s" % Levels.format_time(best)
	if found < total:
		extra += "   ·   Missed stars hide under the lens, behind a jump, or up high."
	UI.wrapped(extra, Rect2(50, 290, 600, 56), root, "MutedLabel", 17).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var has_next := index + 1 < Levels.count()
	if has_next:
		var unlocked := UI.label("Up next · Level %d: %s" % [index + 2, Levels.info(index + 1).name], Rect2(30, 360, 640, 34), root, "GoldLabel", 21)
		unlocked.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var first: Button
	if has_next:
		first = UI.button("Next level", Rect2(60, 420, 580, 62), root, func(): game.start_level(index + 1), "AccentButton")
	UI.button("Replay", Rect2(60, 496, 280, 56), root, func(): game.start_level(index))
	var levels := UI.button("All levels", Rect2(360, 496, 280, 56), root, func(): game.show_levels())
	Juice.pop_in(root)
	focus_later(first if first else levels)


func on_back() -> void:
	game.show_levels()
