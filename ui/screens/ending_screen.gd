class_name EndingScreen
extends Screen


func build() -> void:
	shade(0.75)
	var root := UI.panel(Rect2(180, 60, 920, 680), self)
	var heading := UI.label("Some things are worth saving", Rect2(38, 25, 846, 70), root, "TitleLabel", 46)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.rule(Rect2(92, 317, 736, 1), root, Color("a38a76"))
	for i in 3:
		var face := UI.image(Art.portrait(["milo", "pip", "nia"][i], 3), Rect2(92 + i * 260, 103, 220, 210), root)
		Juice.pop_in(face, 0.3 + 0.2 * i)
	UI.wrapped("The beacon clicks. Pip tucks the invitation into Milo’s pocket, and Nia leaves the lantern on.\n\nThis time Milo says a proper goodbye, with a promise in his sketchbook: “Same place, next summer.”", Rect2(58, 330, 804, 160), root, "BodyLabel", 21)
	var found: int = game.progress.echoes.size()
	var summary := "Garden restored   •   %d of 3 echoes   •   %d of %d lantern stars" % [found, game.progress.stars.size(), game.progress.STAR_IDS.size()]
	if found < 3:
		summary += "\nReplay any level to find what you missed. Echoes glow when the right tool is on."
	UI.wrapped(summary, Rect2(38, 500, 842, 64), root, "MutedLabel", 19).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var again := UI.button("Choose a level", Rect2(38, 580, 530, 56), root, func(): game.show_levels(), "AccentButton")
	UI.button("Home", Rect2(592, 580, 290, 56), root, func(): game.show_title())
	Juice.pop_in(root)
	focus_later(again)
