class_name LevelSelectScreen
extends Screen
## Pick any unlocked level. Each card shows the level's goal, its lantern stars and the
## best time; locked levels say what unlocks them.


func build() -> void:
	var cover := UI.image(load("res://assets/cover.png"), Rect2(0, 0, 1280, 800), self)
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shade(0.78)
	var heading := UI.label("Choose a level", Rect2(0, 52, 1280, 80), self, "TitleLabel", 54)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := UI.label("Short chapters. Every one has a goal to reach and a lantern that can go out.", Rect2(0, 128, 1280, 34), self, "MutedLabel", 19)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var first: Button
	for i in Levels.count():
		var b := _card(i, Rect2(70 + i * 390, 190, 360, 470))
		if first == null and b != null:
			first = b
	var back := UI.button("Back", Rect2(540, 690, 200, 56), self, on_back)
	focus_later(first if first else back)


func _card(index: int, rect: Rect2) -> Button:
	var info := Levels.info(index)
	var campaign: Levels = game.campaign
	var open := campaign.is_unlocked(index)
	var done := campaign.is_completed(index)
	var panel := UI.panel(rect, self)
	var style := Hud.glass(22, Color(UI.GOLD, 0.8 if open else 0.2), Color(0.07, 0.06, 0.16, 0.92))
	panel.add_theme_stylebox_override("panel", style)
	if not open:
		panel.modulate = Color(1, 1, 1, 0.6)
	var number := UI.label(str(index + 1), Rect2(24, 10, 80, 90), panel, "DisplayLabel", 72)
	number.add_theme_color_override("font_color", UI.GOLD if open else UI.MUTED)
	var tag := UI.label("Complete" if done else ("Unlocked" if open else "Locked"), Rect2(200, 30, 136, 30), panel, "", 15)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var pill := Hud.glass(14, Color(0, 0, 0, 0), Color("9ee6a8") if done else (UI.GOLD if open else Color("4a4260")))
	pill.shadow_size = 0
	tag.add_theme_stylebox_override("normal", pill)
	tag.add_theme_color_override("font_color", UI.NIGHT if open else UI.MUTED)
	UI.label(String(info.name), Rect2(24, 100, 320, 44), panel, "HeadingLabel", 28)
	UI.wrapped(String(info.blurb) if open else "Finish Level %d to unlock." % index, Rect2(24, 148, 316, 120), panel, "BodyLabel", 18)
	var stars := Control.new()
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(stars, Rect2(24, 290, 312, 40), panel)
	var found := campaign.stars_found(index)
	var total: int = info.stars.size()
	stars.draw.connect(func():
		for s in total:
			Hud._draw_star(stars, Vector2(16 + s * 38, 18), 14, UI.GOLD if s < found else Color(UI.MUTED, 0.5), s < found))
	var best := "Best  " + Levels.format_time(campaign.best_time[info.id]) if campaign.best_time.has(info.id) else "Not finished yet"
	UI.label("%d / %d stars   ·   %s" % [found, total, best], Rect2(24, 334, 316, 28), panel, "MutedLabel", 16)
	if not open:
		return null
	var play := UI.button("Replay" if done else "Play", Rect2(24, 386, 312, 60), panel, func(): game.start_level(index), "AccentButton")
	play.tooltip_text = "Play level %d: %s" % [index + 1, info.name]
	Juice.pop_in(panel, 0.08 * index)
	return play


func on_back() -> void:
	game.show_title()
