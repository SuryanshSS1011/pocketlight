class_name CastScreen
extends Screen


func build() -> void:
	shade(0.85)
	var root := UI.panel(Rect2(90, 70, 1100, 660), self)
	UI.label("Every memory belongs to someone.", Rect2(36, 20, 1030, 65), root, "TitleLabel", 43)
	var names := ["Milo · The keeper", "Pip · The courier", "Nia · The tinkerer"]
	var lines := ["He remembers places through the things people leave behind.", "He knows the garden’s shortcuts and never leaves a friend behind.", "She repairs forgotten machines and hears stories in their songs."]
	for i in 3:
		var person: String = ["milo", "pip", "nia"][i]
		var face := UI.image(Art.portrait(person), Rect2(35 + i * 355, 100, 300, 315), root)
		Juice.pop_in(face, 0.08 * i)
		UI.label(names[i], Rect2(35 + i * 355, 420, 320, 35), root, "GoldLabel", 23)
		UI.wrapped(lines[i], Rect2(35 + i * 355, 464, 300, 76), root, "BodyLabel", 18)
	var back := UI.button("Back home", Rect2(380, 572, 340, 52), root, on_back, "AccentButton")
	Juice.pop_in(root)
	focus_later(back)


func on_back() -> void:
	game.show_title()
